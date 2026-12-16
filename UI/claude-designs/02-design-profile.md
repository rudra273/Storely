# 02 · Design profile — "Counter"

Storely's design language for Android, light mode. Named after the shop
counter: the place where the phone lives, where bills are made and money
changes hands. Everything in this profile serves that moment.

Status: proposal for review. Nothing is final.

---

## 1. Principles

1. **Counter first.** The fastest path in the app is *customer at the counter →
   bill saved → sent on WhatsApp*. Any design choice that slows it is wrong.
2. **Money has a direction.** Every amount says which way it flows, with
   colour, an arrow and a word. Never colour alone.
3. **Yellow means "this is Storely, and this matters".** Yellow is a surface,
   not a text colour. One yellow hero per screen at most.
4. **Shop words, not ledger words.** "Sales", "Money in", "To collect",
   "Running low". Accounting terms stay in Reports.
5. **Calm by default.** No ads, carousels or interstitials in working screens.
   One dismissible contextual banner at a time, only when it is useful.
6. **Thumb zone.** Primary actions live in the bottom 40% of the screen.
7. **Offline is normal.** Sync state is quiet and explicit, never alarming.

## 2. Identity

### 2.1 Signature motifs
- **The yellow summary card.** Home's hero is a solid Storely-yellow card
  with a white panel set inside its lower half. Yellow carries the headline
  number; the white panel holds the detail. The same "yellow frame, white
  inset" shape is used only for the single most important summary on a screen.
- **The Assist spark.** A four-point spark used *only* for AI features, always
  in ink on a yellow-50 chip. If you see the spark, a machine is helping.

### 2.2 Logo usage
The app keeps its existing logo. In-app, the shop's own initial or photo is
used in the header; the Storely mark appears in onboarding, the More footer and
the bill footer ("Made with Storely", removable on Premium).

## 3. Colour

All pairs below meet WCAG AA (4.5:1) for text unless marked "graphic".

### 3.1 Brand
| Token | Hex | Use |
|---|---|---|
| `yellow-500` Storely Yellow | `#FFC21A` | Hero surfaces, primary buttons, active nav pill, New Bill button. Always with ink text. |
| `yellow-600` | `#F0AE00` | Pressed state of yellow buttons. |
| `yellow-300` | `#FFD966` | Charts on yellow, progress fills. |
| `yellow-100` | `#FFF1C2` | Active nav indicator, selected chips, highlight rows. |
| `yellow-50` | `#FFF9E8` | Assist chips, gentle tints. |
| `yellow-800` | `#6B4E00` | The only "yellow" allowed as text (on white/yellow-50), e.g. "Preview" tags. |

### 3.2 Ink and paper (neutrals, cool grey)
| Token | Hex | Use |
|---|---|---|
| `ink-900` | `#16171B` | Primary text, icons, dark buttons. |
| `ink-700` | `#3E4149` | Secondary text. |
| `ink-500` | `#6C707A` | Tertiary text, placeholders (4.8:1 on white). |
| `ink-300` | `#B9BBC1` | Disabled icons, dividers on yellow. |
| `line` | `#E8EAED` | Hairlines and card borders. |
| `paper` | `#F8F9FA` | App canvas: Google's light grey (Grey 50). Cool and close to white, so screens feel airy; cards are separated mainly by their `line` border. Apple alternative: `#F2F2F7` (stronger card separation). |
| `surface` | `#FFFFFF` | Cards, sheets, app bars. |

### 3.3 Money and status (semantic)
| Meaning | Text / icon | Tint | Example |
|---|---|---|---|
| Money in, paid, in stock | `green-700 #11784A` | `green-50 #E5F4EC` | "Paid", "+₹2,145", "Received" |
| They owe you, overdue | `coral-700 #B93A2B` | `coral-50 #FCECE8` | "To collect ₹42,300", "34 days" |
| You owe them | `blue-700 #2759B8` | `blue-50 #EAF0FB` | "To pay ₹12,800" |
| Stock risk, partly paid | `orange-700 #A8500A` | `orange-50 #FFF1E3` | "Low · 3 left", "Part paid" |
| Neutral info | `ink-700` | `#F1F3F4` | "Draft", "Cancelled" |

Rules: status always pairs colour + icon/arrow + word. Red is never used for
buttons. Green is never used for brand.

## 4. Typography

- **Latin UI:** *Inter* (variable). Clear at small sizes, true tabular figures
  (`font-feature-settings: "tnum"`) so columns of rupees align.
- **Indian scripts:** *Noto Sans* family (Devanagari, Bengali, Gujarati,
  Gurmukhi, Kannada, Malayalam, Tamil, Telugu, Odia), matched to Inter's
  x-height. Line height +2 px for Indic scripts.
