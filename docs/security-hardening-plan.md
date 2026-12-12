# Storely security audit and hardening plan

12 Dec 2026. Covers all three projects:

| Project | State reviewed |
|---|---|
| Storely (Flutter) | branch `package-com-storely`, with uncommitted work |
| storelyapi (FastAPI) | `c56b73d` |
| storelyweb (React) | `981aebc` |

**Method.** I read the source for sign-in, sessions, data access, limits,
deployment config and on-device storage. I checked it against
`storelyapi/docs/THREAT_MODEL.md` and ran `npm audit`.

**Not done.** I sent no traffic to production and ran no load test or
penetration test. A finding marked *computed* is a calculation from the code
and settings. Section 7 says how to reproduce it safely.

**Status.** These are findings only. No code has changed (the verify-before-you-build rule).

> `plan.md`, which held the security requirements and the security gate (section 6),
> was deleted in `eb3d0e2`, but all three CLAUDE.md files still point to it.
> Section 6 below restates the gate.

---

## 1. Summary

**SQL injection, XSS, SSRF and cross-shop data access: none found that can be
exploited.** At the code level the API is well built (section 2). The real risks
are elsewhere:

1. **Production secrets on the laptop.** The production database *owner* URL is
   in a file every process on the Mac can read. The deploy guide says to delete
   that file, but it is still there. The production token-signing key sits next to it.
2. **Denial of service is cheap.** Anyone can fake their IP and get around every
   per-IP limit. A handful of parallel login requests can use up the memory of the
   free Render instance. Every rate-limit check is itself a database write, so a
   flood lands on Postgres. Nothing sits in front of the API.
3. **Sign-in logic gaps.** Two-factor codes can be guessed across an unlimited
   number of logins. Reset codes have no daily cap. Google sign-in links accounts
   for email addresses that Google does not vouch for.
4. **Android backups.** A backup is a plain zip shared over WhatsApp or Drive.
   Restore swaps in any SQLite file that passes an integrity check.

**Do first:** F1, F2, F3, F4 and F7, in Phase 0 and Phase 2 below.

---

## 2. Already solid: keep it, don't rebuild it

- **SQL.** Every API query binds its values. Sync column names from the phone are
  pattern-checked *and* matched against the table's real columns
  (`storelyapi/app/domains/sync/sync.py:158-183`). LIKE input is escaped
  (`app/domains/catalog/products.py:50`). Report SQL fragments are constants
  (`app/domains/reports/reports.py:28-41`).
- **Tenant isolation.** Every business route uses `rls_connection` plus
  `require_role` (`app/domains/shops/shops.py:24`). All 33 business tables have
  row-level security. Non-members get a 404. The runtime database role cannot
  bypass RLS, and the readiness check refuses a privileged role (`app/db.py:66-99`).
- **Tokens.** Access tokens are EdDSA JWTs with the algorithm, key ID, audience and
  issuer pinned (`app/auth/tokens.py:97-122`), and they last 15 minutes. Refresh
  tokens are opaque, stored hashed, rotated on use, with reuse detection
  (`app/auth/service.py:547-611`). The session is re-checked on every request.
- **Passwords.** argon2id, a zxcvbn strength check, and identical responses with a
  dummy hash, so attackers cannot tell which emails have accounts.
- **Web.** Strict CSP with no inline script. No `innerHTML`-style sinks. The access
  token lives in memory only. The refresh cookie is httpOnly, Secure and
  SameSite=Strict, plus a CSRF header. The post-login redirect is validated.
- **PDFs.** WeasyPrint may only load `data:` URLs, so there is no SSRF
  (`app/domains/billing/invoice_pdf.py:451`). Jinja autoescapes, and at most two
  renders run at once.
- **Imports.** Zip-bomb checks, defusedxml, a 2,000-row cap and a guard against
  spreadsheet formula injection.
- **Android.** HTTPS only, and only the system's certificate authorities are trusted.
  The API address is fixed at build time. The refresh token is in Keystore-backed
  storage. App lock uses the device's own credential. R8 shrinking is on.
