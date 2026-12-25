# Android builds (debug & release)

Use the build scripts; they read `dart_define.json` (git-ignored; copy from
`dart_define.example.json`) or environment variables and pass the right
`flutter` flags automatically.

```bash
scripts/build-debug.sh            # debug APK (build/app/outputs/flutter-apk/)
scripts/build-debug.sh run        # flutter run on a connected phone/emulator
scripts/build-debug.sh local      # flutter run against local Docker API stack

scripts/build-release.sh          # app bundle for Play (build/app/outputs/bundle/release/)
scripts/build-release.sh apk      # signed release APK for a test phone
```

You can also pass `dart_define.json` directly to Flutter:

```bash
flutter run --dart-define-from-file=dart_define.json
flutter build apk --debug --dart-define-from-file=dart_define.json
```

## What release builds need

- `android/key.properties` with the upload key (`storeFile`, `storePassword`,
  `keyAlias`, `keyPassword`). Git-ignored. Without it the Gradle release build
  stops; it never signs with the debug key.
- `STORELY_API_URL` and `STORELY_GOOGLE_SERVER_CLIENT_ID`, as environment
  variables or in `dart_define.json` (git-ignored). The API address must be
  `https://`; the script refuses anything else, and a release app built with a
  non-https address stops at start-up instead of running. `STORELY_DEV_CA_B64` must
  not be set (it is for debug builds against the local stack only).

## Version

`pubspec.yaml` holds it. The AI release is `1.1.0+9`; earlier builds used numbers up to
`+8`. Play refuses a build number it already has, so raise it for every upload. Update the
Release Notes text in `lib/screens/about_app_screen.dart` with the version.

## Storely AI

A release leaves Storely AI out unless asked: no AI buttons, no voice, and no microphone
permission. Debug builds include it. It has three helpers: Storely Analyst (chat), Storely
Biller (voice billing) and Storely Stocker (purchase bills, item lists and files).

Release in this order: **server, then website, then app**.

1. **Server** (storelyapi, `docs/DEPLOYMENT.md`):
   - Stop AI at `/platform/ai` first. Migration `0003` clears AI content stored by earlier
     versions, and an old server that is still running could store some again.
   - Migrate production from `0002` to `0012` (`0003` agents, `0004` live voice, `0005`
     billing languages, `0006` purchase return credit, `0007` purchase bill details, `0008`
     Stocker, `0009` staff jobs, `0010` supplier privacy, `0011` return discounts and staff
     limits, `0012` admin panel), before the new server code starts. The `migrate-production` CI job does this on
     `main`. While CI is paused, run `scripts/migrate-prod.sh` in storelyapi instead.
   - Set `STORELY_GEMINI_API_KEY`, from a project with billing on. On Google's unpaid quota
     Google may use the content to improve its products and people may read it. `STORELY_OPENAI_API_KEY` is optional: without it Gemini
     answers alone. Biller also needs `STORELY_AI_VOICE_ENABLED=true`.
   - Deploy, check `/health/ready`, then set the daily limits and publish the AI policy at
     `/platform/ai`. That page is also the switch that turns AI off for everyone. After a
     policy with voice seconds is published, a server from before `0004` cannot read it.
2. **Website** (storelyweb): deploy it with the same privacy policy and terms as the app.
   The hosted policy must be live before the app is sent for review.
3. **App**: set `STORELY_AI=true` in the environment or `dart_define.json` and run
   `scripts/build-release.sh`. It prints `Storely AI in this release: true`.

Before uploading, try all three helpers on a real phone against production, and update the
Play listing and data safety form from `marketing/play-store/ai-release/listing.md`. The
privacy policy names Google and OpenAI even when only one key is set.

## Obfuscation and crash symbols

Release Dart code is built with `--obfuscate --split-debug-info=symbols/<version>`.
The `symbols/` folder is git-ignored. Keep a private copy of `symbols/<version>/`
for every build you upload (for example in the team password manager's file
store); without it, crash stack traces from that version cannot be read.

To read an obfuscated stack trace:

```bash
flutter symbolize -i crash.txt -d symbols/<version>/app.android-arm64.symbols
```
