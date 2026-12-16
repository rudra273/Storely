# Google sign-in setup

Storely's Android app signs everyone in with Google. The app asks Google for an
**ID token** and sends it to `storelyapi` (`POST /v1/auth/google`), which checks
it against Google's public keys and signs the person in.

Google needs three OAuth clients in one Google Cloud project. Only the owner of
the Google Cloud / Play Console accounts can create them.

## 1. Google Cloud project and consent screen

1. Open <https://console.cloud.google.com/> and create (or pick) a project, for
   example "Storely".
2. **APIs & Services → OAuth consent screen**: user type **External**, app name
   "Storely", support email, logo, and the privacy policy URL. Scopes: only the
   defaults (`openid`, `email`, `profile`).
3. While the app is "Testing", add your own Gmail as a test user. Publish it
   before the Play release.

## 2. Web client (the one the server checks)

**APIs & Services → Credentials → Create credentials → OAuth client ID →
Web application**, name "Storely API".

The web app signs in by sending the browser to Google's own page, which returns to
`/auth/google`. Under **Authorized redirect URIs** add every web address you use:

- `https://<your web domain>/auth/google` (production web)
- `http://localhost:5173/auth/google` and `http://localhost:5174/auth/google`
  (local `npm run dev`)

Google refuses `.localhost` names such as `app.storely.localhost`, so on the local
`make dev` address use email sign-in, or test Google on `http://localhost:5173`.

The Android app needs no redirect URI. The web reads the client ID from
`GET /v1/auth/google/config`, so Vercel needs no extra setting.

Copy its client ID (`…apps.googleusercontent.com`). It is used in two places:

| Where | Setting |
|---|---|
| `storelyapi` `.env` (local) and Render | `STORELY_GOOGLE_CLIENT_IDS=["<web client id>"]` |
| Android build (`--dart-define`) | `STORELY_GOOGLE_SERVER_CLIENT_ID=<web client id>` |

For local development also put `STORELY_GOOGLE_SERVER_CLIENT_ID=<web client id>`
in `storelyapi/.env`; `scripts/mobile-dev-defines.sh` then adds it to the
Flutter flags. Restart the API after changing `.env`.

## 3. Android clients (one per signing key)

**Create credentials → OAuth client ID → Android**, package name `com.storely`,
and the key's **SHA-1**. Make one for each key that signs an APK you install:

| Key | SHA-1 |
|---|---|
| Debug key on this Mac (`~/.android/debug.keystore`) | `E8:4F:99:36:85:37:B7:74:60:36:F1:C2:7F:31:32:38:BD:E6:8B:70` |
| Play App Signing key (what Play Store users get) | Play Console → Storely → Test and release → App integrity → App signing key certificate → SHA-1 |
| Upload key (only if you install locally built release APKs) | `keytool -list -v -keystore <your upload keystore>` |

These Android clients are not put in the app; Google matches them by package
name and signing key. Without the right one, sign-in fails with a "developer
error" / configuration error on the phone.

## 4. Build and run

```bash
flutter run $(../storelyapi/scripts/mobile-dev-defines.sh)
```

Release builds need `STORELY_API_URL` and `STORELY_GOOGLE_SERVER_CLIENT_ID`;
build them with `scripts/build-release.sh` ([release build](release.md)). A build without them shows "Sign-in is not set up in this
build of the app." on the login screen and cannot be used.

## How accounts are matched

- First Google sign-in with a new email: a verified account is created (no
  password).
- Same Google account again: matched by Google's stable user id (`sub`), even if
  the Gmail address changes.
- An existing **verified** password account with the same email: Google is linked
  to it; the password keeps working on the web.
- An existing **unverified** account with that email: never proven to belong to
  anyone, so the Google user takes it over; its password is cleared and its
  sessions are ended.
- Pending staff invites for that email are accepted on sign-in, as before.