- **Fallback:** Roboto (system).
- **Numbers:** always tabular, Indian digit grouping (`₹1,24,500`).

| Style | Size / line | Weight | Use |
|---|---|---|---|
| Display | 34 / 40 | 700, −0.5 tracking | Hero amount only |
| Headline | 24 / 30 | 700 | Screen titles on large headers, bill total |
| Title L | 20 / 26 | 650 | App bar titles |
| Title M | 17 / 24 | 600 | Section titles, card titles |
| Body L | 16 / 24 | 450 | List primary text, inputs |
| Body M | 14 / 20 | 450 | Secondary text |
| Label | 13 / 16 | 600 | Chips, buttons (sentence case, never ALL CAPS) |
| Caption | 12 / 16 | 500 | Meta, timestamps. Minimum size in the app. |

Number formatting rules
1. Summaries (Home, lists): whole rupees, `₹18,420`.
2. Bills, payments, ledgers: paise, `₹18,420.50`.
3. Compact (`₹2.4 L`, `₹1.2 Cr`) only in charts and tight tiles, never on bills.
4. Negative balances are shown as direction words, not minus signs.

## 5. Layout, spacing, shape

- **Grid:** 4 dp base. Screen margin 16 dp. Card padding 16 dp. Gap between
  sections 24 dp; within a section 12 dp.
- **Touch targets:** ≥ 48 × 48 dp, including chip rows and steppers.
- **Radius:** 8 (chips, small tags) · 12 (inputs, list tiles) · 16 (cards) ·
  20 (hero, sheets top) · full (pills, nav indicator, primary buttons).
- **Elevation:** flat. Cards use a 1 dp `line` border on `paper`. Shadow only
  for things that float: bottom sheets, snackbars, the sticky bill footer.
- **App bars:** surface white, no bottom divider at rest; a hairline appears
  on scroll (Material "lifted" state).

## 6. Iconography and illustration

- **Icons:** 24 dp line icons, 1.75 dp stroke, round caps and joins, drawn on a
  2 dp safe area (Material Symbols Rounded, weight 400, grade 0 is the closest
  stock match). Active nav icons switch to the filled variant.
- **Meaningful icons only.** The New Bill icon is a receipt with a plus, never a
  QR code. QR is reserved for UPI.
- **Illustrations:** flat, two-tone (ink outline + yellow fill + one tint),
  built from simple geometry: counter, shelf, receipt, bag. No 3D
  stock art, no people photos. Used for empty states and onboarding only.

## 7. Components

### 7.1 Bottom navigation
`Home · Items · New Bill · Parties · More` (fixed order).
- Height 80 dp, white, hairline top border.
- Inactive: outline icon, `ink-500` label.
- Active: filled icon in `ink-900` on a `yellow-100` pill (64 × 32 dp) that
  grows in from the centre (Material 3 active indicator), label `ink-900` 600.
- **New Bill** is a 56 dp tall yellow pill button inside the bar (not floating),
  receipt-plus icon + "New Bill" label below. Long-press opens a mini sheet:
  *Scan barcode · Speak a bill (Assist) · Quick amount*.
- A small ink dot on New Bill means a **draft bill** is waiting.
- New Bill opens a full-screen billing mode (bottom nav hidden). Back or close
  keeps the draft.

### 7.2 Hero card (yellow summary card)
Yellow-500 surface, ink text, 24 dp radius. The lower part is a white inset
panel (18 dp radius) holding "Money received", the payment-mode bar and "Not
yet paid". No notches or perforations: it is a dashboard card, not a ticket. Contains a range switch
(Today / Week / Month) as an ink-on-yellow segmented control *inside* the card.

### 7.3 Money summary (Parties)
A tinted summary card at the top of Parties: *You will collect* (coral) on the
Customers tab, *You will pay* (blue) on Suppliers, with an arrow badge, big
number and one-line context. Not repeated on Home.

### 7.4 Lists
- **Items:** each row is its own white card (16 dp radius, 8 dp gap), so
  every product reads as a separate thing you can pick up.
- **Parties:** no cards. Plain rows on the canvas with a hairline between
  them, like a contacts list. The amount owed is the only colour.
- **Settings (More):** grouped rows inside one card (unchanged).
- **Search bar (Items, Parties):** white field with a 1 dp `line` border,
  16 dp radius, 52 dp tall, grey search icon and placeholder; the border turns
  ink when focused. (Changed 17 Dec 2026: the earlier `tonal` grey fill sat
  grey-on-grey on the `paper` canvas and read as disabled. Rule: anything
  sitting on the grey canvas is white; `tonal` is only for things on white.)
