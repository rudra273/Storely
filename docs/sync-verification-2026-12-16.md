# Storely sync verification on 16 December 2026

## Environment and scope

One Samsung Galaxy S24 Ultra (SM-S928B) ran debug integration tests over USB ADB.
The Mac forwarded a local TLS API and Mailpit to the phone over loopback.
Accounts, mail, keys and PostgreSQL 18 data were disposable. The API used
test settings with higher rate limits and cheaper password hashing.
A second authenticated client made concurrent edits. Offline requests and a
lost HTTP response were injected in the app transport. SQLite was closed and
reopened. The tests did not disconnect the phone radio or kill the OS process.

## Results

| Check | Observed result |
| --- | --- |
| Free account, Keystore and TLS | Four tests passed. 100 products reached the server. The extra product stayed queued across retries and all 101 remained local. The app rejected untrusted TLS and plaintext configuration. |
| Atomic sales and billing | Three tests passed. Replayed posting produced a single invoice and stock movement. The tests covered snapshot drift, insufficient stock, reconciliation, payments, credit notes and cancellation. |
| Shared feed | The Android test recovered an offline write after SQLite reopen and a lost acknowledgement after commit. A concurrent edit woke the authenticated socket, both versions were preserved through conflict detection, and selecting the server copy converged. |
| Live Flutter engine on Mac | All 17 cases passed against the test API, including two offline bill issuers, simultaneous cancellations, cross-shop denial, staff permissions, web changes, stock rebuilds, report parity, pagination and repeat sync. |
| Local concurrency | 16 workers sent 100 batches of 10 products to one shop. All 1,000 writes succeeded. Median batch latency was 97 ms and p95 was 181 ms in one short run. Of 32 competing edits with the same base version, one succeeded and 31 received changed_elsewhere. Pages of 37 returned all 1,000 distinct products once. |
| Schema rehearsal | Applied the previous Git SQL baseline to an empty scratch database. Seeded a shop and category, then applied the revised 06_sync.sql twice in separate transactions. The original category survived and a later edit appeared in the feed. |

## A failure found on repeat testing

A real Android client saw the connection close before response headers on
a product GET. The API client now retries once on a transport ClientException
before headers for authenticated GET requests with unchanged credentials.
This path never resubmits a write. The isolated phone runner passed on
repeat, as did 67 focused Flutter tests and static analysis.

## Physical device precautions

During the initial run Flutter removed the original com.storely package at
teardown because the QA application ID differed from the Android namespace.
The owner confirmed the original installation contained test data. The original
package was left uninstalled. Use scripts/test_phone_sync.py for physical devices.
It builds in a temporary directory, changes both identifiers to com.storely.syncqa16
and passes --no-uninstall. Always use a dedicated test phone or verify a recent
backup before running device tests. Never supply a merchant account.

The runner expects a disposable API at localhost port 18443 and Mailpit at
127.0.0.1 port 18025, both forwarded over ADB. Provide a debug CA and a fresh
synthetic premium shop per native test. The free-account test requires normal
free registration. Run python3 scripts/test_phone_sync.py --help for arguments.

## Remaining release checks

- Rehearse deployment and rollback on a representative sanitized database with backups.
  An already stamped 0001 database will skip the revised baseline during alembic upgrade.
- Validate the signed release build, production proxy WebSocket support, session
  pooling for LISTEN, production throttling and subscription changes in staging.
- Exercise two physical phones, OS process death, network transitions, extended
  offline operation, disk exhaustion and interrupted upgrades.
- Measure sustained peak load and hot-shop contention under realistic data
  volumes. The local timings are a smoke test and provide no capacity guarantee.
- Complete an independent security review and validate compatibility for old
  clients and sales that still use generic row uploads.
