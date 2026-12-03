# Plan: faster "Create Bill / Invoice" (Android, web, API)

**Completed 3 Dec 2026.** Android and web now have the Create Bill / Invoice flow, party balances, quick item creation, amount-only billing, and Save & New. Staff use the catalog on both clients. Owners and admins can add one-off lines, bill an amount, or save a new catalog item. Local-only Android counts as owner.

Android's walk-in cash flow passed in four taps plus typing, without scrolling, in English and Hindi. Emulator verification covered normal catalog sync and exactly-once recovery after process death. Flutter analysis and 905 tests passed, with 34 opt-in skips. Web lint, build, 793 tests, and six Chromium regressions passed. The API passed 549 unit tests, 495 integration tests, and four SQL suites.

**Android Home follow-up.** The bottom-center shortcut is the sole billing entry on Home. Scan and Search are both available inside billing. The setup card offers the first-item action only when needed.

[English and Hindi screenshots](../screenshots/create-bill/) are included. The staff authorization gap on phone sync remains separately tracked, as described below.

---

Written 3 Dec 2026, after walking through My BillBook's create-bill flow (with
REA and adb on the owner's phone, nothing saved) and Storely's own flow on the
same phone.

Goal: a cash bill in **3–4 taps**, a compact screen, party and item search, and
quick item creation, without losing anything Storely already does.

---

## 1. What we saw

### My BillBook (reference only; do not copy its look)

| Step | What it does |
|---|---|
| Home | Big "+ Bill / Invoice" button at the bottom right, beside "Received Payment". |
| Create Bill / Invoice | Top card "Sales Invoice #2 · 03 Dec 2026 · 7 day(s) to due" with EDIT (date + number in one small sheet). |
| Party | One field "Search/Create Party". It opens a full sheet: search by name or mobile, All Parties / Contacts tabs, each party's balance, and a Create Party button. |
| Items | An "Add Items" button opens an item list: search (name, code, HSN, batch), barcode scan, voice, "+ Create New Item". Each row has ADD, which turns into a − 1 + stepper you can type into. The footer shows "1 item · ₹400" and **Generate Bill**, so you can finish from the item list. |
| Line edit | EDIT on a line opens a sheet: price, quantity, unit, discount (% or ₹), tax rate, and a live breakdown. |
| Bill form | Compact: the item list folds away, then subtotal, then extras only as links: "+ Additional Charges", "+ Discount", "+ Round Off", "+ Apply TCS", "+ Notes". Then the total, and two buttons: **Save & New** / **Generate Bill**. With no items you can type the total yourself. |
| Weak spot | "Create New Item" is the full item form (HSN, type, pricing/stock tabs). It is not quick. |

### Storely Android today

| Step | What it does |
|---|---|
| Home | "Scan & Bill" is one small quick-action tile; the centre button in the bottom bar also opens billing. |
| Header | Says **"Manual Bill"**. "Manual" only means "search instead of scan", which users won't understand. |
| Customer | A "Walk-in / Cash · Add" card. Its sheet already has name/phone search and "Add new customer". Party prices already apply (`_partyPrices` in `scan_screen.dart`). |
| Items | Search box, "Use exact code", and a **"Frequently sold first"** list shown before you type. The cart is below with a stepper and a line-settings icon. |
| No match | "No matching items", with **no way to add the item**. There is also a **layout bug**: "BOTTOM OVERFLOWED BY 14 PIXELS" under the empty search result. |
| Checkout sheet ("Create Bill") | Shows everything, every time: customer name and phone **again**, B2C/B2B, bill date, notes, subtotal, discount %/₹, tax inclusive/exclusive, round-off (4 modes + 4 steps = 8 chips), Paid full / Partial / Unpaid, grand total, Invoice options, Generate Bill. You must scroll to reach Generate. |
| Taps today (walk-in, paid) | Centre button → + item → Bill → scroll → Generate Bill = **4 taps + a scroll**. |

### Website today (`storelyweb/src/billing/NewBill.tsx`)

- The title is "New bill".
- "+ Item not in the list" opens `CustomItem.tsx`. It adds a **one-off line**
  (name, price, quantity, GST, plus optional unit, cost and HSN), which is
  **not saved** to Items.
- "Create item with this barcode" opens the full product form, and only for an
  unknown barcode.
- The customer panel has name-or-phone search.

### What the data already supports (checked)

- **One-off lines:** a bill line can have no product. `bill_items.product_uuid`
  can be empty in SQLite (`lib/db/database_schema.dart`) and in sync
  (`docs/sync_data_contract.json`). The API accepts a line with name, price and
  GST rate and no `product_uuid`.
- **Minimal new item:** `POST /v1/shops/{id}/products` needs only `name`, so
  Android or the web can create a minimal item and then bill it.