- Row height ≥ 64 dp. Leading: 40 dp avatar/tile. Trailing: amount + status.
- Party avatars use initials on one of six warm tints derived from the name.
- Item tiles show a photo if present, else a tinted initial with category
  colour.
- Dates group long lists ("Today · 23 bills · ₹18,420").

### 7.5 Chips
Filter chips 36 dp visual / 48 dp hit area. Selected = `ink-900` fill + white
text + check. Count badges inside chips ("Low stock 6").

### 7.6 Buttons
| Kind | Look | Use |
|---|---|---|
| Primary | Yellow-500 fill, ink label, pill, 52 dp | One per screen: Collect, Save bill. |
| Secondary | Ink-900 fill, white label | Strong alternative (e.g. "Record payment"). |
| Tonal | `#F1F3F4` fill, ink label | Tertiary actions in cards. |
| Text | Ink label, underline on focus | Inline links: "View all". |
| WhatsApp | White fill, green-700 icon + label | Share/remind; never full WhatsApp green. |

### 7.7 Bottom sheets
24 dp top radius, drag handle, scrim `ink-900 @ 40%`. Used for pickers,
payment, add-item choice, filters. Respect keyboard insets.

### 7.8 Snackbars
Ink-900, white text, yellow action label, above the nav, 4 s. Undo for any
destructive action instead of a confirm dialog where possible.

### 7.9 Banners (contextual)
Max one on Home at a time, dismissible, white card with a yellow-50 left band,
icon + one sentence + one action. Examples: "Add GSTIN to print tax invoices",
"86 of 100 free items backed up", "Your printer is disconnected".

### 7.10 Assist (AI) components
- **AI feature banner** on Home (between Quick actions and Latest bills):
  lavender gradient (`#F3F0FF` to `#E9E6FF`), violet label `#5B3FD0` with a
  spark ("Storely AI"), ink title ("Bill by voice"), "Preview →" link, a flat
  receipt-and-sparkles illustration on the right, and a dismiss ×. Violet is
  used only on this AI promo surface; one AI banner at a time, and dismissing
  it keeps the feature available in More.
- **Assist bar** on Home: ink-900 pill, spark icon, hint text that rotates
  between examples ("2 kg sugar and 1 Amul butter for Ramesh"), yellow mic
  button. Tagged "Preview" until launch.
- **Mic in bill search**, **"Add by photo"** in Add item sheet, **"Explain my
  week"** in Reports.
- Every AI result is a *draft* the owner confirms. AI never saves a bill or
  changes stock on its own.
- Spark icon + "Assist" label is the only AI branding. No robot faces.

## 8. Screen blueprints

### Home
1. App bar: shop switcher (avatar + name + ▾), bell, and a ⋮ menu (Backup &
   sync status, Customise Home, Display & accessibility, Language, Shop
   settings). No search or greeting line on Home.
2. Hero summary card: Sales (big), bill count, change vs previous period
   (arrow + %), hourly bar sparkline; white inset panel with Received,
   Cash/UPI/Card stacked bar and the unpaid portion.
3. Assist bar.
4. Quick actions row (scrollable, 6): Record payment, Add item, Expense,
   Day book, Reports, Barcode labels.
5. Storely AI feature banner ("Bill by voice"), dismissible.
6. Latest bills (5) + View all → Bills history.

To collect / To pay are not on Home (removed after review); they live in the
Parties summary card.
The backup/plan banner was removed from Home too: plan usage lives in More,
sync status in the Home ⋮ menu. Needs attention was also removed from Home after review: stock alerts live in
Items (Low stock / Out of stock chips) and the bell; overdue customers in
Parties (Overdue 30+ chip, Remind).

### Items
Search, filter chips (All, Low stock, Out of stock; the chips carry the
counts, so there is no summary strip), one card per item with a stock
pill. Tap an item for a quick stock ± and price sheet.

- **Category and Filter / Sort (decided 17 Dec 2026):** these are not one chip
  per category, because too many chips would crowd one row. The chips row
  scrolls sideways: `All · Low stock · Out of stock | Category ▾ | Filter`.
  - The divider is 1×20 dp in the `line` colour.
  - Active Category: ink chip reading "Dairy" or "3 categories", with an ×
    that clears it.
  - Active Filter: ink chip with a yellow count badge. Reset is in the sheet.
  - Both open Home-style sheets: handle, 24 dp radius, a Reset text button,
    and a sticky yellow "Show N items" button.
  - Category sheet: multi-select check rows with item counts. It adds a search
    field when there are more than 8 categories.
  - Filter sheet: sections for Type, Supplier, Purchase date and Sort by. Type
    and Sort by use radio rows.

