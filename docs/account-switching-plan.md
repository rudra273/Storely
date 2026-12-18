# Account switching on one Android phone: plan

Approved 17 Dec 2026. Updated 18 Dec. The sections below retain the original
design and copy proposals. The [current architecture](mobile-access-architecture.md)
governs sign-in, session replacement, role-based offline access and backup restore.

Implemented on `dev`

- Per-account database files and the registry (`lib/db/account_partitions.dart`),
  swapped through `DatabaseHelper.reopenAs`.
- Binding of the old `storely.db`, orphans and claims, the offline
  `AccountCheckScreen` (S7), and a `shop_taken` that is final
  (`ShopOwnedElsewhere`).
- Teardown on sign-out.
- `CloudService.localAccountDataSummary`,
  `removeLocalAccountData`, `startNewShopForThisAccount` and
  `savedAccountsHint`.
- API contract, threat model (T46) and tests.

**Decided 18 Dec 2026: no "Switch account".** Log in opens that account's
data on this phone. Log out ends the connection and closes the data. Logging
in again opens it again. `switchAccount()`, its progress sheet and S1 are
removed. R1's owner action is now Log out. The app says "Log in" / "Log out"
(Hindi "लॉग इन" / "लॉग आउट") instead of sign in / sign out. Google's own
button stays "Continue with Google".

Where the build differs from this plan:
- **S6 asks only when needed.** Data that never synced goes silently to the
  account last known on the phone. Any other account is asked S6
  (`CloudState.legacyChoice`, `resolveLegacyChoice`).
- **Unchanged:** the engine's "belongs to a different cloud shop" case
  (`cloud_sync_engine.dart`). Each account now starts from an empty file, so
  the case should no longer happen.