- **Not in Storely yet:** a **due date** on sales bills (only purchases have
  `due_date`; parties have `credit_period_days`), **additional charges**
  (delivery, packing) and **TCS**.

---

## 2. Proposed changes

### A. Android: the create-bill screen (main work)

1. **Rename** "Manual Bill" to **"Create Bill / Invoice"** (Hindi: "बिल / इनवॉइस बनाएं").
   - Scan and Search stay as a toggle inside the screen.
   - Drop the word "Manual" from the UI, help text and settings search.
2. **Top summary row:** "INV/2627/0005 · Today", with a small Edit for the bill
   date. The number is read-only: numbering is forward-only, so it is not
   editable per bill.
3. **One customer field**, "Search or add party". It keeps Walk-in / Cash as
   the default and uses the existing sheet, but:
   - show each party's **balance** next to its name (data from
     `getPartySummaries`, limited and searched in SQL);
   - **no phone Contacts tab** (owner decision; no READ_CONTACTS permission).

   **Remove** the second customer name and phone fields from the checkout sheet;
   they are already picked at the top. B2B details (GSTIN, legal name, address)
   come from the party, with an "Edit for this bill" link.
4. **Item search:**
   - **remove "Frequently sold first"**;
   - **before typing, show no item list** (owner decision): only the search box,
     the Scan toggle and a short hint ("Search items by name, code or barcode");
   - results come from SQL (limited, e.g. 30), searched by name, code, barcode,
     HSN and category;
   - each row has **ADD**, which turns into a − qty + stepper you can type into.
5. **Quick-create item from search:**
   - **"+ Add '‹typed text›' as new item"**, shown at the top of the results
     when there is a query, and always shown when nothing matches.
   - It opens a **small sheet**:
     - name (pre-filled);
     - price;
     - unit (default pcs);
     - GST rate (default from Tax & pricing);
     - a "More" link for HSN, cost and opening stock;
     - a **"Save to my items"** switch, **on by default** (owner can change
       this default later).
   - With the switch on, it creates the product (synced as usual), so next time
     the item shows in search; then it adds it to the bill.
   - With it off, the item goes **only on this bill** (a one-off line, no
     product), like the web's "Item not in the list". Good for things sold once.
   - **Owners and admins only.** Staff see neither "+ Add as new item" nor the
     one-off option, which matches the API rule "Only the owner or an admin can
     bill items not in the product list" (`_custom_lines_allowed`,
     `storelyapi/app/routers/bills.py`). Use the same admin check as today
     (`isAdminMutationAllowed` / `CloudState.isAdmin`). In local-only mode with
     no account, the single user is the owner.
   - Barcode flow: "Use exact code" with no match offers the same sheet, with
     the code filled in.
6. **Item list footer:** "N items · ₹total" with a **Bill** button. It stays as
   today, but tidier.
7. **Checkout becomes one compact screen.** Visible without scrolling:
   - party, items (folded to "Items (2) ▸" when more than 3), subtotal;
   - one **payment row**: Paid in full (Cash / UPI / Card) · Partial · Unpaid;
   - total;
   - **Save & New** and **Generate Bill**.

   Everything else becomes **"+ links"** that expand in place:
   - + Discount;
   - + Round off: shows the current rule ("Round off: nearest ₹1") and opens
     the chips only when tapped;
   - + Notes;
   - + Bill date;
   - Tax inclusive/exclusive: move to Tax & pricing as a default, with a
     per-bill override under "+ More";
   - Invoice options (paper, design, copies).
8. **Save & New:** saves the bill and starts a fresh one in one tap, for a queue
   of customers.
9. **Line edit sheet:** the existing line-settings icon opens one sheet with
   price, quantity, unit, discount (% or ₹), GST rate and a live breakdown.
   Reuse today's per-line code; only the layout changes.