- **Add item:** one extended yellow button (shrinks on scroll) that opens the
  form **directly**. No choice sheet first.
- **Form shortcuts:** two optional chips above the name field: *Scan barcode*
  (looks the product up in a catalogue) and *✦ From photo* (Storely AI reads
  the pack). Both only **fill** the form; the owner checks and saves.
  Fields: name, sale price, stock above the keyboard; "More details" expands
  GST, HSN, purchase price, barcode, low-stock alert. *Save & new* for runs.
- **Bulk actions in ⋮** (app bar): Import from Excel/CSV, Export list, Select
  items, Print barcode labels, Item settings. No second bottom button.
- **Selection mode:** long-press an item (or ⋮ → Select items). The app bar
  turns yellow-100 and shows "N selected" with Change price, Print labels,
  Delete, and ⋮ (Select all, Change category, Change GST). Rows show a check
  circle. Every bulk change has Undo. Back or × exits.
- **Empty state (no items yet):** the only time two buttons appear: *Add your
  first item* (primary) and *Import from Excel or CSV* (tonal), because import
  matters most on day one.

### New Bill (billing mode)
Party chip (Walk-in by default), search with mic + barcode, frequent items
grid when the cart is empty or the search is idle, cart lines with steppers,
sticky footer (items · total · "Collect ₹x"). Payment sheet: Cash / UPI /
Card / Credit, cash received with note shortcuts and change due, UPI QR. Saved
screen: printed-bill card with tick, WhatsApp first, Print, New bill.

### Parties
Customers / Suppliers segmented control, summary (You'll collect / You'll
pay), filter chips (All, To collect, Overdue, Settled), list with direction
colours and age ("34 days"). Party detail: balance header, actions (Remind,
Record payment, Call, New bill), ledger timeline.

### More
Shop card with plan and free-plan usage meters, "My business" grid (Bills,
Reports, Day book, Expenses, Purchases, Labels), Assist (Preview) list,
Settings list (Bill & print, Tax & GST, Language, Staff, Backup & sync,
Display & accessibility), Help, version + Storely mark.

## 9. Motion

| Context | Pattern | Duration / easing |
|---|---|---|
| Switch tab | Fade through (out fade, in fade + 0.96→1 scale) | 90 ms out + 210 ms in, emphasized decelerate |
| Push screen | Shared axis X (30 dp slide + fade) | 300 ms, emphasized |
| Open billing mode | Container transform from the New Bill button (prototype: slide up) | 350 ms |
| Bottom sheet | Slide up + scrim fade | 250 ms in, 200 ms out |
| Nav indicator | Pill width 0→64 dp from centre, icon outline→filled | 200 ms |
| Add item to bill | Row slides in, total counts up, light haptic | 150 ms |
| Bill saved | Tick draws, bill card drops in | 400 ms, once |
| Number changes | Count-up only for hero amount | 500 ms |

**Predictive back** (Android 14+): edge-swipe scales the current screen to
0.9 and reveals the previous one; release past 35% commits. Billing mode uses
the same gesture and keeps the draft.

**Reduced motion** (system "Remove animations" or in-app toggle): all slides
and scales become 100 ms cross-fades; count-ups show the final number; the tick
appears without drawing; shimmer and pulse animations stop.

## 10. Accessibility

- Text scales to 200% without truncating amounts: amounts wrap below labels
  rather than ellipsize; hero switches to a stacked layout above 130%.
- Every icon button has a label; every status has text, not just colour.
- Contrast AA for all text; yellow is never text on white.
- Focus order follows reading order; billing footer is reachable with a
  hardware keyboard / barcode scanner (Enter adds the scanned item).
- TalkBack reads amounts as words with direction: "Ramesh Patel, owes you
  four thousand two hundred fifty rupees, 34 days".
- Minimum 48 dp targets; steppers are 48 dp wide each.
- Language list shows native script first ("हिन्दी (Hindi)").

## 11. Keyboard behaviour

- Numeric fields open the number pad with a decimal key; price fields use
  `TYPE_NUMBER_FLAG_DECIMAL`.
- The sticky bill footer and sheet buttons ride above the keyboard
  (`viewInsets`), never hidden behind it.
- "Next" moves through fields; the last field's action is "Save".
- Search fields in billing mode keep focus after adding an item, so a scanner
  or typing can continue without tapping.

## 12. Voice and tone

Short, warm, specific. Use "you" and the shop's terms.
- ✅ "Bill saved. Send it to Ramesh on WhatsApp?"
- ✅ "6 items running low"
- ❌ "Transaction completed successfully"
- ❌ "Inventory threshold breached"
