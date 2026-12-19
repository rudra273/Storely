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

## Obfuscation and crash symbols

Release Dart code is built with `--obfuscate --split-debug-info=symbols/<version>`.
The `symbols/` folder is git-ignored. Keep a private copy of `symbols/<version>/`
for every build you upload (for example in the team password manager's file
store); without it, crash stack traces from that version cannot be read.

To read an obfuscated stack trace:

```bash
flutter symbolize -i crash.txt -d symbols/<version>/app.android-arm64.symbols
```
