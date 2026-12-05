# Plan: compact billing screen redesign (Android)

Written 4 Dec 2026. Based on:

- walking through myBillBook (`com.valorem.flobooks`) and Storely on the
  owner's phone (SM-S928B) with REA + adb (nothing saved in either app;
  the Storely test cart was cleared), and
- decompiling myBillBook's create-bill code (`vouchers.ui.BaseVoucherFragment`,
  `AddEditVoucherFragment`, `VoucherSharedViewModel`, `InvoiceSettings`) and
  its resource table, to see *why* it behaves the way it does.

It follows [the 3 Dec create-bill plan](archive/create-bill-plan.md), which is
done (rename, quick item create, amount-only bills, Save & New, 4 taps). That
fixed the **tap count**. This plan fixes the **layout**, which is still
crowded, and makes the screen noticeably more compact.

myBillBook is a reference for structure and behaviour only. Do not copy its
look, colours, icons, wording or code. Storely keeps its own theme
(`lib/theme/`, light + amber).

**No schema change. No API change.** Android only; web parity optional (§7).

---

## 1. What we saw

### myBillBook on screen

| Screen | What it does |
|---|---|
| **Bill page** (main screen) | Light app bar. Card "Sales Invoice #2 · 04 Dec 2026" + EDIT. Party field. **ITEMS (1)**, collapsible, "+ Item"; each line: name, `1 PCS x 400.00`, total, EDIT. Item Subtotal. Right-aligned links: + Additional Charges, + Discount, + Round Off, + Apply TCS. **Total Amount**. + Amount Received, + Notes. Fixed split bar **Save & New / Generate Bill**. Reads like the printed bill. |
| **Add Items** (full screen) | Search bar with scan + voice icons inside it. "+ Create New Item". **Opens with all items listed.** Rows: avatar, name, `₹400/PCS`, `Stock: -1.0PCS` inline; ADD → typeable − 1 + stepper. Sticky footer `1 item · ₹400`, "Add more details", **Generate Bill**. |
| **Line edit sheet** | Tabs Price & Discount / Other Details: price, qty, unit, discount % or ₹, **tax rate**, live breakdown, Done. |
| **Amount received** | One row: `₹ [400]  Cash ▾`, prefilled with the total, plus a "fully received" tick. |

### myBillBook in code: how it handles the open questions

| Question | What myBillBook does (evidence) |
|---|---|
| Empty item search | Shows **all items** straight away (seen on screen). |
| Where billing opens | Always on the **bill page**; items are a separate screen behind "Add Items" (seen). |
| Payment default | Depends on the party. A special **"Cash Sale" party** (`Party.isPartyCashSale()`): on save it forces `receivedAmount = total`, `paymentType = "cash"`, `remainingAmount = 0`, no due date (`BaseVoucherFragment.D0` / `z0`). Cash Sale also hides due date, TDS/TCS and price history. For a **named party** "+ Amount Received" stays collapsed, so the bill is **credit / unpaid unless you add a received amount**; when opened it's prefilled with the total, with a **mark-fully-paid tick** (`cb_mark_fully_paid`) and a payment-mode dropdown. Received > total is blocked ("cash received should be less than total amount"). |
| GST per line | Line-edit sheet has a **Tax Rate** dropdown per line (seen). |
| Why its form stays short | Optional fields are **switched on in invoice settings**, not shown every time: `InvoiceSettings` holds flags such as `poNumber`, `vehicleNumber`, `ewayBillNumber`, `showItemDescription`, `showFreeQuantity`, `invoiceColumns`, `additionalSettings`. Fields that are off never appear on the form. |
| Weak spots | Party is required. "Create New Item" is the full item form. Upsell screens. |

### Storely today (`lib/screens/scan_screen.dart`, 2,858 lines)