- **CI.** ruff, mypy, bandit, SQL RLS tests, gitleaks, pip-audit and an image scan.

---

## 3. Findings

Severity: **High** = cheap to exploit with serious impact, or one step from it.
**Medium** = needs a precondition, or has limited impact. **Low** = hardening.

| ID | Sev | Finding | Fix in |
|---|---|---|---|
| F1 | High | The production DB owner URL is on the laptop, world-readable | Phase 0 |
| F2 | High | Production signing, MFA and email keys are on the laptop | Phase 0 |
| F3 | High | The client IP can be faked, so every per-IP limit can be bypassed | Phase 0 → 1 |
| F4 | High | Parallel logins can exhaust server memory (argon2 with no concurrency cap) | Phase 0 |
| F5 | High | Nothing in front of the API, and the rate limiter lives in the database | Phase 1 |
| F6 | High | Production runs on free tiers (Render, Neon, Brevo) | Phase 1 |
| F7 | High | Two-factor codes can be guessed with unlimited retries | Phase 2 |
| F8 | Medium | Reset and verify codes can be brute-forced across many accounts | Phase 2 |
| F9 | Medium | Google sign-in auto-links emails that Google does not vouch for | Phase 2 |
| F10 | Medium | An 8 MiB body is accepted and parsed on every route, before any limit | Phase 0 |
| F11 | Medium | The public readiness check runs database queries | Phase 0 |
| F12 | Medium | Junk Google tokens force a key download on every request | Phase 1 |
| F13 | Medium | No database statement, lock or idle timeouts | Phase 1 |
| F14 | Medium | Email flows can burn the daily quota or flood one person's inbox | Phase 1 |
| F15 | Medium | Android restore trusts the backup file (foreign triggers come along) | Phase 3 |
| F16 | Medium | Android backups are unencrypted zips | Phase 3 |
| F17 | Medium | CI actions are pinned by tag; production migrations need no approval | Phase 4 |
| F18 | Low | Google ID tokens have no nonce or `azp` check (replayable for about an hour) | Phase 2 |
| F19 | Low | Logo and signature images are not size-checked (decompression bomb in PDF) | Phase 1 |
| F20 | Low | The public GST bundle (1.4 MB) can be pulled endlessly with faked IPs | Phase 1 |
| F21 | Low | Two-factor is not required for owners and admins on password sign-in | Phase 2 |
| F22 | Low | Web: react-router 8.5.0 has two high advisories | Phase 0 |
| F23 | Low | Android: no backup rules (`allowBackup` defaults to on) | Phase 3 |
| F24 | Low | Android release builds fall back to the debug key without `key.properties` | Phase 3 |
| F25 | Low | Android: release builds are not obfuscated | Phase 3 |
| F26 | Low | Android: one SQL string is built from unchecked dates (local only) | Phase 3 |

### F1. Production database owner credentials on the laptop

- **What.** `storelyapi/.env.migration` holds the storely-prod `neondb_owner` URL.
  I confirmed it is a Neon host without printing any value. Its mode is 644, so
  every user and process on the Mac can read it.
  `storelyapi/docs/DEPLOYMENT.md:70` and `:142` say to delete it once the GitHub
  secret is set.
- **Why it matters.** The owner role can read every shop, change roles, ignore RLS
  and drop the schema. Any malware, or any npm, pub or pip install script, can read
  this file. `storelyweb` runs `npm install` as the same user.
- **Fix.**
  1. Confirm the `production` environment secret exists in GitHub.
  2. **Rotate** the `neondb_owner` password in Neon (treat it as exposed) and
     update the GitHub secret.
  3. Delete the file.
  4. In Neon, look for unknown roles and connections.
- **Done when** no laptop holds a production owner credential.

### F2. Production keys on the laptop

- **What.** `storelyapi/.env.production.secrets` (mode 600) holds:
  - the JWT signing key, which can mint an access token for *any* user;
  - the MFA key, which decrypts every TOTP secret;
  - the email-code HMAC key;
  - the Brevo API key;
  - the production app DB URL.