- **Still open:** D3 (delete account removes this phone's data) waits for the
  backup step in the new screens. Merging an orphan into an existing partition
  (D4) is not built: the orphan is kept.

This plan covers what happens when a different Google account signs in on a
phone that already holds another account's shop. It decides what happens to
local data, sign-out, recovery from the `shop_taken` loop, staff and
multi-business cases, and security. It ends with the change list for the app
and the API.

---

## 1. The defect (confirmed in the code)

Reported on 17 Dec 2026, on a debug build from `dev`, against
`https://storelyapi.rosmox.com`:

1. Account A (Premium) created "Shop 1" on the phone, and it synced.
2. On the same phone, with the same local data, account B (Free) signed in with
   Google.
3. From then on, every sync fails with 409 `shop_taken`. Plan and role stay
   null, More shows an empty Free box, and the account row says "Sync failed".
   The only ways out are signing out or clearing app data.

Traced path:

| Step | Where | What happens |
|---|---|---|
| B signs in | `login_screen.dart` `_signIn` → `CloudService.signInWithGoogle` → `_signedIn` | Tokens are swapped for B. **Nothing checks who owns the local data.** |
| Business lookup | `CloudService.businessesForSignIn` | B has no businesses and no invites. |
| Membership | `currentUserHasShopMembership` | The server says B has no shop, so state is `needsRegistration` and B goes into the app. |
| B sees A's data | `AppGate` → `AppShell` | One SQLite file (`storely.db`) holds every shop. Its active shop is A's "Shop 1". **B can now read and edit all of A's local data.** |
| Sync | `CloudService._sync` → `CloudSyncEngine.sync` (`cloud_sync_engine.dart:240`) | `resolveMembershipShopId()` returns null, so the result is `needsRegistration`. |
| Register | `_registerLocalShop` → `POST /v1/shops` with the local shop id | The shop id is A's. `public.create_shop` raises "already registered by another owner" (`migrations/sql/02_shops.sql:313`). The router maps it to 409 `shop_taken` (`app/routers/shops.py:274`). |
| Loop | auto sync every 3 min, on resume and on every local edit | The same request fails each time. The error is generic, so the UI shows "Sync failed" with no way out. |

There is a second, related branch: if B already owns a cloud shop, the engine
throws "This user belongs to a different cloud shop, but this device already has
local business data…" (`cloud_sync_engine.dart:246`). That is the same dead end
with different wording.

**Verdict: this is a real defect, and the bigger issue is security, not sync.**
The server behaves correctly. It refuses to give A's shop to B. The phone is
wrong in two ways:

- It shows A's local data to B. Local data is not tied to any account: the
  `shops` table has no owner column, and `localShops()` lists every shop.
- It has no concept of "this data belongs to someone else", so it keeps
  retrying a request that can never succeed.

### Already built, and reused by this plan

- Multiple businesses in one SQLite file, keyed by `shop_id`, with
  `switchShop`, `addLocalShop` and `adoptCloudShopId` (`lib/db/database_helper.dart`).
- The sign-in business picker (`businessesForSignIn`, `openBusinessAtSignIn`,
  `joinAtSignIn`) and `ShopChoiceRequired`.
- A full app rebuild on business change (`shopGeneration` and the
  `KeyedSubtree` in `AppGate`).
- Per-user private preferences (`PortablePreferencesService.onAuthChanged`).
- A per-user cache of confirmed access (`_accessKey`).
- Pending and held-back counts (`SyncStatus.pendingTotal`, and `heldProducts`,
  `heldBills` and `heldRecords` on `CloudState`).
- A refresh token kept only in Android Keystore. Logout revokes it on the
  server and deletes it locally (`ApiClient.logout` → `_forgetSession`).
- Explicit replacement of a previous mobile login after successful authentication.
- The app lock (`AppLockGate`, `AppLockService`), which is a phone-wide setting.
- `DatabaseHelper.databaseFileName`, already switchable (used by tests to
  simulate several devices).

---

## 2. Industry practice

These are general patterns, observed from how these apps behave and from their
public help pages. They are not a spec.

| App | Several accounts on one install? | Local data on switch | Sign-out |
|---|---|---|---|
| Google apps (Gmail, Drive, Keep) | Yes, with an account switcher | **Kept per account**, in separate storage. Each account sees only its own data. | Removing an account deletes that account's local data. Unsent drafts and outbox items trigger a warning. |
| Slack | Yes, one per workspace | **Separate cache per workspace** | Signing out of a workspace clears its cache. Unsent messages are lost, with a warning. |
| WhatsApp / WhatsApp Business | One number per install | Registering a different number offers to **restore that number's backup or start fresh**. The old number's chats do not appear under the new number. | "Delete account" or a re-register wipes local data after a confirmation. |
| Khatabook-style ledger apps | One account (phone number) per install | Logging in with another number gives that number's own data. Unsynced entries are a known pain point, and logout warns that "data not backed up will be lost". | Logout is blocked or warned while entries are unsynced. |
| Vyapar-style offline billing apps | Several company files per install | Each company is a **separate database file**. Sync is per company. Logging out of sync never deletes the company file. | Local files stay. A company is deleted only by an explicit action. |

Patterns common to all of them:

1. **Data is partitioned per account.** One account never sees another's data,
   even briefly.
2. **Unsynced work is never lost silently.** The app warns with counts, offers
   to sync first, and often blocks the destructive path until it is safe.
3. **Removing data is a separate, explicit action** from signing out or
   switching.
4. **A shared phone lock stays a phone setting.** It is not tied to an account.

---

## 3. Options compared

| | A. Keep data per account (**recommended**) | B. Wipe after confirmation, only when fully synced | C. Hand the shop over to the new account |
|---|---|---|---|
| Switching back to A | Instant, works offline, and nothing is downloaded | A must download everything again (slow on a big shop, and impossible offline) | — |
| A's unsynced or held-back records | Safe. They stay in A's partition. | Blocked until synced. Free-plan held records can **never** sync, so A is stuck without Premium. | Passed to B: a data leak. |
| B sees A's data | Never | Never | Yes |
| Offline-first promise | Kept | Broken for A when switching back | — |
| Matches | Google, Slack, Vyapar | WhatsApp re-register, Khatabook | Nobody does this for a different owner |
| Cost | Medium: one database file per account, plus a small registry | Small | — |
| Security | Strong isolation. Each account's file opens only after its own sign-in. | Strongest on disk, since A's data is gone | Fails |

**Recommendation: A (one local database file per account), plus B as an
explicit "Remove this account's data from this phone" action.** That action is
allowed only when everything is synced, and never runs as a side effect of
switching or signing out.

**C is rejected for owners.** The right way to hand a shop to another person
already exists in the cloud: the owner invites them (Premium), and they
download the shop into their own partition. The local file is never handed
over. Owner transfer (making B the owner of A's shop) is a separate feature
that this plan does not include.

### Why a separate file per account, and not an owner column in one file

- **Isolation by construction.** Every query already scopes by `shop_id`, but
  some do not: `localShops()`, backups, `cloud_sync_state` keys, the audit log,
  `localDeviceId()` and drafts. An owner column means adding a second filter
  everywhere, and a single missed query leaks data. With a separate file, a
  missed filter can only show the right person's own data.
- **Removal deletes one file.** Backup and restore cover one account. A future
  SQLCipher key (T26) can be per file.
- **Billing origins stay independent.** The device id lives in the
  database (`localDeviceId()`, in `cloud_sync_state`). Each partition is a
  separate bill-numbering device as far as the server can tell. That is
  correct, because two partitions issue bill numbers independently.
- **The plumbing is mostly there.** `DatabaseHelper.close()` exists,
  `databaseFileName` is already switchable, and the app already rebuilds itself
  on `shopGeneration`.

---

## 4. Design

### 4.1 Account partitions

- Each signed-in Storely account gets its own local database file:
  `storely-<hash>.db`. The hash is a short SHA-256 of the API `user.id`, so no
  email appears in the file name.
- A small **partition registry** lives in SharedPreferences. It holds no
  secrets. For each partition it records: `userId`, `fileName`, `email`
  (shown only on the sign-in screen, and only as "data on this phone for …"),
  `lastOpenedAt`, and `state` (`bound`, `unverified` or `orphan`, see 4.5).
  `active` points at the partition in use and is null while signed out.
- `DatabaseHelper` opens **only the active partition's file**. It has none open
  while signed out.
- Signed out, the login screen shows no shop data. It may show "Data for
  a•••@gmail.com is saved on this phone" (masked) so the owner knows to sign in
  with that account. Every name, total and record stays hidden.
- Premium multi-business is unchanged *inside* a partition. Several shops
  continue to live in one account's file, keyed by `shop_id`. Staff
  memberships of other owners' shops also live in the member's own partition.

### 4.2 Sign-in flow (every sign-in)

```
Google sign-in OK (tokens for U)
  └─ registry has a partition for U?
       ├─ yes → open it → existing flow (sync; picker only if ShopChoiceRequired)
       └─ no  → is there an unbound legacy storely.db?  (one-time, see 4.5)
                 ├─ yes → bind-or-orphan check (4.5)
                 └─ no  → create empty partition for U
                          → businessesForSignIn(): 0 shops → new shop (owner)
                                                   1 shop  → download it
                                                   several → picker
                                                   invite  → join (accept step stays as plan.md §1)
```

- A new account never inherits another partition. A new, empty partition can
  never trigger `shop_taken`: its default shop gets a fresh UUID, or it adopts
  a cloud shop through `adoptCloudShopId`.
- Bills made offline go into the active partition only. Once an account has
  signed in, billing continues to work offline, as before.

### 4.3 Switch account (new, from the More account row)

The row gains **Switch account** next to **Sign out**.

1. If the app lock is on, ask for the device lock (`AppLockService.authenticate`,
   reason "Switch account").
2. When online: run `syncNow('Before switching account')` and wait for it,
   showing a progress line. When offline, skip this step. Never block offline
   billing.
3. Count `SyncStatus.pendingTotal` and `heldProducts + heldBills` for every
   shop in this partition. If any count is above zero, show the **switch
   warning** (copy S1). The data stays on the phone either way, so this is
   information, not a block.
4. End A's session: revoke on the server (`/v1/auth/logout`), clear the
   Keystore refresh token, drop the in-memory access token, and call
   `GoogleAuth.signOut()` so the picker shows every account. Then run the
   in-memory teardown (4.7).
5. Close A's database file. Clear `registry.active`.
6. Show Google's account picker, then follow 4.2. If the person cancels, they
   land on the login screen, and signing in as A opens A's partition again.

### 4.4 Sign-out

**Recommendation: sign-out keeps the data on the phone**, locked to that
account. This matches the offline-first promise: a mistaken sign-out never
costs a shop its bills.

- **Sign out** follows the switch flow (4.3, steps 1–5). It lands on the login
  screen. If anything is pending or held back, show copy S2 first, with
  **Sign out** and **Cancel**. Signing out is never blocked, because nothing
  is lost.
- **Remove this account's data from this phone** is a separate red action under
  More → Account. It deletes the partition file, its `-wal` and `-shm` files,
  its registry entry, and its cached access and portable preference keys.
  - Allowed only when online, after a successful sync, with
    `pendingTotal == 0`.
  - If any free-plan records are held back (`heldProducts + heldBills > 0`),
    they can never reach the cloud on the free plan. The action is blocked with
    copy S4, which offers **Back up to a file** (the existing `BackupService`)
    and **Get Premium**. After a backup file is saved this session,
    **Remove anyway** appears with a final confirmation (copy S5).
  - Needs the device lock when the app lock is on, and Google re-auth if the
    last sign-in was more than 5 minutes ago (the same idea as account
    deletion).
- **Delete account** (existing, `CloudService.deleteAccount`). Today its copy
  promises that "data on this phone stays". After deletion nobody can sign in
  to that partition again, so the data would be stranded. Proposal: offer
  **Back up to a file**, then remove the partition. *(Decision D3 below.)*

### 4.5 Phones that already exist (one-time binding of `storely.db`)

Every phone that is already installed has one unbound `storely.db`. On the
first start of the new build:

- **Signed in as U (the usual case):**
  - **Online:** call `GET /v1/shops`. Compare it with the file's shops:
    - The active shop is in U's list, or the file has no business data
      (`hasLocalBusinessDataForCloud() == false`): rename the file to U's
      partition, then follow 4.2.
    - The file holds a shop that has synced before (a `lastSyncKey` exists) and
      is not in U's list: the file belongs to someone else. Mark it **orphan**
      (keep the file, show no data). U gets a fresh partition. Show recovery
      screen R1.
    - The file has business data that never synced (no `lastSyncKey`): it is
      this phone's own pre-cloud data. Ask U (copy S6): **Use for my
      account** (bind and register, which is the current
      `needsRegistration` path) or **Start fresh** (orphan it).
  - **Offline:** use the access cache only when `_accessKey.user == U` and the
    active shop's cached membership is `member`. Otherwise show copy S7
    ("Connect to the internet once…") and show no data until the check runs.
- **Signed out:** leave the file unbound. The next sign-in runs the check
  above.
- **An orphan file is claimed later.** The account must have all shops
  listed in the orphan and match the recorded account if present. Without
  an owner marker, ownership of all listed shops is required. An existing
  partition takes priority. Unclaimed files stay separate.

**The user's stuck phone** (A's "Shop 1", signed in as B): online at first
start, B's `GET /v1/shops` is empty and Shop 1 has synced before, so the file
becomes an orphan. B gets a fresh partition and a fresh free shop, and sync
works. R1 tells B the data belongs to another account. When A signs in later,
A claims the orphan, with all of A's records and any bills B made meanwhile.
Those bills upload under A, and the audit actor shows B's email. Nothing is
lost, and nothing has to be cleared by hand.

### 4.6 `shop_taken`, made safe for good

Even with partitions, `shop_taken` is still possible, for example after a
backup from another account is restored (F15) or if a bug slips in. It must
never loop again:

- `CloudService._sync`: when `_registerLocalShop` throws `ApiException` with
  code `shop_taken`, set a new state, `CloudState.shopOwnedElsewhere = true`
  (persisted per partition and shop). Stop auto-sync for that shop, show R1,
  and do not retry until the person acts.
- The same handling covers the engine's "belongs to a different cloud shop"
  `StateError`. Turn it into a typed `ShopOwnedElsewhere` exception instead of
  a string.
- **R1 (copy below)** offers:
  1. **Start a new shop for this account.** This creates a fresh partition, or,
     inside the same partition, a fresh shop with a new UUID, and moves the
     foreign one aside as an orphan.
  2. **Sign in as the shop's owner.** This runs the switch flow (4.3).
  3. **Back up this shop to a file.**
- The server must not reveal who owns the shop. R1 shows only the shop name
  stored on the phone.

### 4.7 In-memory teardown on every switch, sign-out or removal

Today `signOut()` clears the user, the role and preferences. It also needs to:

- stop `_live`, the `_autoSyncTimer` callback (it already checks
  `isSignedIn`), `_debounceTimer` and the coordinator queue. Wait for
  in-flight sync before closing the database (the `_switching` guard).
- clear `CloudState` fully: `plan`, `membership`, held counts,
  `firstSyncChoicePending`, `lastSyncedAt`, and the new
  `shopOwnedElsewhere`.
- `SyncStatus.instance` back to zero.
- **cancel every scheduled local notification** from `ReminderService`. Dues
  reminders carry A's customer names and amounts. Reschedule them for the new
  partition after it opens.
- delete temporary shared files (bill PDFs and images in the cache dir from
  `bill_share.dart` and `product_export.dart`).
- pop every route and rebuild (the existing `shopGeneration` bump, plus the
  `AppGate` stage change to login).
- `DatabaseHelper.close()`, then set the file name to null, so any late query
  fails loudly instead of opening the wrong file.

### 4.8 Staff, members, multiple businesses and mobile sessions

| Case | Behaviour |
|---|---|
| **Owner A switches to their own second account B** | Separate partitions. B starts empty, with B's own free shop. To use A's shop under B, A invites B (Premium) and B downloads it. |
| **Staff S signs in on the owner's phone** (a shared counter phone) | S gets a separate partition and downloads the shop from the cloud. Staff need the owner to have Premium, as today. A's unsynced records stay in A's partition until A signs in. Copy S1 warns A about them at switch time. For a shared counter phone, the owner should sync before handing over. |
| **Staff S on their own phone** | S needs internet and a current Premium shop membership. Delegated data is excluded from owner backups. |
| **Invited person signing in on a phone with someone else's shop** | Can no longer adopt that shop by accident: they get a new partition, so `adoptCloudShopId` only ever runs on an empty file. |
| **Premium multi-business** | Unchanged inside a partition. `switchBusiness` and `addBusiness` work as today. The Businesses list shows only the signed-in account's shops (it already filters local-only shops when the cloud list is known). |
| **Premium ends** | Owners keep local access. Staff and admins lose access. Over-limit records stay on the phone. |
| **Free accounts on a shared phone** | A and B have separate files, logins and bill origins. Each account can have one mobile session. |
| **Same account on two phones** | Free asks for confirmation on the new phone. The previous session ends on the server and the previous phone signs out on contact. Premium permits concurrent sessions. |

### 4.9 Security

- **A's data is never visible to B.** B's session can open only B's file. The
  registry maps user to file, and a file is opened only after that user's
  server-verified sign-in. The UI has no way to list other partitions' shops.
  It shows only the masked email on the login screen.
- **Tokens:** single Keystore key, `storely_api_refresh_token`. It is revoked
  on the server and deleted on every switch or sign-out. The access token stays
  in memory only. `GoogleAuth.signOut()` runs so the picker never silently
  reuses A. Per-partition tokens (fast switching without Google) are not
  proposed: one live session per phone keeps the attack surface small, and
  Google sign-in is quick.
- **Other per-user stores:** `_accessKey` and the portable preference keys are
  already per user. They are deleted when the partition is removed.
  `storely_api_last_user` is replaced by `registry.active`.
- **App lock:** it stays a phone setting, not a per-account one. The lock
  protects everything on the phone, every partition included, the way the
  WhatsApp and Google app locks work. It is required before Switch account,
  Sign out (only if data is pending) and Remove data. It stays on after a
  switch, and the new account inherits it. Turning it off still needs the
  device lock (unchanged).
- **At rest:** partition files are as protected as `storely.db` is today (app
  sandbox, no backup of the DB per F15/F16 work). SQLCipher with a per-file key
  stays deferred (T26). The separate files make it easy to add later.
- **Audit:** log `account_switched` and `local_data_removed` locally in the
  audit log of the partition being left. No server change is needed.
  `security_events` already records logins.
- **THREAT_MODEL.md:** add the threat "shared phone: second account reads first
  account's local data" with this mitigation.

---

## 5. User-facing copy

English is below. Hindi strings go in `app_hi.arb` alongside. Keep the tone of
the existing l10n: short and plain, with no jargon.

| Id | Where | Copy |
|---|---|---|
| **S1** | Switch account, something pending | **Title:** Switch account? **Body:** {n} changes in {shop} haven't reached the cloud yet. They stay safe on this phone and sync when you sign in as {email} again. **Buttons:** Switch · Cancel |
| S1-held | Added line when held > 0 | {m} items and bills are over the free plan's limit, so they're on this phone only. |
| S1-offline | Added line when offline | You're offline, so nothing was synced just now. |
| **S2** | Sign out, something pending | **Title:** Sign out? **Body:** {n} changes haven't synced yet. They stay on this phone and sync next time you sign in with this account. **Buttons:** Sign out · Cancel |
| **S3** | Remove data, pending > 0 | **Title:** Sync first. **Body:** {n} changes haven't reached the cloud. Connect to the internet and sync before removing this account's data. **Buttons:** Sync now · Close |
| **S4** | Remove data, held > 0 | **Title:** Some records are only on this phone. **Body:** {m} items and bills are past the free plan's limit and aren't in the cloud. Removing this account's data deletes them for good. **Buttons:** Back up to a file · Get Premium · Cancel |
| **S5** | Remove data, final | **Title:** Remove this account's data? **Body:** All shops for {email} will be removed from this phone. Your cloud copy stays, and signing in again downloads it. **Buttons:** Remove · Cancel (Remove in red) |
| **S6** | Legacy file, never synced | **Title:** Use this phone's shop? **Body:** This phone has a shop, "{shop}", that isn't in any account yet. Use it for {email}? **Buttons:** Use for my account · Start fresh |
| **S7** | Legacy file, offline | Connect to the internet once so Storely can check which account this phone's shop belongs to. |
| **R1** | `shop_taken` / shop owned elsewhere | **Title:** This shop belongs to another account. **Body:** "{shop}" on this phone is linked to a different Storely account, so it can't sync as {email}. Its data is safe on this phone. **Buttons:** Start a new shop · Sign in as the owner · Back up to a file |
| R1-row | More account row and sync status | Shop belongs to another account (instead of "Sync failed") |
| L1 | Login screen, saved partitions exist | Data for {maskedEmail} is saved on this phone. Sign in with that account to open it. |
| T1 | Snackbar after a switch | Signed in as {email} |

---

## 6. Change list

### Android app (`Storely`, branch `dev`)

| File | Change |
|---|---|
| `lib/db/database_helper.dart` | `openPartition(fileName)` and `closePartition()`. Make `databaseFileName` a runtime setting. `databasePath()` points to the active partition. While no partition is open, throw a clear `StateError` instead of opening a default file. |
| `lib/db/account_partitions.dart` (new) | Registry: read, write, `bind`, `orphan`, `claim`, `remove` (deletes the db, `-wal` and `-shm`), `fileNameFor(userId)`, and the one-time legacy check (4.5). |
| `lib/db/database_schema.dart` | No schema change. Each new partition is created through the normal `CREATE TABLE` path. |
| `lib/services/cloud_service.dart` | `_signedIn` resolves the partition before any sync (4.2). New `switchAccount()` and `removeLocalAccountData()`. `signOut()` gains the full teardown (4.7). `_sync` maps `shop_taken` and the different-shop case to `shopOwnedElsewhere` and stops retrying (4.6). New `startNewShopForThisAccount()`. Remove `_apiUserKey` once the registry replaces it. `CloudState` gains `shopOwnedElsewhere`. |
| `lib/services/sync/cloud_sync_engine.dart` | Replace the string `StateError` at about line 246 with a typed `ShopOwnedElsewhere`. |
| `lib/services/sync/sync_backend.dart` | Declare `ShopOwnedElsewhere`. |
| `lib/services/cloud/api_cloud_backend.dart` | Map `ApiException('shop_taken')` from `registerShop` to `ShopOwnedElsewhere`. |
| `lib/services/reminder_service.dart` | `cancelAll()` on teardown. Reschedule after a partition opens. |
| `lib/services/bill_share.dart`, `product_export.dart` | `clearTempFiles()` on teardown. |
| `lib/services/backup_service.dart` | Back up and restore the active partition only. Verify the account marker before replacing the file and register fresh bill numbering. |
| `lib/main.dart` (`AppGate` only, bottom nav untouched) | While signed out, the login stage opens no database. The legacy binding check runs before the `app` stage. |
| `lib/screens/onboarding/login_screen.dart` | L1 hint. S6 and S7 states. `_useAnotherAccount` uses `switchAccount()`. |
| `lib/screens/store/cloud_setup_sheet.dart`, `store_panels.dart`, the More account row | Switch account, Sign out with S2, and Remove this account's data with S3, S4 and S5. R1 card in place of "Sync failed". Delete-account copy updated (D3). |
| `lib/screens/store/account_owned_elsewhere_screen.dart` (new) | R1. |
| `lib/l10n/app_en.arb`, `app_hi.arb` (+ generated) | All copy in section 5. |
| `docs/security-hardening-plan.md` / storelyapi `THREAT_MODEL.md` | New threat and mitigation (4.9). |
| `plan.md` | Add a line under §2 Accounts, and delete it when built. |

### API (`storelyapi`, branch `dev`)

The API checks the mobile session at login, refresh and authenticated
requests. `POST /v1/auth/replace-mobile` confirms a specific session after
authentication. `GET /v1/me/mobile-access` checks the current mobile login.
Android links the Terms of Service and Privacy Policy beside Google login.
It sends `POST /v1/me/installation` only after interactive authentication
and separate analytics opt-in for that account on this installation.
The API contract documents these routes and the legacy billing registration
alias. A shop creation
conflict still returns `409 shop_taken` without disclosing the owner.

---

## 7. Tests (focused, per the project rule; no full suite)

### Flutter

- `test/account/account_partitions_test.dart` (new):
  - A signs in, adds a shop, signs out, and B signs in. B's `localShops()` and
    every list are empty of A's rows. A signs in again and A's data is back.
  - Remove data is refused when pending > 0 and when held > 0 without a
    backup. After removal the file, `-wal` and `-shm` are gone.
  - The registry never stores email in a file name. Teardown leaves no open
    database.
- `test/account/legacy_binding_test.dart` (new): the four cases in 4.5 (member,
  empty, synced foreign shop → orphan, never synced → S6), offline with the
  cache (bound) and without it (S7), and a later claim of the orphan by its
  owner.
- `test/sync/shop_owned_elsewhere_test.dart` (new): `registerShop` throwing
  `shop_taken` sets `shopOwnedElsewhere`, does not retry on the auto, resume or
  debounce triggers, and "Start a new shop" recovers with a new UUID.
- `test/sync/api_cloud_backend_test.dart`: map `shop_taken` to
  `ShopOwnedElsewhere`.
- `test/account/sign_out_teardown_test.dart` (new): the token store is cleared,
  `GoogleAuth.signOut` is called, reminders are cancelled, `CloudState` and
  `SyncStatus` are reset, and the app lock is asked before a switch when it is
  enabled.
- `test/app/large_text_test.dart`: R1, S1–S7 and L1 at 200% text, with 48 dp
  targets.
- **On the user's phone** (not an emulator): replay the reported scenario on
  the current stuck install, which is the real legacy-binding case. Then run
  A → B → A, and remove data with held free-plan records.

### API

- `POST /v1/shops` with another owner's shop id → 409 `shop_taken`. The body has
  no owner id, email or name.
- The same owner re-registers their own shop id → 200 `already_member`.
- A member (staff) posting the shop's id → `already_member`, not a new business
  and not counted against the business limit.
- After `/v1/auth/logout` the refresh token is rejected (add this test if one
  does not exist yet).
- `ruff`, `mypy` and focused `pytest` on the touched files.

### Security gate (plan.md section 6, restated in security-hardening-plan.md §6)

`flutter analyze` must be clean. The THREAT_MODEL update and your review are
required. There is no new endpoint, so no new authorization-matrix rows.

---

## 8. Decisions needed from you

| # | Question | Recommendation |
|---|---|---|
| D1 | Local data per account (option A), and wipe only as an explicit "Remove" action? | **Yes** |
| D2 | Sign-out keeps the data (locked to the account) instead of wiping it? | **Yes** |
| D3 | Delete account: offer a backup file, then remove the partition (instead of today's "data on this phone stays")? | **Yes**, because otherwise the data is stranded |
| D4 | Orphan claimed by its owner who already has a partition: merge now, or keep the orphan and say so? | **Keep it and say so** for the first version |
| D5 | The app lock stays phone-wide and is asked before Switch account, Sign out with pending data, and Remove? | **Yes** |
| D6 | Owner transfer (B becomes owner of A's shop) is out of scope? | **Out of scope.** The invite flow covers sharing. |

### Suggested build order

1. `shop_taken` → `ShopOwnedElsewhere`, stop the retry loop, and R1 with
   "Sign in as the owner" and "Back up". This is small and unblocks the stuck
   phone's sync loop on its own.
2. Partitions, the registry and teardown.
3. Legacy binding and orphan claim. This fully recovers the user's phone.
4. Switch account, the sign-out warnings and Remove data.
5. API doc and tests. THREAT_MODEL.
