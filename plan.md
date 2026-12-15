# Storely: what is left to build

Updated 15 Dec 2026. This file lists only work that is **not built yet**, across
the three projects:

- Mobile app: `Storely` (Flutter)
- API: `storelyapi` (FastAPI, PostgreSQL)
- Web app: `storelyweb` (React)

Finished plans were deleted; git history keeps them. When something here is
built, delete its line.

Decisions already made, still in force:

- Everyone signs in. Android uses Google only; the web uses Google or an
  emailed code.
- Sync is free for everyone. The free plan keeps 100 items, 500 bills and one
  phone, and the web is read-only.
- Premium is on the owner's account. It allows up to 5 businesses, staff, more
  phones and web editing. When it ends, every business follows the free rules.
- Two-factor is only for developer accounts, to open the developer console.
  Shop owners and staff never see it (decided 15 Dec 2026).
- No schema migrations until the first public test release. Until then, edit
  the `0001_initial` SQL files and `CREATE TABLE`.

Reference docs, kept on purpose:

| Doc | What it is |
|---|---|
| `docs/ui-redesign-plan.md` | Design rules the app follows |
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

## 1. Loose ends from recent work

- **Production update for signed-in Premium requests (16 Dec 2026).** Run this right
  after merging storelyapi `dev` → `main`, not before (the old API needs the old
  table). Production has no requests, so nothing is lost. In one transaction:
  drop `app.submit_premium_request(uuid,bytea,bytea,jsonb)`,
  `app.premium_request_status(uuid,bytea)`,
  `app.submit_web_premium_request(uuid,bytea,bytea,text,text,text,text,text)`,
  `app.review_premium_request(uuid,uuid,text,text,timestamptz,timestamptz,bigint,text)`,
  `app.claim_premium_request(uuid,bytea)`, `app.claim_web_premium_request(uuid,text,text)`,
  `app.activate_request_premium(app.premium_requests,text)`,
  `app.premium_receipt(app.premium_requests)` and the table `app.premium_requests`; then
  re-run `migrations/sql/07_platform.sql` (safe to re-run).
- **Merge and deploy:** storelyapi and storelyweb `dev` → `main` (Premium
  benefits card, developer-only two-factor). The phone branch
  `package-com-storely` needs a PR into `main`.
- **e2e `web-requests.cjs`** approves two requests for the same owner. That now
  returns 409 `already_premium`, so fix the script. The e2e scripts were not
  run after the multi-business change.
- **Invites are accepted without asking.** `GET /v1/me` and sign-in join
  pending invites silently. Let the person accept or decline, and fix this
  together with security finding F9.
- **Phone check of multi-business:**
  1. The My business row.
  2. Add a business while free (shows the upgrade sheet).
  3. Premium approval.
  4. Adding a second business and switching between them.

## 2. Accounts and sign-in

- **Phone-number sign-in (OTP)** as another identity. The table
  `app.user_identities` already allows it; there is no API or screen yet.

## 3. Security (deferred by the owner, 12 Dec 2026)

All findings are open. Full detail, attacks and fixes are in
`docs/security-hardening-plan.md` (F1–F26, Phases 0–4, decisions D1–D5).

- **Phase 0, most urgent:**
  - F1: the production owner URL is in `storelyapi/.env.migration`. Delete it
    when the owner says so.
  - F2: production keys are on the laptop.
  - F3: `STORELY_TRUSTED_PROXIES="*"` lets anyone fake their IP.
  - F4: argon2 login memory DoS on the free Render instance.
  - F7: two-factor guessing across challenges. This now matters for developer
    accounts only.
- **Auth:**
  - F8: reset and verify codes can be brute-forced; also add a daily cap.
  - F9: Google auto-links non-Gmail emails. Trust the email only for
    `@gmail.com` or tokens with `hd`.
  - F12: junk Google tokens force a key fetch.
  - F14: email flows can be abused.
- **Server:**
  - F5: no edge layer, and the rate limiter lives in the DB.
  - F6: production runs on free tiers.
  - F10: large request bodies are accepted.
  - F11: the public readiness check runs DB queries.
  - F13: no DB timeouts.
- **Android:**
  - F15: restore trusts the backup file.
  - F16: backups are unencrypted zips.
- **CI:** F17, supply chain. F18–F26 are in the doc.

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

- **Duplicate imports across devices.** The web and Android don't share import
  fingerprints. An unsynced second device can import the same supplier file
  twice. This needs shared parsing and a server-side check before posting.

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
  - free quantity;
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

## 9. Housekeeping

- Move `lib/db/inject_hook.dart` (a dev script) out of `lib/`.