- **Fix.**
  1. Keep these only in Render (runtime) and a password manager or secrets vault
     (1Password, Bitwarden Secrets Manager, Doppler or Infisical), then delete the file.
  2. Rotate the Brevo key, the HMAC key and the JWT key. The JWT key is safe to swap
     after Phase 4 adds multi-key verification; before that, users re-sign in once.
  3. Rotate the MFA key only after Phase 4 adds key versioning, because stored TOTP
     secrets have to be re-encrypted.
  4. `chmod 600` the dev keys in `storelyapi/secrets/` and `storelyapi/certs/`.
     They are mode 644 today; dev only, but cheap to fix.
- **Also do.** Turn on 2FA, preferably passkeys or hardware keys, for GitHub,
  Render, Neon, Vercel, Google Cloud (the OAuth clients), Play Console, Brevo and
  the domain registrar/DNS. These accounts are the real production perimeter.

### F3. Anyone can fake their IP address

- **What.** The chain that turns a client-supplied header into "the client IP":
  1. `storelyapi/render.yaml:24-25` sets `STORELY_TRUSTED_PROXIES="*"`.
  2. `app/serve.py:35-36` passes that to uvicorn.
  3. With `"*"`, uvicorn takes the **leftmost** `X-Forwarded-For` entry.
  4. Community reports say Render appends to a client-sent `X-Forwarded-For`
     instead of replacing it ([1], [2]).
  5. `app/auth/deps.py:23-24` uses the result as the client IP.
- **Attack.** Send `X-Forwarded-For: <random>` on each request. Every request then
  gets a fresh bucket for `login:ip`, `signup:ip`, `forgot:ip`, `reset:ip`,
  `google:ip`, `mfa:ip`, `premium-submit` and `reference`. The IPs stored on
  sessions and security events can be forged too.
- **Fix (production).** Put the API behind one edge you control (F5). Trust exactly
  one header that the edge overwrites (`CF-Connecting-IP`), and only on requests
  that carry the edge's origin secret. Never trust `X-Forwarded-For` from the
  open internet.
- **Fix (Phase 0, until then).**
  1. On a throwaway Render service (never production), add an endpoint that echoes
     the forwarding headers. Send spoofed values and see which header or position
     Render overwrites.
  2. Resolve the client IP from that header only, in our own middleware.
  3. Drop `forwarded_allow_ips="*"`.
  4. Add global limits that do not depend on the IP: signups, resets and failed
     logins per minute across the whole service.
- **Test.** Requests with random `X-Forwarded-For` values land in the same bucket.
  On staging, the stored session IP equals the tester's real IP.

### F4. Login requests can exhaust the server's memory (*computed*)

- **What.**
  - argon2id is set to 64 MiB, t=3, p=4 (`app/config.py:84-86`).
  - Each hash or verify runs in `asyncio.to_thread` with no cap
    (`app/auth/passwords.py:31-40`). The default thread pool allows up to 32
    threads, because it is sized from the *host's* CPU count.
  - Unknown emails also pay for a full hash. That is by design, so timing does not
    reveal which accounts exist.
  - Render free has 512 MB of RAM.
- **Attack.** About 6–8 parallel `POST /v1/auth/login` requests with random emails
  use up the memory, and the process restarts. Repeat to keep the API down. The
  per-IP limit does not help: the IP can be faked (F3), and the limit is checked
  only after the body is parsed (F10).
- **Fix.**
  1. Put a semaphore around password hash and verify, sized to memory: 2 on 512 MB,
     4 on 2 GB. After a short wait (about 2 s), answer 503 with `Retry-After`.
     This covers signup, reset and re-auth too.
  2. Tune argon2 to the real instance: OWASP's m=19 MiB t=2 p=1, or m=46 MiB t=1
     p=1, aiming at 100–250 ms. Old hashes upgrade on the next login
     (`needs_rehash` already exists).
  3. Add edge limits on `/v1/auth/*` (F5).
- **Test.** Run 50 parallel logins against staging, or locally with
  `--memory=512m`. Memory stays under the limit, extra requests get 503 or 429 in
  under 3 s, and other endpoints stay responsive.

