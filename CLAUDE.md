# Storely — Project

Storely is a Flutter app (Android, live on Play Store) for shop owners to manage
products and create bills. Local SQLite (`lib/db`) + optional cloud sync
(`lib/services/cloud_service.dart`).

The UI design system lives in `lib/theme/` (colors, spacing, radius, typography,
shared widgets). Consume those tokens and shared widgets — do not hand-roll
`Container` decorations, magic spacing/radius numbers, or one-off card styles.
The [design guide](UI/claude-designs/02-design-profile.md) explains the look; picture
and logo sources are listed in [UI/README.md](UI/README.md). Use the semantic
`AppColors.…Of(context)` helpers for light and dark mode and `AppText` for
typography. See the [logo guide](docs/android-logo.md) for icon assets.
Screens must fit at 200% text (`test/app/large_text_test.dart`) and keep 48 dp
touch targets.
Do not change the bottom navigation (`AppShell` / `_BottomNavBar` in
`lib/main.dart`) or app flows/navigation without being asked.

---

## Related projects (own-server migration)

Storely is moving off Supabase to our own backend, plus a desktop web app. The
master plan, phases and open questions are in [`plan.md`](plan.md) — read it
before touching anything cloud-related.

| Project | Path | Stack |
|---|---|---|
| Mobile app (this repo) | `/Users/rudra/projects/Storely` | Flutter, SQLite, optional sync |
| API server | `/Users/rudra/projects/storelyapi` | Python 3.14, FastAPI, PostgreSQL 18 |
| Web app | `/Users/rudra/projects/storelyweb` | React, TypeScript, Vite, Node 26 |

- Everyone signs in (decided 8 Dec 2026): language → Google sign-in → create shop
  (`AppGate` in `lib/main.dart`). Android shows Google only; email + password
  stays on the web. Phone-number sign-in comes later as another identity
  (`app.user_identities` in storelyapi). Setup: `docs/google-sign-in-setup.md`.
- Owners can bill offline without a deadline. Staff and admins require live
  membership in a Premium shop. Free allows one mobile cloud session.
  Each Free business syncs 100 items and 500 bills including
  deleted rows. Additional records stay local. Premium adds staff, concurrent
  sessions, web editing and more businesses. See
  [Mobile access architecture](docs/mobile-access-architecture.md).
- Link the Terms of Service and Privacy Policy beside Google login on both
  sign-in paths. Ask separately after authentication before reading or
  reporting the analytics installation ID. Honor each account's choice on
  this installation. Keep analytics independent of billing registrations
  and access decisions. Preserve local files on logout.
- The web app is cloud-only and talks only to `storelyapi`, never to Supabase.
- Android uses only the Storely API. No alternate backend SDK, keys or setup UI.
- Storely is in production (first Play release: 1.0.0, closed testing). Every schema
  change ships as a migration; released schema is never edited in place.
  One release has one migration: until it is in production, add to that one instead of
  creating more. Cloud rules: storelyapi `docs/MIGRATIONS.md`. For
  SQLite, see Migrations below. Never wipe a database that holds users' data.
- Security first: everything is encrypted in transit, and every phase passes the
  security gate in plan.md section 6. Develop locally in Docker.
- The verify-before-you-build rule below applies in all three projects.

---

## Working rule — verify before you build (REQUIRED)

When I report a defect or request a feature, do **not** start coding immediately.
First investigate the codebase and confirm with me:

1. **Is it a real defect?** Reproduce the logic in the actual code. Read the
   relevant file(s) and trace the behavior before agreeing something is broken.
   If the code already behaves correctly, say so and show me where.
2. **Is it already implemented?** Search for existing handling (the feature,
   a similar helper, a flag, a screen) before adding anything new. We must not
   duplicate what already exists.
3. **Report findings, then wait.** Tell me what you found — "real defect, here's
   the cause", "already implemented at `file:line`", or "not a defect because
   …". Only after I confirm should you begin the actual change.

Do not skip this step because a task "looks like a one-liner." A wrong or
duplicate change is more expensive than a five-minute check.