| Area | Problem |
|---|---|
| Header | Charcoal band (`AppColors.navy` = `#1F1F1F`, `scan_screen.dart:1973`); with items in the cart, Help + Hold + Clear push the title onto **two lines**. |
| Stacked top | Invoice row, party card, **Scan / Search toggle** (~150 px), search card: **~800 px** before any item shows. |
| Search + cart split | Search card is up to 320 px fixed (`scan_screen.dart:2096`); the cart gets the rest. With the keyboard open the cart shrank to **~80 px** and its first line was cut off. "Search items" label is clipped. |
| Two lists | A cart item shows twice: stepper in results *and* a card in the cart. |
| Stock warning | "Sugar shows no stock. Added anyway." snackbar covers the cart. |
| Checkout sheet | Repeats the page title and party; items only as "Sugar × 1"; links "+ More", "+ Invoice options" don't say what they hold; Paid in full / Partial / Unpaid **and** Cash / UPI / Card **and** + Payment details; big empty gap. |
| Cards everywhere | Every block (party, search, each cart line, footer) is its own rounded card with margins: lots of padding, little content. |

### What Storely already does better (keep)

Walk-in / Cash by default (no party needed), `+ Add "<text>" as new item`,
Enter amount instead, Hold bill, party prices, exact-code entry, cloud handoff.

---

## 2. Decisions

