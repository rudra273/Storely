# Storely: what is left to build

Updated 26 Dec 2026. This file lists only work that is **not built yet**, across
the three projects:

- Mobile app: `Storely` (Flutter)
- API: `storelyapi` (FastAPI, PostgreSQL)
- Web app: `storelyweb` (React)

Finished plans were deleted; git history keeps them. When something here is
built, delete its line.

Decisions already made, still in force:

- Everyone signs in. Android uses Google only; the web uses Google or an
  emailed code.
- Owners can bill offline without a deadline. Staff and admins require live
  membership in a Premium shop. Free allows one mobile cloud session. Each shop can sync 100 items and 500 bills. Web is read-only.
- Premium is on the owner's account. It allows up to 5 businesses, staff, more
  phones and web editing. When it ends, every business follows the free rules.
- Two-factor is only for developer accounts, to open the developer console.
  Shop owners and staff never see it (decided 15 Dec 2026).
- Production rules from release 1.0.0 (closed testing, Dec 2026): every schema change
  is a migration. One release has one migration (storelyapi `docs/MIGRATIONS.md`), and no database with
  users' data is wiped. Details are in `CLAUDE.md`.

Reference docs, kept on purpose:

| Doc | What it is |
|---|---|
| [Mobile access architecture](docs/mobile-access-architecture.md) | Sessions, storage, offline operation and backups |
| [UI/README.md](UI/README.md) | Design guide, logo and 3D picture sources |
| [AI chat contract](docs/AI_CHAT_CONTRACT.md) | How Storely AI chat works today |
| [AI upgrade plan](docs/upgrade_ai.md) | Shared design for the Analyst and Biller agents; built and live on the server |
| [AI agents contract](docs/ai-contract/README.md) | Messages, tools and shared test cases for the upgrade; built and live on the server |
| `docs/android-logo.md` | Brand colours |
| `docs/google-sign-in-setup.md` | Google sign-in setup |
| `docs/DATA_MODEL_PARITY.md` | Phone ↔ cloud data mapping |
| `docs/WEB_PREMIUM_REQUESTS.md` | Premium requests |
| `docs/invoice_view_contract.md` + `invoice_view_vectors.json` | Invoice contract |
| `docs/sync_data_contract.json` | Sync contract |
| `docs/security-hardening-plan.md` | Security findings, in full detail |
| storelyapi `docs/API_CONTRACT.md`, `DEPLOYMENT.md`, `OPERATIONS.md`, `THREAT_MODEL.md`, `PURCHASE_RECEIPTS.md` | API reference |
| storelyweb `docs/naming.md` | Web wording |

---

## Bugs to fix

Each bug is checked in the code before it is added. Fix only when the owner says
so, then delete the line.

| # | Where | Bug | Cause and planned fix |
|---|---|---|---|
| | | None open. | |

## 1. Loose ends from recent work

- **e2e `web-requests.cjs`** approves two requests for the same owner. That now
  returns 409 `already_premium`, so fix the script. The e2e scripts were not
  run after the multi-business change.
- **Invites are accepted without asking.** `GET /v1/me` and sign-in join
  pending invites silently. Let the person accept or decline. (Google sign-in
  for an unproven email no longer joins them since F9.)
- **Delete account keeps this phone's data.** It should offer a backup, then remove the
  local file. Data kept from an earlier account ("orphan" file) cannot be merged into
  another account's file; it is only kept.
- **Sync checks not done yet:** two real phones at once, the app killed mid-sync, a full
  disk, long offline use, and sustained peak load on one busy shop.
- **Phone check of multi-business:**
  1. The My business row.
  2. Add a business while free (shows the upgrade sheet).
  3. Premium approval.
  4. Adding a second business and switching between them.

## 2. Accounts and sign-in