### F5. Nothing in front of the API, and the rate limiter lives in the database

- **What.**
  - Clients reach Render directly, through `*.onrender.com` and through the Vercel
    `/v1` rewrite.
  - Every limit check is a Postgres write transaction
    (`app/auth/throttle.py:32-52`). So an unauthenticated flood becomes database load.
  - The connection pool is SQLAlchemy's default: 5 + 10 connections and a 30 s wait
    (`app/db.py:54-58`).
  - On Neon's free plan, the compute is suspended once the monthly allowance runs
    out. The API is then down until the month resets ("denial of wallet").
- **Fix.**
  1. **Edge.** Give the API its own domain (`api.<domain>`) behind the Cloudflare
     proxy. Turn on WAF managed rules, per-path rate limits (`/v1/auth/*`, premium
     requests, the GST bundle) and bot protection, and let the edge cache the GST
     bundle (it already sends `Cache-Control: public` and an ETag).
  2. **Lock the origin.**
     - A Cloudflare Transform Rule adds a secret header.
     - The API's first middleware rejects any request without it, before any
       database work. Use a constant-time compare and accept two values so the
       secret can be rotated.
     - Exempt only `/health`, because Render's own health checker does not pass
       through Cloudflare.
     - If Render can turn off the `onrender.com` hostname, do that too.
  3. **First line in the app.** Add an in-memory token bucket per IP and route
     group (no database). Once there is more than one instance, move the
     high-volume counters to Redis (for example Upstash). Keep Postgres only for
     state that must survive restarts: login lockouts and code attempts.
  4. **Fail fast.** Set `pool_timeout` to 3–5 s and size the pool to the Neon plan.
     Answer 503 with `Retry-After` instead of queueing for 30 s.
- **Rollout.** Ship the app with the new `STORELY_API_URL` first. Keep
  `onrender.com` open but strictly limited for a transition window, then lock it.
- **Web topology (decision D2).** Behind Cloudflare, the API would see Vercel's IP
  for every web user. Recommended:
  - the web calls `https://api.<domain>` directly. That is the same *site* as
    `app.<domain>`, so the SameSite=Strict refresh cookie keeps working.
  - CORS allows exactly the web origin, and the CSP `connect-src` adds the API origin.
  - Remove the Vercel `/v1` and `/health` rewrites.
  - Web users sign in again once after the switch.

### F6. Production runs on free tiers

| Service | Free-tier limits | Upgrade to |
|---|---|---|
| Render | 512 MB, 0.1 CPU, one instance, sleeps when idle | Standard (2 GB, 1 CPU) or larger, at least 2 instances behind health checks |
| Neon | Compute allowance that suspends when used up; short restore window | A paid plan: no suspension, longer point-in-time restore, an autoscaling cap and spending alerts |
| Brevo | 300 emails a day | A paid plan or another provider, with a dedicated sending domain and SPF/DKIM/DMARC |
| Cloudflare | (new) | Free covers the proxy and WAF basics; Pro if more rate-limit rules are needed |

Every denial-of-service finding above gets worse on these tiers, and there is no
high availability.

### F7. Two-factor codes can be guessed with unlimited retries (*computed*)

- **What.**
  - Each correct-password login creates a fresh MFA challenge
    (`app/auth/service.py:403-419`); `login_succeeded` also clears the failure counter.
  - Each challenge allows 5 guesses (`app/auth/mfa_service.py:18`).
  - Each guess matches any of 3 codes, because of the clock-drift window
    (`app/auth/mfa.py:21`).
  - Nothing counts failures per user *across* challenges. `mfa_failed` is recorded
    but never acted on, and the user is not told.
- **Attack.** With a leaked password, loop: log in, then make 5 guesses. Each
  challenge succeeds with probability about 1.5×10⁻⁵. At one login a second, that
  is about 5 % per hour and about 70 % per day. This is exactly the case two-factor
  exists to stop.