---

## Android / Flutter engineering guide (medium-level)

This codebase uses plain `StatefulWidget` + `setState` and a `DatabaseHelper`
singleton for SQLite — **not** Riverpod/Bloc/GetX. Match the existing pattern;
do not introduce a state-management package or rearchitect unless I ask.

### Correctness & async safety
- **Never use a `BuildContext` across an async gap without re-checking
  `mounted`.** After every `await`, guard with `if (!mounted) return;` (for
  `State.context`) or `if (!context.mounted) return;` (for a captured context)
  before navigating, showing a snackbar/sheet, or calling `setState`. This is
  the single most common source of crashes here.
- Keep `flutter analyze` **clean** after every change — treat lints
  (`use_build_context_synchronously`, unused imports, etc.) as errors, not noise.
- Wrap DB writes that can fail (constraints, sync) and surface failures to the
  user; don't swallow exceptions silently.

### State & rebuilds
- Prefer `const` constructors everywhere they apply — they let Flutter skip
  rebuilds and are cheap correctness wins.
- Keep `setState` calls scoped to the smallest widget that owns the state; don't
  call it on a large ancestor when a small leaf changed.
- Don't recreate `Future`s inside `build` for `FutureBuilder` — cache them in
  `initState`/state, and handle waiting / error / empty / data states explicitly.

### Lists & performance
- Use `ListView.builder` / `.separated` (lazy) for any list that can grow —
  never a `Column`/`ListView(children: [...])` over a full dataset.
- Dispose every `TextEditingController`, `ScrollController`, `AnimationController`,
  and `StreamSubscription` in `dispose()`.
- Do heavy work (parsing, large queries, PDF/report generation) off the build
  thread; keep `build` methods pure and fast. Use `compute`/isolates for genuinely
  expensive CPU work.
- Avoid unbounded `Opacity`, `ClipRRect`, and large `BackdropFilter` layers in
  hot paths; they're expensive on lower-end Android devices (our user base).

### UI & widget hygiene
- Extract UI into private `_Widget` classes (the existing style) rather than long
  build methods; refactor UI only — don't entangle DB/state changes into a
  "styling" change.
- Use `withValues(alpha:)` (not the deprecated `withOpacity`).
- Respect safe areas / keyboard insets (`SafeArea`, `MediaQuery.viewInsetsOf`)
  for bottom sheets and forms.

### Data, money & release
- This is a billing app: never let `double` money arithmetic drift — round at
  display and compare with a small epsilon (the bill model already does this in
  `_balanceDue` / `_paymentStatus`); follow that pattern.
- Treat the SQLite schema with care: every change needs a migration path, so
  existing users' local data never breaks.
- **Migrations:** every schema change is an additive migration.
  - **One release, one migration.** Never edit a released one. Until a release is
    out, put all its schema changes in the same one.
  - **Cloud PostgreSQL:** follow storelyapi `docs/MIGRATIONS.md`. CI checks it.
  - **SQLite** (`lib/db/database_schema.dart`): raise `version` in `_initDB` once per
    Play release (1.0.0 has 31, the open 1.1.0 has 33; keep 33 until it is out), add
    the column or table to `_createCleanSchema` for fresh installs, and add an
    add-if-missing step (`_ensureV32Columns` onward, built on `_ensureColumns`) to
    `_upgradeDB` and `_ensureSchema` for existing phones. Data changes go in
    `_runOneShotMigrations` with their own marker. Test opening a database from
    the previous version.
  - Never drop or rename populated tables or columns without a data-preserving plan.
- Before release work, verify on a real/older Android device, bump the version
  appropriately, and keep the build reproducible (`scripts/build-release.sh`: upload key,
  https API, obfuscated; see docs/release.md).

### Useful commands
```
flutter analyze
scripts/build-debug.sh run  # debug on device/emulator (uses dart_define.json)
scripts/build-debug.sh      # debug APK (uses dart_define.json)
scripts/build-release.sh    # release: obfuscated, symbols in symbols/ (git-ignored)
```