- **Android acceptance** on two devices following the
  [mobile release checks](docs/mobile-access-architecture.md#release-checks).
  Include the 17 Dec legacy phone and local removal with records over quota.

- **Phone-number sign-in (OTP)** as another identity. The table
  `app.user_identities` already allows it; there is no API or screen yet.

## 3. Security

Built 16 Dec 2026 (storelyapi and storelyweb `dev`, this branch): F3
(our own client-IP rule plus service-wide limits), F4, F7, F8, F9, F10, F11,
F12, F13, F14 (caps and budget), F17 (repo part), F18, F19, F24, F25, F26.
Full detail is in `docs/security-hardening-plan.md` and storelyapi
`docs/THREAT_MODEL.md` (T33–T45).

- **Before deploying to main:**
  - Render: set `STORELY_GOOGLE_ANDROID_CLIENT_IDS` (the API refuses to start
    without it while Google sign-in is on) and `STORELY_HEALTH_TOKEN`.
  - `migrate-production` is now started by hand on `main`.
  - Phones on older builds send no Google nonce. Set
    `STORELY_GOOGLE_NONCE_REQUIRED=false` until the new app is out.
- **Still open (outside the code or needs a decision):**
  - F1, F2: production keys and the owner URL on the laptop (no rotation for now).
  - F3: the header test on a throwaway Render service.
  - F5, F6, F20: edge (Cloudflare), paid tiers, API domain (D1, D2).
  - F14: Turnstile, a bounce suppression list, SPF/DKIM/DMARC.
  - F17: branch protection and other GitHub settings.
  - F15, F16, F23: phone backups, later (owner, 16 Dec 2026).
- **Account deletion with Google** still gets a token without a nonce; add it if
  the API starts asking for one there.
- **Old browser e2e scripts** (`storelyweb/e2e/live.cjs`, `platform.cjs`,
  `onboarding.cjs`, …) still use the web's old password sign-in, and Chromium
  sends `*.localhost` to its own loopback. Rewrite them on the pattern of
  `e2e/security.cjs` (`make e2e-security`).

## 4. Billing (Android)

From the 4 Dec billing redesign. Phase 1 (item picker) is built.

- **Bill page:**
  - Replace the checkout sheet (`lib/screens/scan/bill_checkout_sheet.dart`)
    with a document-like bill page: compact header, dense items, inline summary
    and payment, and a sticky Save & New | Generate Bill bar.
  - Keep held bills, duplicate, amount-only bills and draft recovery working.
- **Line-edit sheet:** price, qty, unit, discount, **GST per line**, with a live
  breakdown.
- **Bill settings toggles:** turned-off fields don't show on the bill page.
- **Not planned:** due date, additional charges, TCS/TDS, voice search, required
  party.

## 5. GST and HSN

- **Rate table review:** the owner and a CA must review `gst_rates.csv` before
  release. Wrong rates go onto real invoices.
- **Rate coverage:**
  - Goods today: common goods only.
  - Not covered: services (SAC rates), tobacco, bricks, handicrafts.
- **HSN search on the category screen.** It is built for the item form only.

## 6. Purchases

- **Duplicate bills from an unsynced phone.** The web and Android share a file key,
  and one supplier bill number counts once in a financial year. A phone that has not
  synced yet checks only its own purchases, so the server finds the repeat later,
  after that phone's stock is already added.
- **Correct a saved purchase** (bill number, date, notes) without reversing it.
- **Freight and bill discount in item cost.** Today they change what is owed only.
- **Bill photo** kept with the purchase.
- **Input GST report** (GSTR-2, credit, reverse charge). Line GST is saved already.
- **Last five prices** of an item from each supplier.

## 7. Invoices and printing

- **More document types on the invoice templates:**
  - estimate/quotation (convert to bill), delivery challan, proforma;
  - payment receipt, purchase and debit-note PDFs;
  - a numbering series per document type.
- Festive templates and a custom template editor.
- Wi-Fi and USB thermal printers. Today only Bluetooth is supported on Android,
  and browser print on the web.
- Direct WebUSB printing on the web (Chrome-only).

## 8. Feature backlog (not built anywhere)

From the Nov 2026 competitor comparison (Vyapar, myBillBook). None of these
exist in the app, API or web.

- **Documents:**
  - quotation/estimate, proforma invoice;
  - sales order, purchase order, delivery challan;
  - recurring invoices;
  - other income;
  - asset sale/purchase;
  - party-to-party balance transfer;
  - recycle bin and restore.
- **Invoice fields:**
  - multi-currency and exchange rate;
  - customer PO number/date;
  - e-way bill / IRN fields;
  - settlement discount/write-off;
  - free quantity on sales;
  - last-five-prices hint;
  - transport fields;
  - loyalty points.
- **Items:**
  - primary/secondary units with conversions;
  - serial/IMEI tracking;
  - manufacturing attributes;
  - stock transfers between stores;
  - BOM/manufacturing.
- **Parties:**
  - party groups;
  - contact import;
  - self-registration link;
  - CRM (leads, tasks, field sales).
- **Accounting and reports:**
  - cash ledger and cash flow;
  - bank accounts and transfers;
  - cheques;
  - loans/EMI;
  - fixed assets;
  - balance sheet, chart of accounts, journals;
  - financial year closing and period locks;
  - GSTR-2/3B/4/9, TCS/TDS reports;
  - item and document discount reports;
  - scheduled email reports.
- **Compliance:** e-invoice and e-way bill generation (needs a GSP provider).
- **Integrations:**
  - Tally/Vyapar/myBillBook import and export;
  - automatic SMS/WhatsApp messages and service reminders;
  - online storefront and orders;
  - payment links and gateway;
  - marketing tools.
- **Staff:** configurable permissions per staff member (beyond owner/admin/staff).
- **Languages:** more app languages after Hindi (Marathi, Tamil, Telugu,
  Bengali, Odia).

## 9. Storely AI

Chat, voice billing and the admin page are built. The agent redesign, stored chat
data, model choice, unused model routes and shop questions on the web are in the
[AI upgrade plan](docs/upgrade_ai.md). Not built, and not covered there:

- **Bill photos to purchases, and any Excel or CSV file** (Android, then web): the design is in
  the [AI upgrade plan](docs/upgrade_ai.md#storely-stocker-photo-and-file-import), built on Android and waiting for the test with real bills and files.
- **Money budget for AI.** Questions and spoken turns are limited; spend is not.
- **Admin panel:** app crash reports, alerts by email, and a support login that can look but
  not change. No business content in the panel, only counts.
- **Admin page:** one-step policy rollback, a provider test call, and a second
  provider (OpenRouter was planned).
- **Shared test scenarios.** Only F01 (a mixed-language bill) has a shared fixture.
  Check coverage and fill gaps for: lost replies and retries, phone-only records,
  the last free trial raced by two devices and at midnight, role changes mid-session,
  report figures, provider failure and stop, and microphone refusal.