- **Fix.**
  1. Count failed second-factor attempts per user across challenges. Above a cap
     (for example 10 an hour or 20 a day), block the second step for that user with
     `Retry-After`. Recovery codes share the same counter.
  2. Email the user: "someone signed in with your password".
  3. Limit successful first-factor logins per account while two-factor is on (for
     example 10 challenges an hour).
  4. Raise an alert (Phase 4).
- **Test.** After 10 failures spread over fresh challenges, the next attempt is
  refused even with the right code, and the email is sent.

### F8. Reset and verify codes can be brute-forced at scale (*computed*)

- **What.** Codes are 6 digits (`app/auth/codes.py:21-22`) with 5 attempts each.
  The reset route allows 15 guesses an hour per email
  (`app/routers/auth.py:310-311`), with no daily cap. Because of F3, the per-IP
  limit does not count.
- **Attack.** That is 360 guesses a day per account, about 0.036 % per account per
  day. Spread across 10,000 known emails, it gives roughly 3–4 account takeovers a
  day. Each victim gets reset emails, but many people ignore them.
- **Fix.** This applies to reset, email verification and email-change confirmation
  (they share `consume_code`).
  1. Cap failed checks per account and purpose (for example 10 a day). Past the cap,
     stop issuing codes for 24 hours and email the user.
  2. Make reset codes 8 digits or more. Reset is rare, so the extra digits cost
     little.
  3. Make `/password/forgot` return an opaque reset ID that `/password/reset` must
     send back. A guesser must then also have started that reset.
  4. Alert on spikes in reset failures.

### F9. Google sign-in auto-links emails that Google does not vouch for

- **What.** `app/auth/service.py:445-510` links a Google identity to an existing
  verified account with the same email. Google also marks non-Gmail addresses as
  verified. Google's own guidance is to treat the email as proof of ownership only
  when Google is authoritative: an `@gmail.com` address, or a token with the `hd`
  (Workspace) claim.
- **Attack.** Someone who *once* controlled `owner@myshop.in` (an ex-employee, or a
  lapsed domain bought by someone else) has a Google account on that address. They
  sign in with Google and land in the owner's Storely account. Pending invites are
  also accepted automatically at sign-in (`service.py:322`).
- **Fix.** Auto-link only for `gmail.com`/`googlemail.com`, or when `hd` is present
  and matches the email's domain. Otherwise answer `link_required`, and link only
  after the person proves the existing account (password plus 2FA, or an emailed
  code). New accounts and the "claim an unverified account" path stay as they are;
  that path is correct.

### F10. Large bodies are accepted and parsed on every route

- **What.** The 8 MiB limit is global (`app/config.py:40`, `app/limits.py`). It is
  sized for sync pushes that carry logos. FastAPI parses the JSON *before* the
  endpoint runs, so the login and signup limits (`app/routers/auth.py:196`) only
  apply after an 8 MiB parse. 8 MiB of nested JSON can turn into about 200 MB of
  Python objects.
- **Fix.** Set body limits per route in the middleware, by path:
  - 16 KiB by default;
  - larger only on the authenticated routes that need it (sync push, settings with a
    logo, imports), after checking that an `Authorization` header is present;
  - a cap on JSON nesting depth.
- **Test.** A 1 MiB post to `/v1/auth/login` gets 413 without being parsed. A sync
  push still accepts 8 MiB.

### F11. The public readiness check runs database queries

- **What.** `/health/ready` (`app/routers/health.py:22-32`) runs about five queries
  per hit, with no sign-in or limit. Vercel also exposes it
  (`storelyweb/deployment/vercel-config.ts:15-16`).
- **Fix.**
  - Point Render's health check at `/health`, which touches no database.
  - Protect `/health/ready` with an internal token, or serve a cached result
    refreshed at most every 10–15 s.
  - Remove the `/health` rewrites from Vercel.

### F12. Junk Google tokens force a key download

- **What.** `PyJWKClient` downloads Google's key set again whenever a token's `kid`
  is unknown (`app/auth/google.py:36,43`). The download is blocking I/O in the same
  thread pool argon2 uses.
- **Attack.** Junk tokens with random `kid`s trigger one outbound HTTPS call per
  request. That starves the thread pool, and Google may start throttling our IP.
