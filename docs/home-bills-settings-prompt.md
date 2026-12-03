# Prompt: Android Home, Bills and Store settings improvements

Copy everything below the line into a new agent session started in
`/Users/rudra/projects/Storely`.

---

You are improving three screens of the Storely Android app (Flutter):
**Home**, **Bills** and **Store (settings)**. This is Android-only work.

## Read first

1. `CLAUDE.md` (project rules). Follow it exactly, especially:
   - **verify before you build**: for each item below, read the code, confirm
     the problem is real and not already handled, report, then wait for my OK
     before coding;
   - use `lib/theme/` tokens and shared widgets (`lib/theme/widgets/`:
     `app_card`, `app_state_views`, `compact_list_row`, `section_header`,
     `status_pill`, `app_screen_header`); no hand-rolled decorations or magic
     numbers;
   - check `mounted` after every `await`;
   - keep `flutter analyze` clean;
   - plain `StatefulWidget` + `setState`; no new state-management package;
   - do not change the bottom navigation (`AppShell` / `_BottomNavBar` in
     `lib/main.dart`) or app flows unless the item says so;
   - money: round at display and compare with an epsilon, as the bill model does.
2. `docs/ANALYSIS_2026-10.md` §4.3 (Home dashboard ideas) and §4.4 (UI upgrade).

## Ground rules for this task

- The working tree already has **uncommitted invoice work** (Phases 1–5:
  `lib/invoice/`, bill settings, printer setup, thermal printing and more).
  Build on top of it. Do not revert, reformat or rewrite those files beyond
  what an item needs.
- **Do not commit.** I commit myself.
- **No API or web changes are needed.** Everything here is local to the phone:
  Home section choices are saved in `SharedPreferences`
  (`lib/services/home_section_prefs.dart`), and the numbers come from local
  SQLite. If you find an item that does need the server or website, stop and
  tell me first.
- **No new SQLite columns are expected.** If one is needed, add it straight
  into `CREATE TABLE` in `lib/db/database_schema.dart`, with no migration (we
  are before the first public release). Add indexes the same way if a new
  query needs one.
- **All new or touched text must be localised.** Add the strings to
  `lib/l10n/app_en.arb` and `lib/l10n/app_hi.arb` (real Hindi, not English
  copies), then run `flutter gen-l10n`.
- **Test on the Android emulator only.** Do not use my physical phone, and do
  not wipe app data without asking.
- **Work in the phases below, in order.** After each phase:
  1. run `flutter analyze` (it must be clean) and `flutter test` (it must be
     green);
  2. check the change on the emulator with screenshots;
  3. report what changed, then wait for my OK before the next phase.

## Phase 1: speed and safety (do first)

**H1. Home reads everything.**
- *Today:* `_loadData` in `lib/screens/home_screen.dart` (around line 154)
  calls `getAllProducts()`, `getAllBills()` and `getPartySummaries()` on every
  open and refresh. It only needs:
  - the product count;
  - the low-stock list (first N);
  - the unpaid bills (first N);
  - the search data.
- *Change:*
  - Replace the full reads with SQL count and limited queries. Reuse
    `getUnpaidBills({limit})` in `lib/db/database_bills.dart`, and add
    `getProductCount()` and a limited low-stock query.
  - Keep home search working: it uses `getProductsForHomeSearch`, and `_bills`
    and `_parties` feed the search results. Load those lazily, only when search
    opens, instead of on every refresh.
  - Keep the unpaid sort options in `HomeSectionPrefs`.
- *Done when:*
  - Home shows the same numbers as before;
  - opening Home no longer runs a full bills or products read;
  - there is a test with a few thousand seeded bills.

**H2. Home has no error state.**
- *Today:* `_loadData` has no try/catch, so a failing read leaves Home loading
  forever.
- *Change:* catch the error and show the shared error view from
  `app_state_views.dart`, with Retry.

**B1. Bills page builds every card.**
- *Today:* `_loadBills` in `lib/screens/bills_screen.dart` reads every bill
  and cancelled bill. `SliverChildListDelegate` then gets a fully built list,
  despite the comment calling it lazy. Search filters in Dart.
- *Change:*
  - Load pages from SQL, for example 50 at a time with load-more on scroll,
    newest first.
  - Search in SQL by bill number and customer name, plus a date match if cheap.
  - Use `SliverList.builder` or `SliverChildBuilderDelegate`.
  - Keep date grouping, the unpaid summary, the Cancelled tab counts (use
    `COUNT`) and the unsynced markers.
- *Done when:*
  - a test with about 5,000 bills shows the first page quickly and scrolls;
  - search still finds old bills.

**B3. Cancel is the first button on a bill.**
- *Today:* the expanded bill card (`lib/screens/billing/bill_card.dart`,
  around lines 390–465) shows up to 10 actions in a grid, with **Cancel first,
  top-left**.
- *Ask me before building*, offering these two options:
  - **(a) A proper bill detail page**, pushed from the card. It shows:
    - the header (number, date, customer, status);
    - items;
    - totals, payments and balance;
    - main actions: Share, Print, Record payment / Mark paid;
    - a "More" menu: Edit, Return, WhatsApp, View profit, History, Cancel
      (last, in red, with the existing reason dialog).

    Reuse the existing sheets and dialogs. The card then becomes a compact row
    that opens this page.
  - **(b) Keep the expanding card** and reorder it the same way: three main
    actions, the rest under "More", Cancel last and red.

  I lean towards (a). Either way, every existing action must keep working,
  including staff/admin limits, credit notes, the unsynced badge and Print's
  Retry.

