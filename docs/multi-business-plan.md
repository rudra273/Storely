# Multiple businesses (Premium) — plan

Decided 14 Dec 2026. Builds on the 8 Dec decisions (Premium on the owner's
account; Android shows add/switch business in Store).

## Decisions

1. **Premium lives on the owner's account**, not on a shop. While an owner's
   Premium is active, every business they own is Premium.
2. **When Premium ends**, all businesses stay; each falls under the free rules
   (100 items, 500 bills lifetime per shop, one phone, read-only web). No new
   business can be added until Premium is back.
3. **Up to 5 owned businesses** per Premium account (server cap, one constant).
   An account with no business may always create its first one (free).
4. **The phone keeps one SQLite file.** Data is scoped by `shop_id`; an
   "active shop" pointer picks the business; sync state is per shop.
5. Staff never need their own Premium: joining a business depends only on that
   business's owner being Premium (unchanged invite model).
6. No migrations (pre-release): edit the `0001_initial` baseline and
   `CREATE TABLE`; production is wiped after the build.

## API (storelyapi) — contract

- `app.account_subscriptions` keyed by owner `user_id` replaces
  `app.shop_subscriptions` (same columns: plan, status, starts_at, ends_at,
  revision, updated_at; same plan/status check). A row exists for every user
  (free by default).
- A shop's effective plan = its owner's account plan. `app.shop_is_premium`,
  `register_device`, `enforce_free_limit`, `require_access`, invites,
  `platform_*` functions all read it through the owner.
- `GET /v1/shops/{id}/entitlement`: same shape as today, derived from the owner.
- `GET /v1/shops`: each item adds `plan` (`free`/`premium`, effective now) and
  `is_owner`.
- `GET /v1/me`: adds `premium` (plan, effective_status, starts_at, ends_at),
  `owned_businesses` and `business_limit` (5).
- `POST /v1/shops`: allowed when the caller owns 0 shops, or their account is
  Premium and owns fewer than 5. Errors: 403 `premium_required`,
  409 `business_limit`. Concurrent creates are serialised on the account row.
- Premium requests are for an **account**: approval sets the approved owner's
  account to Premium at once when that account exists (otherwise on claim).
  Phone/web claim flows keep working; claiming never needs a free shop.
- Platform: shop list shows owner email and effective plan; the subscription
  editor is per account: `GET`/`PUT /v1/platform/accounts/{user_id}/subscription`
  (expected_revision, reason, audit event) replacing the per-shop routes.
- Docs: `docs/API_CONTRACT.md` "Free plan" and "Premium" sections.

## Web (storelyweb)

- Regenerate the API types.
- Shop switcher gains **Add business** for Premium owners under the limit; a
  create-business page (name, optional details) calls `POST /v1/shops` and
  selects the new shop. Free accounts see why (Premium needed); the no-shop
  screen is unchanged (create the first business on the phone).
- Account / subscription status shows the account's Premium and businesses
  used (n of 5).
- Platform admin: Shops shows owner; subscription editing per account.
- Remove "do not create another shop" wording.

## Android (Storely)

- Active shop pointer (`active_shop_id` in `cloud_sync_state`);
  `DatabaseHelper._activeShopId` reads it (fallback: oldest live shop).
- Per-shop sync state: pull cursors, last sync time, conflicts, document
  sequences keyed by shop. Audit every query for a missing `shop_id` filter.
- Membership: never silently pick "the oldest" shop; use the active shop, and
  ask the user to pick when signing in with several businesses and no local data.
  Cloud shops not yet on the phone are downloaded on first switch (online).
- Store → **Businesses**: list (local + cloud), switch, **Add a business**
  (Premium owners under the limit; otherwise the Premium request screen), and
  **Join a business** (pending invites). Switching rebuilds the app root so
  every cached service reloads for the new shop; billing still works offline.
- Tests: switching keeps each shop's data apart; sync per shop; free limits per
  shop; widget tests at 200 % text.

## Order

API first (contract), then web and Android in parallel against it. After the
build: wipe production, install on the phone, user verifies from the start.