- **Fix.**
  1. Check the token's shape first: three parts, an RS256 header, a sane `kid` and size.
  2. Cache Google's keys asynchronously, following Google's `Cache-Control`.
  3. Allow at most one forced refresh every few minutes; after that, an unknown
     `kid` gets a 401 with no network call.
  4. Use a dedicated small executor or an async HTTP client, so Google lookups
     cannot starve password hashing.

### F13. No database timeouts

- **What.** The API role has no `statement_timeout`, `lock_timeout` or
  `idle_in_transaction_session_timeout`. Only background jobs set a timeout (30 s,
  `app/domains/jobs.py:212`). Fifteen slow queries can stall the whole API.
- **Fix.**
  - Add `alter role storely_app set statement_timeout = '10s', lock_timeout = '3s',
    idle_in_transaction_session_timeout = '15s'` to the `0001` baseline SQL.
  - Raise the timeout with `SET LOCAL` only on known heavy reports and exports.
  - Set asyncpg's `command_timeout` and size the pool explicitly.

### F14. Email flows can be abused

- **What.** Signup, resend and forgot each allow 5 an hour per email and 10 an hour
  per (fakeable) IP. Brevo's free plan sends 300 emails a day.
- **Attack.** Burn the daily quota, so nobody can verify or reset for the rest of
  the day. Or flood one inbox with about 15 emails an hour, which brings spam
  complaints and can get the Brevo account suspended.
- **Fix.**
  - Cap emails per recipient across all flows (for example 5 an hour, 15 a day).
  - Set a global daily budget with an alert at 70 %.
  - Add Cloudflare Turnstile to web signup, forgot and resend, verified on the server.
  - Keep a suppression list for bounces and complaints.
  - Set up SPF, DKIM and DMARC on the sending domain.

### F15. Android restore trusts the backup file

- **What.** `lib/services/backup_service.dart:134-203` checks the zip, runs
  `PRAGMA integrity_check` and counts two tables, then replaces the live database
  file. Any triggers and views inside the file come with it.
- **Attack.** Someone sends a "backup" over WhatsApp, posing as the accountant or
  as support. A trigger inside it silently changes amounts or GST on new bills, or
  marks rows as changed so they sync to the cloud under the owner's account. RLS
  stops writes to *other* shops, but the owner's own data is tampered with.
- **Fix.**
  1. Build a fresh database from the app's own schema, then copy rows table by
     table using a column allow-list. No DDL from the file ever runs.
  2. Or, at minimum, refuse the file unless its `sqlite_master` matches the app's
     schema exactly, and open it with `trusted_schema=OFF`.
  3. Cap the zip and entry sizes before decoding.

### F16. Android backups are unencrypted zips

- **What.** `shareBackup` (`backup_service.dart:118`) shares a plain zip of the
  whole database through the share sheet: customers' phone numbers, GSTINs and sales.
- **Fix.** Encrypt backups with a passphrase: Argon2id or scrypt to derive the key,
  then AES-256-GCM. GCM is authenticated, so a tampered encrypted file is rejected
  (this also helps with F15). Old plain backups still restore, with a warning.
  Whether encryption is on by default is decision D3.

### F17. CI/CD supply chain

- **What.**
  - GitHub Actions are pinned by tag, not by commit (`.github/workflows/ci.yml:19,39,43,68`).
  - The production migration runs on every merge to main without approval
    (`docs/DEPLOYMENT.md:140-142`): a private repo on GitHub's free plan has no
    required reviewers.
  - There are no automatic dependency-update PRs (threat model T22).
- **Fix.**
  - Pin actions to full commit SHAs.
  - Turn on Dependabot or Renovate for actions, uv, npm, pub and Docker base images.
  - Protect main: PR required, checks required, no force-push, no admin bypass.
  - Put `migrate-production` behind a manual `workflow_dispatch` (or paid required
    reviewers), limited to `main`.
  - Add an OWASP ZAP baseline scan, Schemathesis and semgrep to CI. These were
    planned in the old plan, section 5.8.

### Low findings: one-line fixes