10. **Fix the overflow:** fix the "BOTTOM OVERFLOWED BY 14 PIXELS" empty search
    state in `scan_screen.dart` (around the `_ManualEmptyState` / "No matching
    items" area).
11. **Items are optional (owner decision: build it).** A bill can be made with
    items, or with just a typed amount, either way:
    - On the create-bill screen, when the cart is empty, show an **"Enter amount
      instead"** link. It opens one field: amount (₹), plus an optional
      description (default "Sale") and GST rate (default from Tax & pricing;
      0% for shops without GST).
    - It is stored as a single **one-off line** (no product, quantity 1, price =
      amount; treated as tax-inclusive when a GST rate is set). That way totals,
      GST reports, the PDF/invoice view, sync, returns and credit notes all keep
      working with no schema change.
    - Adding real items later replaces nothing: the amount line is just another
      line the user can edit or delete.
    - No stock change for an amount line.
    - **Owners and admins only**, like any other one-off line; staff don't see
      "Enter amount instead".

**Target tap count (walk-in, paid in cash):**
1. Home bottom-center billing shortcut with Search selected as the preferred mode;
2. search and ADD an item (or "Enter amount instead");
3. Bill;
4. Generate Bill.

That is **4 taps, no scrolling** (plus typing the search or amount). A repeat
customer costs 1 more tap.

### B. Android: Home

- Use the existing bottom-center shortcut as the only way to start billing on Home.
- Keep Scan and Search together inside billing. Preserve the user's last mode.
- Show the first-item setup action only when the shop has neither an item nor a saved invoice. In that state the setup card supplies the only Add Item action.

### Permissions (decided 3 Dec 2026)

One-off lines, amount-only bills and quick item creation are for **owners and
admins only**, on Android and the web. Staff bill only from the item list.

Known gap, not part of this work: the API checks this rule on every web billing
endpoint, but **not on the phone sync path**. A staff phone could still sync a
bill with a one-off line. Closing it is a separate decision, because rejecting
an offline bill at sync time needs its own design.

### C. New fields: none (owner decision)

No sales due date, no additional charges, no TCS. Nothing in this plan changes
the SQLite schema, the API schema, the sync contract or the invoice view
contract.

### D. Website

- Rename the "New bill" page title and sidebar button to **"Create bill /
  invoice"**.
- **"+ Item not in the list"** (`CustomItem.tsx`): add **[x] Save to my items**,
  on by default for admins.
  - When on, call `POST /products` first, then add the new product as a normal
    product line.
  - When off, keep today's one-off line.
- Show the same "+ Add '‹text›' as new item" at the top of search results.
- Checkout: the same compact layout as Android, with extras behind "+" links
  and a **Save & New** button.
- Customer search: show each party's balance in the results.
- Items are optional here too: when the cart is empty, an **"Enter amount
  instead"** link adds one one-off line (description "Sale", amount, GST rate),
  the same as Android A11. Owners and admins only; the API already rejects
  one-off lines from staff with 403, so hide these options for staff.
- Item search shows nothing before typing, the same as Android.
- Dashboard: a big **"Create bill / invoice"** button as the first action.

### E. API (`storelyapi`)

- **No schema or endpoint change.** One-off lines (including the
  "amount only" line) and minimal product creation already work.
- Small checks:
  - `POST /products` with only name, price, GST rate and unit gives a valid,
    billable item (unit and tax defaults filled);
  - role rules: staff without item rights get 403;
  - a test for "create product, then bill it" with idempotency keys;
  - a test for an amount-only bill: one line with no product, quantity 1, a
    tax-inclusive price and a GST rate, so totals and GST split match Android.

---

## 3. Owner decisions (answered 3 Dec 2026)

1. Item search before typing: **show nothing**, just the search box.
2. Quick item "Save to my items": **on by default** (it saves the item to the
   catalog; switch off for a one-time item on this bill only).
3. Phone Contacts tab in the party picker: **no**.
4. Bill with only a typed amount: **yes**. Items are optional; either way works.
5. Sales due date, additional charges, TCS: **not needed**.

## 4. How to split the work across subagents

Rules for every agent:
- Read `CLAUDE.md` first. Verify before building, then report and wait. Use the
  `lib/theme` tokens, check `mounted` after awaits, keep `flutter analyze`
  clean, and localise every string in en + hi.
- Don't change the bottom navigation, and don't commit.
- Test on the **emulator** only.

| Agent | Repo / files | Items | Notes |
|---|---|---|---|
| 1. Android create-bill | `lib/screens/scan_screen.dart`, `lib/screens/scan/*`, item/party DB queries, **owns `lib/l10n/*.arb`** | A1–A11 | Biggest piece. Do the A10 overflow fix and the A1 rename first, as a quick win. |
| 2. Android Home | `lib/screens/home_screen.dart`, `lib/screens/home/*` | B | Starts after agent 1 has added its strings, **or** hands its new strings to agent 1, so two agents never edit the `.arb` files at once. |
| 3. Web | `storelyweb/src/billing/*`, dashboard | D (without the C fields) | Independent of the Android agents. |
| 4. API checks | `storelyapi/tests` | E checks | Small; can run alongside the others. |

**Done when:**
- a walk-in cash bill takes 4 taps on Android with no scrolling;
- an unknown item can be added from search in one small sheet, and syncs when
  saved to items;
- a bill can be made with just an amount and no items, on Android and the web;
- "Manual" is gone;
- the existing bottom-center shortcut is the only billing entry on Android Home;
- analyze and lint are clean, and all tests pass in every touched repo;
- emulator and browser screenshots are attached for English and Hindi.