## Phase 2: Hindi and missing settings

**S1. Store page is English-only.**
- *Today:* `lib/screens/store_screen.dart` has about 30 fixed English strings
  (section labels, row titles and subtitles, help sheet, dialogs in
  `store_dialogs.dart` and `store_panels.dart`); only 1 is localised.
- *Change:* localise all of them, and keep settings search working in both
  languages (`lib/models/settings_search.dart`, `test/settings_search_test.dart`).

**B5. Bills English leftovers.**
- *Today:* the Bills screen and bill card have fixed English strings:
  - "Mark Unpaid" / "Mark Paid", "Txn ID", "Retry", "Bill settings";
  - the whole "Bills Help" sheet;
  - "Something went wrong…".
- *Change:* localise them.

**S2. Receipt printer is hidden.**
- *Today:* the only way in is the Receipt printer row inside the App Settings
  popup (`lib/screens/store/app_settings_sheet.dart`).
- *Change:* add a "Receipt printer" row under **Billing**, below Bill
  Settings. It opens `PrinterSetupScreen`, and its subtitle is
  `printerLabel(...)` from `thermal_printer_service.dart`. Remove the row from
  the App Settings popup, and update settings search.

**S3. Tax & pricing can't be found from Store.**
- *Today:* default GST, tax mode and pricing live only under Items → Item
  settings (`lib/screens/products/item_settings_screen.dart`).
- *Change:* add a "Tax & pricing" row under Billing that opens the same
  screen. Do not duplicate the screen.

**S6. Bill Settings subtitle shows a code.**
- *Today:* the subtitle shows the raw pattern `INV/{FY}/{SEQ}`.
- *Change:* show the next bill number and design instead, for example
  "INV/2627/0004 · Classic". The number preview already exists in
  `lib/screens/store/bill_settings/simple_numbering.dart`.

## Phase 3: Home layout

**H4. Low-value tiles.**
- *Today:* the "Bills Today" tile repeats the hero's bill count, and "Items N"
  says little.
- *Change:* replace them with:
  - **Customers owe you ₹X**: the total unpaid balance; it opens the unpaid
    bills filter;
  - **Running low: N**: it opens the needs-attention list.

**H3 + H6. A richer hero card with a period choice.**
- Show sales for the chosen period, with the change against the previous
  period: today against yesterday, 7 days against the 7 days before, and so on.
- Show collected money split into cash / UPI / card.
- Show profit for the period. Reuse the profit queries in
  `lib/db/database_kpi.dart`, and hide profit when cost prices are missing
  rather than showing a wrong number.
- Add a small period row above it: **Today** / 7 days / Month. It changes the
  hero and the tiles, is saved in `HomeSectionPrefs` and defaults to Today.
- Use one wording everywhere: "Booked" for invoiced, "Collected" for payments.

**H5. Too many shortcuts.**
- *Today:* Quick Actions has 4 tiles and Workspace has 3. Bills and Items are
  already in the bottom bar, and the "Items · Settings" label is unclear.
- *Change:* merge them into one row of at most 4–5 actions: Scan & Bill, Add
  item, Expenses, Reports, Labels. Drop the Bills and Items tiles, since they
  are in the bottom bar. Send me a screenshot before finalising.

**H7. Share on Home skips the Print row.**
- *Today:* "Share bill" on Home's unpaid bill sheet goes straight to Android
  sharing.
- *Change:* use the same share sheet as the bill card (`showShareSheet` in
  `lib/services/bill_share.dart`), so Print and the paper choice are there.

## Phase 4: Bills polish

**B2. Filters.**
- Add a filter button that opens a sheet with:
  - date range: Today / Yesterday / 7 days / This month / Custom;
  - status: All / Paid / Unpaid / Partial;
  - payment method: Cash / UPI / Card / Credit.
- Show active filters as removable chips above the list. Filters run in SQL
  and combine with the B1 paging.
- The tune icon currently opens Bill Settings. Make the bar's icons: search,
  filter, and an overflow menu that holds "Bill settings".

**B4. Cramped rows.**
- *Today:* rows cut off the time ("03:…") and repeat "Walk-in Customer".
- *Change:* use a tighter row:
  - bill number and time on one line;
  - the customer only when it isn't the walk-in default;
  - amount and status pill on the right.

**B6. Day totals.**
- Date headings show the count and total, for example
  "Yesterday · 3 bills · ₹315.00", excluding cancelled bills.

## Phase 5: Store layout

**S4. Account at the bottom.**
- *Today:* sign-in and sync are at the bottom of the page.
- *Change:* move the Account section to just under the shop card, with the
  sync status visible.

**S5. App Settings mixes things.**
- *Today:* the popup holds theme, language and app lock (and the printer,
  until S2 moves it).
- *Change:* give it two clear groups, Appearance & language and Security.
  Keep it a single sheet.

## Finish

At the end, report:
- each item: done / changed from plan / skipped, and why;
- test counts and analyze result;
- emulator screenshots of Home, Bills (with filters), the bill page or
  reordered card, and Store, in English and Hindi;
- anything that turned out to need the API or website.