| ID | Fix |
|---|---|
| F18 | Add a server-issued, single-use nonce endpoint. The app passes it to `GoogleSignIn.initialize(nonce:)` (`lib/services/auth/google_auth.dart:36`); the API checks the `nonce` claim and uses it up. Also check that `azp` is our Android or web client ID. |
| F19 | Read image headers before storing; refuse anything over about 2000×2000 px. Re-encode logos and signatures on the server. Today only the magic bytes are checked (`app/domains/billing/invoice_view.py:260-275`). |
| F20 | Let the edge cache serve the bundle (F5). Keep the per-IP limit only as a backstop. |
| F21 | Decide whether owners and admins on password sign-in must use 2FA (`STORELY_REQUIRE_MFA_FOR_ADMINS`). Google users rely on Google's 2-Step. Decision D5. |
| F22 | Bump `react-router` to 8.5.1 or later: GHSA-2rq8-3rm6-2w8f and GHSA-qhgm-jj2j-75wj. Neither is reachable in a static SPA, but `npm audit --audit-level=high` fails CI. |
| F23 | Add `android:dataExtractionRules` (Android 12+) and `android:fullBackupContent` (Android 11 and older). Exclude the `FlutterSecureStorage` prefs, whose Keystore key never restores. Whether to include the shop database is decision D4. |
| F24 | Make a release build fail when `key.properties` is missing, instead of signing with the debug key (`android/app/build.gradle.kts:67`). |
| F25 | Build with `--obfuscate --split-debug-info=<dir>` and keep the symbols privately for `flutter symbolize`. |
| F26 | Bind the dates with `?` in `kpiNewProductsAdded` (`lib/db/database_kpi.dart:658-664`). It is not reachable by an attacker, but it is the one string-built value in the app. |

---

## 4. Hardening plan

Every phase ends with the security gate (section 6), including an update to
`THREAT_MODEL.md` (new entries T33 onward for these findings).

### Phase 0: this week, no architecture change

1. **Secrets and accounts** (F1, F2):
   - rotate the Neon owner password, then delete `.env.migration`;
   - move the production secrets to a vault and rotate the HMAC, Brevo and JWT keys;
   - `chmod 600` the dev keys;
   - turn on 2FA for every infrastructure account.
2. **Client IP** (F3): run the header test on a throwaway Render service, resolve
   the IP from the header Render overwrites, and add global limits that do not
   depend on the IP.
3. **Bulkheads** (F4, F10, F11):
   - a semaphore around password hashing, and argon2 tuned to the instance;
   - per-route body limits;
   - health checks that do no database work.
4. **Web** (F22): bump react-router.
5. **Proof:** the tests listed under each finding, run against local Docker with a
   512 MB memory limit.

### Phase 1: weeks 1–2, edge and capacity

F5, F6, F12, F13, F14, F19, F20:
1. Upgrade to paid tiers (decision D1).
2. Create a staging Render service tracking `dev`, on `storely-dev` Neon.
3. Put Cloudflare in front of `api.<domain>`: WAF, rate rules, origin secret, and
   `CF-Connecting-IP` as the only trusted client IP.
4. Ship the app update with the new API URL, then lock the origin.
5. Move the web app to calling the API domain directly (decision D2).
6. Add an in-process limiter, plus Redis once there are 2 or more instances.
7. Database timeouts and a fail-fast pool.
8. Async Google key cache.
9. Email budgets, Turnstile, SPF/DKIM/DMARC.
10. Image size checks.

### Phase 2: weeks 2–3, sign-in logic

F7, F8, F9, F18, F21:
- per-user two-factor failure cap with an email to the user;
- code caps and longer reset codes;
- Google linking only where Google is authoritative;
- nonce and `azp` checks;
- the 2FA policy for admins.

Each change gets an integration test in `tests/test_auth.py` /
`tests/test_google_auth.py`, and the authorization matrix stays green.

### Phase 3: weeks 3–4, Android app

F15, F16, F23–F26:
- restore rebuilds the database from the app's own schema;
- encrypted backups;
- backup rules;
- strict release signing;
- obfuscation;
- one SQL string bound properly.

