# Storely

Storely is an offline-first Flutter billing app for Android. Each Google
account has its own local SQLite file. Owners can bill offline after setup.
Staff and admins need internet and a Premium shop. Free allows one active
mobile cloud session per account. Each shop can sync 100 items and
500 bills on Free. The web is read-only on Free.

See [Mobile access and account storage](docs/mobile-access-architecture.md)
for authentication, recovery, privacy and the release checklist. Remaining
work is tracked in [plan.md](plan.md). For local API integration run

```sh
flutter run --dart-define=STORELY_API_URL=https://api.example.com
```

Use `STORELY_DEV_CA_B64` for a local development CA in debug builds only. No backend
URL/key setup is exposed to users. Legacy cloud preferences are retired without
clearing SQLite; API onboarding is explicit. The cloud schema lives in
storelyapi (`migrations/sql/`).

## Testing

For a small UI change, check the screen visually and run just its widget test,
such as `scripts/test.sh test/settings/bill_settings_screen_test.dart`.
For a change that affects a whole flow, run its feature folder, such as
`scripts/test.sh test/checkout`. Use `scripts/test.sh quick` for billing math
and product codes. Run the full suite with `scripts/test.sh` after changes to
shared widgets, database logic or sync, and before merging. Run the relevant
device tests when changing hardware or platform behavior.

Run `flutter pub get` after checkout or dependency changes. The local runner
uses one worker at reduced scheduling priority and skips package resolution.

Keep new tests beside their feature under `test/`. Shared SQLite and widget
helpers live in `test/support/`. Run `flutter analyze` for static checks.
Device tests in `integration_test/` run separately. Live API tests and invoice preview
generation require explicit environment settings and skip on a normal run.
The API scripts and shared fixture tooling depend on the root-level test paths.

## Release builds

Use `scripts/build-release.sh`
(upload key, https API address, obfuscated with private symbols; see
[release build](docs/release.md)).

Premium sync covers 17 tables, including held/draft carts and nine portable
preferences. A clean restore rebuilds local IDs from UUIDs. Other-device carts
are view-only backups; only their original device can resume them. Printer pairing
and app lock stay local. See [data mapping](docs/DATA_MODEL_PARITY.md).

Premium is requested by the signed-in owner for the open business (Store →
Request Premium; `POST /v1/me/premium-requests`). Approval turns Premium on for
the account and all its businesses; the phone shows it after its next plan
refresh. There are no shop codes or claim steps. See
[request guide](docs/WEB_PREMIUM_REQUESTS.md).
