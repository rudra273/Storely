# Storely mobile access and account storage

Implemented on dev, 18 December 2026. This document supersedes the device and
session rules in the [account switching design](account-switching-plan.md).
The API contract and deployment procedure live in the storelyapi repository.

## What the customer gets

A customer can use several Google accounts on one Android installation. Log out
of A and log in to B. Returning to A on that installation reopens A's local data.
Each Free account can have **one active mobile session**. Web sessions are
independent. The owner can read synced Free data on the web. Staff access to a
shop requires the shop owner's Premium subscription.

An owner who lost their phone can sign in on a new one and confirm replacement
there. There is no old-phone approval. A reinstall or clearing storage may
produce the same prompt, so the prompt describes a previous session without
claiming that a different physical phone exists.

| Scope | Authority | Lifetime and purpose |
|---|---|---|
| Account | Storely user UUID after authentication | Owns the account subscription and selects the local file |
| Mobile login | PostgreSQL `app.sessions.id` and rotating credentials | Controls access and revocation. Premium accounts may keep multiple sessions |
| Business | Shop UUID and server membership | Free allows 100 cloud products and 500 cloud bills per shop, including deleted rows. Local records over quota stay queued |
| Billing origin | Per-account SQLite `device_id` and per-shop `shop_devices.code` | Preserves offline numbering and pending command identities across logouts |
| Installation reporting | Random Android installation UUID | Helps operators measure account switching on one installation. Never grants access or sets limits |

The mobile session allowance follows the signed-in account's own plan. A staff
member can join a Premium owner's shop without buying Premium. Their own Free
account still has one mobile session. A user can alternate phones with repeated
authentication. The policy bounds simultaneous server sessions. It cannot
guarantee exclusive offline operation or establish who owns a physical phone.

## Sign-in and replacement

```mermaid
sequenceDiagram
    participant A as Previous mobile
    participant B as Signing-in mobile
    participant S as Storely API
    participant D as PostgreSQL
    B->>S: Google proof and any required linking or MFA
    S->>D: Lock account and inspect plan and active mobile sessions
    alt Premium or no current mobile
        S-->>B: Session tokens
    else Free with an active mobile
        S-->>B: 409 mobile_session_active and five-minute proof
        alt Customer cancels
            B->>B: Discard proof, leave previous session active
        else Customer confirms
            B->>S: POST /v1/auth/replace-mobile
            S->>D: Consume proof and check exact previous session under lock
            D->>D: Revoke previous and create new session atomically
            S-->>B: Session tokens
            A->>S: Next authenticated request or refresh
            S-->>A: 401
            A->>A: Forget credentials, close account, show login
        end
    end
```

Only interactive authentication can request replacement. Refresh, restart,
retry and sync never replace a session. A competing confirmation, a changed
session or an expired proof requires fresh authentication. A lost success
response can require signing in again. Six successful replacements per rolling
hour per account are allowed. The API also throttles by IP. A normal online
logout releases the session. Offline logout closes the file and clears local
credentials even if the API cannot be reached.

When an account returns to Free, the next mobile access, refresh or sign-in
that encounters several live sessions retains the most recent sign-in. The
database breaks timestamp ties by session ID. Shop access, roles, staff rules
and cloud quotas still apply to every authenticated request. Requests already
authorized may finish.

## Owner and staff access

| Situation | Android behavior |
|---|---|
| First login or unknown identity | Authenticate online. Do not infer authority from a database or restored backup. |
| Established owner, Free or Premium | Open the local business without a timer. Queue supported changes and sync when reachable. |
| Staff or admin | Require a live membership with a Premium shop before showing the workspace or issuing a bill. |
| Owner removes a member | Deny future shop requests, close the shared workspace on detection and retain the person's other businesses. |
| Session rejected after refresh | Close the account and return to login. The owner's unsynced work stays local. |

Android stores the authenticated account ID and per-account shop roles in
secure storage outside portable backups. An established session needs a
refresh credential, matching saved account and active account partition.
Updates from earlier builds may require an initial online check to establish
these records. Opening a new or restored business can require online invoice
registration. Cloud quotas, paid operations and session expiry still apply.
A disconnected owner can continue local billing indefinitely, including on
a replaced phone. Only synced records appear automatically on another phone.

Android checks authenticated `GET /v1/shops` at workspace entry, resume,
reconnect and periodically. The server supplies each shop's role and the
owner's plan. The account-wide `GET /v1/me/mobile-access` remains compatible
with older clients. A network outage cannot revoke an owner's local access.
A server rejection of the session ends access on contact.

Staff and admins lose the workspace on a reported disconnect or failed
check. The app repeats checks every 15 seconds in the foreground with a
six-second timeout and rechecks before checkout. A server membership deletion
wakes the shop's PostgreSQL listener after commit. The socket checks its
authorization again and closes on rejection. Android checks permissions on
socket loss. Detection can take time on a silent network failure. Already
authorized requests may finish. No server can remotely erase an offline copy.

