# Admin panel plan

Status (25 Dec 2026): phases 1 and 2 are built and tested locally for the server (migration `0012`)
and the website. Not deployed. Contract: `storelyapi/docs/ADMIN_PANEL_CONTRACT.md`.
The app shows the update message and notices, and the privacy text is updated (25 Dec 2026).
Release steps: [go-live.md](go-live.md). Phase 3 is not started.
Goal: one modern panel at `/platform` on the website to run Storely in production:
people, shops, Premium, usage, AI, health and support.

## What exists (checked in the code, 25 Dec 2026)

| Page | Does | Missing |
|---|---|---|
| Overview | 10 counts for right now | Charts, trends, sign-ups, active use, AI, errors |
| Premium requests | Contact, approve, reject | Payments received, renewal reminders |
| Shops | Search, plan filter, change Premium | A page per shop: staff, devices, usage |
| AI management | Limits, models, stop switch, 7 days of totals | Use per shop, money, agents, trends, warnings |
| Audit history | Premium decisions | AI limit changes and account actions in one list |

Access is strong and stays as it is: developer grant given by hand, two-factor, and every
request checked again. The panel's server functions never open a shop's own tables to it.

Gaps found:

- There is **no Users page**. `app.users.disabled_at` blocks sign-in, but nothing sets it.
- **Usage has no history.** The server keeps only the last sync time of a shop, so daily active
  users and returning users cannot be worked out for past days. Counting starts when we add it.
- **AI use is not kept per shop**, and spend is not shown or capped. `gemini-3.8-live` voice calls
  report no tokens (18 of 18 locally), so their cost would show as unknown.
- **No crash or error reports** from the app, website or server beyond server logs.
- **The app cannot be told to update**, and there is no notice or maintenance message. This has
  to ship inside an app version before it can be used.
- "Registered accounts" says "with or without a shop", but it counts only owners of a live shop.

## The panel

One left menu, search across users and shops, light and dark, same design as the web app.

1. **Home.** Key numbers with change against the period before, charts, and a "Needs attention"
   list: open requests, Premium ending soon, AI near its limit, errors rising, sync refusals.
2. **Users.** Search, filters (new, active, quiet, Premium, blocked). A page per person: shops
   and roles, devices and app version, sign-ins, plan, AI use, notes, history.
   Actions: block or unblock, sign out everywhere.
3. **Shops.** The list as now, plus a page per shop: owner, staff and jobs, devices, last sync,
   counts of items, bills and purchases, Free limit used (100 items, 500 bills), AI use.
4. **Premium.** Requests, active, ending in 7 or 30 days, ended. Record a payment by hand
   (amount, date, method, reference), so income and renewals can be reported.
5. **Usage.** Active users and shops, returning users, feature use, app versions.
6. **AI.** Uses by helper, by shop and by day; tokens and estimated rupees; failures; share of
   daily limits used. Daily money limit that stops AI. The limits and models page moves here.
7. **Health.** Server errors and slow routes, sync refusals, email failures, database size, app
   crashes by version.
8. **App control.** Minimum and latest app version, a notice for everyone, maintenance message.
9. **Audit.** Every admin action in one list, with who, when and why.

## Numbers and what they mean

| KPI | Meaning | Source |
|---|---|---|
| New accounts, new shops | Created per day | Already stored, full history |
| Set-up rate | New accounts that make a first synced bill within 7 days | Already stored |
| Active users: day, week, month | Signed-in people who used the app or web that day | New, from launch |
| Returning users | New users still active after 7 and 30 days | New, from launch |
| Active shops | Shops with at least one synced bill that day | Bill dates already stored |
| Feature use | Shops using bills, purchases, expenses, staff, returns | Counted from existing rows |
| Free limit | Shops past 80% of 100 items or 500 bills | Counted from existing rows |
| Premium | Active, new, renewed, ended; free to Premium rate | Already stored |
| Income | Payments you record | New |
| AI uses | By helper, day, shop, Free or Premium | Totals stored; per shop is new |
| AI cost | Tokens × price you enter. An estimate, not the provider's bill | New |
| App versions | Active devices by version | From sign-in records |
| Errors | 5xx and refused syncs per route per day | New |

Days are India days. Offline-only use is never seen, so every page says "synced".
"Shop sales value" is left out on purpose: it is the shop's private business.

## Data rules

- Counts only. No bill amounts, customer names, items, AI questions or answers in the panel.
- Personal usage rows are kept 400 days and go when the account is deleted.
- Block, sign out and payment entries need a reason and are written to the audit list.
- Signing in as a user, or opening a shop's bills, is not offered.
- The privacy policy says operators see "account and shop metadata" and lists it. Usage counts,
  notes, payments, error reports and blocking must be added to it in the app, website and
  rosmox.com before this goes live.

## Server work

New additive migration `0012`, control data only, no access for the normal app role except
through checked functions, like the existing `platform_*` ones:

- `app.usage_days` (day, account, shop, app or web, version), one row a day.
- `app.ai_shop_usage` (day, shop, helper, uses, failures) and `app.ai_model_prices`.
- `app.error_days` (day, route, status, count): grouped, no request content.
- `app.premium_payments`, `app.platform_notes`, `app.app_notices` (versions and messages).
- Functions for each page, all calling `app.require_platform_admin`, with row limits.
- Refuse to block or sign out another developer account, or yourself.

The usage write is one small insert per person per day, so syncing does not slow down.

## Order

**Phase 1: before this release.** What cannot be added back later, and what you need on day one.
- Start recording usage, AI per shop, and errors.
- App: update message, notice and maintenance message.
- New look and menu; Home with charts; Users with block and sign out; shop pages; AI use and
  estimated cost; fix the "Registered accounts" count.
- Privacy policy text.

**Phase 2: just after release.**
- Premium payments and renewals; notes; app control page extras; returning users (needs
  weeks of data anyway); daily AI money limit; full audit list; CSV export.

**Phase 3: later.**
- App crash reports; alerts by email; a support role that can look but not change.

Each phase: demo of the screens first, then server, then web, then app. Checks: tests that a shop
owner, staff member and developer without two-factor are refused on every new function; that no
page returns business content; the 0011 → 0012 upgrade on data; today's live app on the new server.

## Decisions for the owner

1. Is the panel for Storely only, or for other ROSMOX products too? This plan assumes Storely only.
2. Hold the release for Phase 1 (recommended), or release now and lose usage history until then?
3. Will anyone other than you use it soon? If so, the look-only support role moves to Phase 1.