| # | Decision | Source |
|---|---|---|
| 1 | Light app bar (theme surface, dark text), one-line title. | Owner, 4 Dec |
| 2 | Bigger, more compact redesign, not a polish. | Owner, 4 Dec |
| 3 | Item picker shows all items when the search is empty (lazy list, recent/frequent first is fine). Replaces the 3 Dec "empty search shows nothing". | Owner, 4 Dec (follows myBillBook) |
| 4 | Billing opens on the bill page; with an empty cart the big "Add items" button is the first thing you see. | Owner, 4 Dec (follows myBillBook) |
| 5 | Payment default by party: **Walk-in / Cash → received in full, Cash**, no payment UI needed. **Named party → unpaid (credit)** until you tap "+ Received", which prefills the total with a "Fully received" tick and a mode dropdown (Cash/UPI/Card). | Owner, 4 Dec (follows myBillBook) |
| 6 | Line edit gets a GST rate picker (defaults to the item's rate). | Owner, 4 Dec (follows myBillBook) |
| 7 | Optional bill fields (B2B / GSTIN, invoice template, PO number etc.) appear on the bill only when switched on in **Store → Bill settings**. | Owner, 4 Dec (follows myBillBook) |

---

## 3. The redesign

Two screens, each with one job. Dense rows with dividers instead of a card per
block.

```
 Bill page                                  Add Items
 ┌──────────────────────────────────┐       ┌──────────────────────────────────┐
 │ ←  Create Bill / Invoice       ⋮ │ 56dp  │ ← [ Search items…      ▣ ]       │ 56dp
 ├──────────────────────────────────┤       │ + Add "sug" as new item          │ 48dp
 │ INV/2627/C0004 · Today      Edit │ 40dp  ├──────────────────────────────────┤
 │ 👤 Walk-in / Cash      ₹0 due  › │ 56dp  │ S  Sugar            [ − 2 + ]    │ 64dp
 ├──────────────────────────────────┤       │    ₹200 / pcs · Stock −1         │
 │ ITEMS (2)               + Add    │ 40dp  │ R  Rice 1 kg             ADD     │
 │ Sugar                       ₹400 │ 56dp  │    ₹60 / kg · Stock 12           │
 │ 2 pcs × ₹200                     │       │ …                                │
 │ Rice                         ₹60 │       │                                  │
 │ 1 kg × ₹60 · 5% GST              │       ├──────────────────────────────────┤
 ├──────────────────────────────────┤       │ 2 items · ₹460   Done  [Bill ▸]  │ 64dp
 │ Subtotal                    460  │       └──────────────────────────────────┘
 │ + Discount  + Round off  + Notes │ 40dp
 │ Total                  ₹460.00   │
 │ Received ₹460 · Cash          ✎  │  (walk-in: shown, prefilled)
 ├──────────────────────────────────┤
 │ [ Save & New ][  Generate Bill  ]│ 56dp
 └──────────────────────────────────┘
```

A two-item walk-in bill fits on one screen without scrolling. Walk-in cash
bill: **centre button → Add items → ADD → Bill ▸ (Generate) = 4 taps**.

### A. Add Items picker (new full-screen route)

New `lib/screens/billing/item_picker_screen.dart`.

- Search bar in the app bar, autofocus, **scan icon inside the bar** (opens
  the existing scanner; scans add to the same cart). The Scan / Search
  toggle is removed.
- `+ Add "<text>" as new item` row (existing quick-create logic); exact
  code on submit as today.
- `ListView.builder` of all items when the query is empty; filtered as you
  type. Rows ~64 dp: initial avatar, name, `₹price / unit`, inline stock
  (amber when low, red at ≤ 0). **ADD → typeable stepper**. Tap the row body
  → line-edit sheet. Party prices apply as today.
- The steppers **are** the cart: no second list.
- Sticky footer: `n items · ₹total`, **Done** (back to bill page),
  **Bill ▸** (generate now, walk-in fast path).
- Remove the "no stock, added anyway" snackbar; inline stock replaces it.

### B. Bill page (replaces the split layout + checkout sheet)

- **Light app bar**, one-line title, `⋮` overflow: Hold bill, Held bills,
  Clear, Help.
- One compact block: invoice line (`number · date · Edit`, date picker
  moves here) and party row (existing picker; shows balance for a party).
- **ITEMS (n)** header with `+ Add`. Lines are dense two-line rows with
  dividers (name / qty × rate / GST hint, total right). Tap → line edit;
  swipe → remove with Undo. Collapses after ~5 lines with "Show all".
- Empty cart: large **Add items** button, Scan, "Enter amount instead".
- Summary: Subtotal, then **one wrap row of `+` links** (Discount, Round
  off, Notes, plus enabled optional fields). A set value replaces its link
  with a line, e.g. `Discount 10% −46.00 ✕`, `Round off −0.40 ✕`.
  Tax line only when GST applies. **Total** large.
- Payment per decision 5: Walk-in shows `Received ₹460 · Cash ✎` (edit to
  change mode or make it partial). Named party shows `+ Received`; opening
  it prefills the total, with a "Fully received" tick and mode dropdown.
  Status is derived via the existing `_balanceDue` / `_paymentStatus`
  epsilon logic; received > total is blocked.
- Fixed split bar **Save & New | Generate Bill** (amber primary).
- Keep keep/discard on exit (`PopScope`), held bills, draft recovery
  (`_checkoutState['pending']`), duplicate-bill mode, amount-only bills.

### C. Line-edit sheet

Keep `_LineControlsSheet`; restyle with tokens; add GST rate picker
(decision 6) and a live breakdown (price × qty, discount, tax, total).

### D. Bill settings (decision 7)

In `lib/screens/store/bill_settings/`, add toggles for which optional fields
show on the bill page (B2B/GSTIN, invoice template, notes…). These are app
settings, not schema; store them where bill settings already live — check
during build that no column is needed.

### E. Code structure

- Split `scan_screen.dart`: bill page, item picker, existing `scan/`
  widgets. One shared `BillDraft` cart for both screens (passed in, picker
  returns on pop); no state-management package.
- Move checkout widgets out of `scan/bill_checkout_sheet.dart` into the
  bill page; save path (`database_native_billing_commands.dart`) untouched.
- Theme tokens and shared widgets only; `const`; dispose controllers;
  `mounted` after every `await`. Don't touch `AppShell` / `_BottomNavBar`.

---

## 4. Phases

| # | Work | Done when |
|---|---|---|
| 1 ✅ | Item picker (A) on the existing cart (done 4 Dec: picker + compact bill rows + light app bar; 905 tests pass) | Add / remove / qty; scan icon; inline stock; footer Bill ▸ saves |
| 2 | Bill page (B): light app bar, compact header, dense items, inline summary + payment, split bar | Checkout sheet removed; held bills, duplicate, amount-only, draft recovery work |
| 3 | Line edit (C) + bill-settings toggles (D) | GST per line saves; disabled fields don't show |
| 4 | Verify | `flutter analyze` clean; widget tests updated (keep `TestKeys`); emulator: walk-in cash in 4 taps, party credit bill, partial payment, held bill, 10+ items with keyboard open, English + Hindi with no overflow |

## 5. Not doing

Due date, additional charges, TCS/TDS, voice search, party required.

## 6. Risks

- Biggest file in the app is being split: keep behaviour tests green
  before restyling (phase 1 and 2 land separately).
- Changing payment default for named parties changes what a quick tap
  records: show the status ("Unpaid") clearly on the bill page.

## 7. Optional: web parity

`storelyweb/src/billing/NewBill.tsx` could follow the same layout later.