Staff work uses the local SQLite replica behind the online access screen.
On confirmed removal or logout the app discards clean cached business rows
and retains a blank placeholder and local numbering counters. Pending work
stays in the closed workspace to avoid deleting unuploaded transactions.
Local caches and previous exports are sensitive. This is application access
control and does not provide secure erasure or protection on a compromised OS.

## Storage, sync and recovery

Android keeps `storely-<hash>.db` for each account and opens an empty lobby on
logout. The app stops sync, changes files in a serialized queue and resets the
shop UI and active account context. A known owner marker blocks adoption by a
different account. A set-aside file requires all listed shops to match. Without
an owner marker, only an owner of those shops can claim it. Merging a set-aside
file with an existing account file remains a separate recovery operation.

Never copy an ID from the last account into another file. The legacy
`x-storely-device` header is ignored for access. The server retains old billing
registrations and serializes new allocations per shop. The first registration
can use the empty code. A missing registration on a restored copy or a new
cloud placeholder blocks issuing bills until the business syncs.

Only owners can export or restore. A manual export filters the SQLite
snapshot to known owned businesses and their pending requests. Staff and
admin businesses are excluded, including on mixed accounts. It is an **unencrypted ZIP**. Protect exported
copies and verify the destination independently. A successful Android share
indicates a handoff, with no guarantee of durable storage. The account marker
helps catch accidental imports. It cannot authenticate a tampered archive.
When startup fails before authentication, Android offers redacted diagnostics
and retry. Raw database sharing is unavailable because ownership cannot be
verified at that point. Use only trusted exports. Android automatic backup and transfer are disabled.
Clearing app data or uninstalling can permanently lose unsynced records.

Restore verifies the signed-in account and ownership of each live business, stages the replacement and saves a
per-account recovery copy first. Old backups lacking a verifiable owner are
refused. Existing pending requests keep their original device and idempotency
keys. Each restore receives a fresh `restored_numbering_id` and clears copied
bill codes. The next sync registers this numbering ID for each shop before new
invoices or credit notes. This protects counters even when the same file is
restored twice. A restore replaces local data and does not merge newer edits or
reconcile concurrent edits to the same held cart.

## Login notice and optional installation reporting

The welcome screen and staff join sheet explain that continuing with Google
means agreeing to the Terms of Service and acknowledging the Privacy Policy.
Both documents open offline in English and Hindi. Google login is available
without a checkbox. Opening either document does not start authentication.

After successful interactive authentication, Android asks separately about
account switching analytics if the account has no saved choice on this
installation. Only explicit agreement enables the app to read the analytics
installation UUID and send it with the app version to `POST /v1/me/installation`.
A decline is remembered. Dismissing the prompt skips reporting and leaves the
choice open for the next interactive login. Either way the user can continue.
Restoring a session never triggers a prompt or report.

`InstallationConsent` stores a versioned choice per account in local
preferences outside portable backups. Earlier policy acknowledgements grant
no analytics permission. More → Privacy policy lets users change their
choice. Opting out stops future reports and leaves existing observations
subject to the retention period below. The API does not record acceptance
of the terms or the policy version.

Android stores the identifier in the app's no-backup directory. A
reinstall, data clear, app clone or separate Android profile may give a new
identifier. The server stores a domain-separated HMAC, account UUID, times,
version and count in `app.installation_accounts`. The server counts at most
one report per session. Operators can group by installation hash for internal
analysis. No shop or public API exposes the association. Accounts disappear on
deletion and an hourly cleanup removes observations inactive for 180 days.
Reporting failure has no effect on billing or access. Client-supplied IDs can
be spoofed. They are unsuitable for enforcing plans or identifying people.

## Release checks

1. Apply the API schema and service changes together following
   `storelyapi/docs/DEPLOYMENT.md`. Update Android clients before relying on
   online-only staff access. Older clients cannot finish a replacement challenge.
2. On two Android phones verify A → B → A on one phone, cancellation and
   confirmation on the other, old-phone resume, extended offline billing and reboot.
   Confirm the previous phone's unsynced records survive reauthentication.
3. Restore the same trusted backup twice, sync each copy and issue invoices
   and credit notes. Check distinct numbers and unchanged queued operations.
4. Test quotas, upgrading, downgrading, staff access, concurrent web access,
   interrupted login and both legal links on both login paths.
5. Verify acceptance, decline, dismissal, withdrawal and account switching.
   Check that only consenting accounts report and that no account sees
   another account's local data or association history.
6. Disconnect a staff phone mid-checkout and remove a member on a second
   phone. Repeat without a WebSocket. Verify denial, clean cache removal,
   pending work preservation, numbering continuity and owner-only exports.

Implementation entry points are `lib/services/auth/mobile_access.dart`,
`lib/services/cloud_service.dart`, `lib/services/backup_service.dart`,
`lib/services/sync/cloud_sync_engine.dart`, and the API's `app/auth/mobile.py`,
`app/auth/service.py` and `app/routers/me.py`.
