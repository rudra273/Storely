# Go live: release 1.1.0

Everything is on `dev`. Do these in order: **server, website, company site, app**.
Never paste keys in chat or git.

## 1. Open the pull requests

Push `dev` in Storely, storelyapi and storelyweb, and open a PR from `dev` into `main` in each.
Do not merge yet.

## 2. Settings in Render (storely-api → Environment)

| Name | Value |
|---|---|
| `STORELY_GEMINI_API_KEY` | Gemini key from a Google project **with billing on** |
| `STORELY_AI_VOICE_ENABLED` | `true` |
| `STORELY_OPENAI_API_KEY` | Optional backup. Leave out to use Gemini only |
| `STORELY_CORS_ORIGINS` | `["https://storely.rosmox.com"]`, so voice billing on the website can connect |

Check that these are already there; the app and website cannot sign in without the Google ones:
`STORELY_GOOGLE_CLIENT_IDS`, `STORELY_GOOGLE_ANDROID_CLIENT_IDS`, `STORELY_HEALTH_TOKEN`,
`STORELY_DATABASE_URL`, `STORELY_BREVO_API_KEY`, `STORELY_EMAIL_FROM`, `STORELY_JWT_PRIVATE_KEY_B64`,
`STORELY_CODE_HMAC_KEY`, `STORELY_MFA_KEY`.

- Keep `STORELY_GOOGLE_NONCE_REQUIRED` as it is now. Do not change it in this release.
- Do not set `STORELY_AI_GPT_LIVE_SHOPS`.
- Choose **Save only**, so the old code does not redeploy. Auto-deploy must be off while GitHub
  Actions is paused, so that merging does not start the new server before the migration.

Website (Vercel, Production only): `STORELY_API_ORIGIN=https://storelyapi.rosmox.com` is already set.
Add `VITE_STORELY_VOICE_ORIGIN` = `wss://storelyapi.rosmox.com` before merging the website PR. Without
it, voice billing on the website cannot connect. Vercel's preview check on pull requests fails on
purpose, because Preview has no server address.

## 3. Database (production goes from 0002 to 0012)

1. Press **Stop AI** at https://storely.rosmox.com/platform/ai.
2. Take a **Neon snapshot** of `storely-prod`. Revisions `0003` and `0006` cannot be undone.
3. On the Mac, in storelyapi on the committed `dev`, before merging anything:
   `scripts/migrate-prod.sh status`, then `scripts/migrate-prod.sh upgrade`.
   All revisions run together: if one fails, nothing changes. The old server keeps working on the
   new database, so this can be done first.

## 4. Server, website, company site

1. Merge the storelyapi PR, then Render → **Manual Deploy**. Then https://storelyapi.rosmox.com/v1/app/status must answer `200`.
2. Merge the storelyweb PR. Vercel deploys it.
3. Push rosmox `main`: the new privacy policy goes live. It must be live before Play review.
4. In the admin panel: Storely AI → Limits and models → publish the limits (Premium 20 questions,
   10 voice; 30 voice for all shops). Set a daily money limit under Use and cost.
5. Check on the live site: sign-in, a phone sync, a bill, a purchase, each AI helper.

## 5. App

1. Merge the Storely PR.
2. `STORELY_AI=true scripts/build-release.sh`. It must print `Storely AI in this release: true`.
3. Try it on a real phone against production, then upload it to Play.
4. Update the listing and data safety form from `marketing/play-store/ai-release/listing.md`.
5. When 1.1.0 is available to everyone: App control → Ask to update, latest version `1.1.0`.
   Only apps from 1.1.0 on can show the message.

## If something goes wrong

Press Stop AI first. The old server works with the new database only until step 4.4 and until the
new website or app is out. After that, fix forward. Delete `storelyapi/.env.migration` when GitHub
Actions runs again.