Optional, after the custom domain is live:
- Play Integrity checks on sign-in to cut scripted abuse;
- certificate pinning by public key, with a backup pin and a remote off-switch;
- SQLCipher for the local database (T26), after measuring speed on low-end phones.

### Phase 4: ongoing, pipeline and operations

1. **CI/CD (F17):** SHA-pinned actions, Dependabot or Renovate, branch protection, a
   gated production migration, and ZAP, Schemathesis and semgrep in CI.
2. **Monitoring:**
   - ship structured logs to a log service;
   - alert on spikes in 5xx, 429, `refresh_reuse_detected`, `mfa_failed`,
     `login_failed` and reset failures, on the email budget, DB connection use and
     Neon compute;
   - add an external uptime check.
3. **Backups:**
   - Neon point-in-time restore of at least 7 days;
   - plus nightly encrypted `pg_dump`s to storage in a separate account, with
     object lock;
   - a monthly restore drill against a real production backup. The repo's script
     covers only local.
4. **Key rotation:**
   - verify JWTs against several keys from the environment, so the signing key can
     rotate without signing anyone out;
   - put a key ID inside MFA ciphertexts, so the MFA key can rotate;
   - write a rotation runbook.
5. **Incident runbook:** how to revoke every session, rotate keys, block at the
   edge, turn signups off (feature flag) and restore the database.
6. **Independent penetration test** before a wide launch. It is still open from the
   old plan's Phase 9 and 15.

---

## 5. Decisions needed from you

| # | Question | My recommendation |
|---|---|---|
| D1 | Budget for paid tiers (Render, Neon, email; Cloudflare Free or Pro)? | Yes. Most DoS risk comes from the free tiers. |
| D2 | Should the web call `api.<domain>` directly instead of through Vercel's `/v1` rewrite? | Yes. The API sees real client IPs, and the cookie still works (same site). |
| D3 | Encrypt phone backups by default? A lost passphrase means a lost backup. | On by default, with a clear warning, and old backups still readable. |
| D4 | Should Android's own Google backup include the shop database? | No. Keep backups to Storely's encrypted backups and the cloud, and exclude secure storage either way. |
| D5 | Require 2FA for owners and admins who sign in with a password on the web? | Yes, after F7 is fixed. |

---

## 6. Security gate (restated from the deleted `plan.md` §6)

A phase is done only when:

1. All unit and API tests pass, including the authorization matrix for every new endpoint.
2. `ruff`, `mypy`, `bandit`, `tsc`, oxlint and `flutter analyze` are clean.
3. Dependency, image and secret scans are clean, or have a written exception.
4. `THREAT_MODEL.md` is updated for what the phase added.
5. No new plain-HTTP path, no secret in git, no sensitive value in logs.
6. You have reviewed and approved it.

---

## 7. Reproducing the computed findings safely

Never against production.

- **F3:** a throwaway Render service with a temporary endpoint that echoes the
  forwarding headers. Send `X-Forwarded-For`, `True-Client-IP` and
  `CF-Connecting-IP` with made-up values and see which ones Render overwrites.
- **F4:** run the production image locally with `docker run --memory=512m`, then
  send 30 parallel logins with random emails (k6 or a short Python script). Watch
  for the OOM kill.
- **F7 and F8:** integration tests on the local stack with a throwaway account. The
  loops are short to write, and they show the counters never stop the attempts.
- **F15:** take a real backup, add `CREATE TRIGGER … AFTER INSERT ON bills …` with
  the `sqlite3` CLI, re-zip it, and restore it on an emulator.

---

Sources for F3:
[1] [Render feedback: "Send the correct X-Forwarded-For"](https://feedback.render.com/features/p/send-the-correct-xforwardedfor) ·
[2] [Render community: accessing client IPs](https://community.render.com/t/accessing-client-ips-in-a-node-express-app/36282) ·
[3] [Datadog: IP spoofing in cloud environments](https://securitylabs.datadoghq.com/articles/challenges-with-ip-spoofing-in-cloud-environments/)
