# Storely Product Plan (High-Level, Section-by-Section)

**Updated:** 28 November 2026
**Approach:** Build **one section at a time** — polish **Android first** until it feels great on a real phone, then sync **API**, then align **Web**. No live production data yet, so evolve schemas cleanly without legacy migration boilerplate.

---

## Already Built (Baseline)
- Offline-first SQLite + cloud sync, shop setup, auth/roles, local backup/restore
- Core sales billing (exact decimal math, line/doc discounts, inclusive/exclusive GST + Cess, round-off, backdating, series, credit notes, cancellations, held carts)
- Purchase receipts, purchase returns (debit notes), supplier payments & reversals (decoupled from Items)
- A4 / A5 / 80mm / 58mm PDF, WhatsApp/PNG share, Bluetooth thermal print

---

## Build Order — Android First → API → Web

### Stage 1: Android Redesign & Core Flows (Section by Section)

| # | Section | Goal (Essential Features Only) |
|---|---|---|
| **1** | **Items** *(Current Focus)* | Clean flat redesign (no card clutter everywhere). Items list with filter chips (`Low Stock`, `Category`, `Filter/Sort`), single primary **Add Item** CTA (no duplicate buttons), **Bulk Action** entry (placeholder screen for now). Clean tabbed full-screen **Create / Edit Item** (`Pricing`, `Stock`, `Other`) with `Product / Service`, Category default GST + per-item `None / Exempt / 0–28% + Cess`, `Generate` + `Scan` barcode, and `Save & New` + `Save` footer. |
| **2** | **Bulk Actions (Items)** | Dedicated clean Bulk Actions screen: Bulk Edit GST/Cess, Bulk Category, Excel/CSV Import, Export, Barcode Labels. |
| **3** | **Create Bill & Bills List** | Clean flat billing flow: optional Customer/Party bar at top (Walk-in default) + fast item scan/search, clean review & settlement, crisp Bills list & bill detail view. |
| **4** | **Parties (Customers & Suppliers)** | Unified **Parties** section (tabs/filters for Customers & Suppliers), balances (To Receive / To Pay), payment-in / payment-out, credit limit, due dates, clean statement & aging. |
| **5** | **Purchases & Expenses** | Clean flat **Purchases** flow (typed line GST/HSN, additional charges, returns/debit notes) + simple **Expenses** tracking. |
| **6** | **Quotations, Orders & Delivery Challans** | Quotes/Estimates, Sales & Purchase Orders, Delivery Challans with 1-click convert to invoice. |
| **7** | **Home, Cash/Bank & Essential Reports** | Clean Home dashboard, Cash & Bank ledger, Day Book, Profit & Loss, Stock Summary, and core GST/HSN reports (GSTR-1/3B summary). |
| **8** | **Settings & Store** | Clean flat Settings (Shop profile, Invoice & Print settings, Categories & default GST, Backup/Restore, Staff/Roles). |

### Stage 2: API Parity
- Align FastAPI endpoints, Postgres schema, and sync contract with every finalized Android section.

### Stage 3: Web Parity
- Bring the same clean UI structure and workflows to `storelyweb` against the finalized API.

---

## Design Rules (Apply to Every Section)
- **Clean, flat, airy layout** — crisp hairline dividers and generous whitespace instead of wrapping every row/section in heavy boxed cards.
- **Keep Storely's own color theme** (navy / amber / clean light & dark surfaces) — do not copy competitor colors.
- **One primary CTA per screen** — never duplicate buttons between empty state and FAB.
- **Always install debug APK** (`flutter build apk --debug`) when testing on the connected phone.

---

## Current Prompt
Use **[docs/refactor/next-phase-prompt.md](docs/refactor/next-phase-prompt.md)** to implement **Section 1: Android Items Page Redesign**.
