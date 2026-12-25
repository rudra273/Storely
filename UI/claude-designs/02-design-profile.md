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

**Compact hero (18 Dec 2026).** The hero is the same content in less height,
about 296 dp instead of about 372 dp with the Not yet paid row:
- The big amount and the bar chart share one row. The amount, bills and delta
  are on the left. The bars are on the right, 40 % wide (at most 150 dp) and
  52 dp tall, aligned to the bottom of the text. At 200 % text the bars drop
  to a full-width 36 dp row under the text.
- Card padding is 14/14/6. The white inset has 12/12/4 padding, a 12 dp gap
  above it and an 8 dp side overhang.
- Nothing is removed: range tabs, amount, bills, delta, chart, Money received
  with its stacked bar and legend, and Not yet paid all stay.

### 7.3 Money summary (Parties)
A tinted summary card at the top of Parties: *You will collect* (coral) on the
Customers tab, *You will pay* (blue) on Suppliers, with an arrow badge, big
number and one-line context. Not repeated on Home.

### 7.4 Lists
- **Items:** each row is its own white card (16 dp radius, 8 dp gap), so
  every product reads as a separate thing you can pick up.
- **Parties:** no cards. Plain rows on the canvas with a hairline between
  them, like a contacts list. Trailing: the amount in ink, and under it one
  plain word in colour: *To collect* (coral), *To pay* (blue) or *Settled*
  (green, with ₹0). No days or age in the row (decided 17 Dec 2026); the age
  of a due lives on the party's page.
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
- AI branding is the Storely AI mark and wordmark (`storely-ai-logo.svg`),
  plus the spark on the Assist bar. Storely Analyst has its own face, Star: one
  yellow spark with eyes (`lib/screens/ai/analyst_face.dart`), in the chat and on
  the Home button. Biller has its avatars. No robot faces.
- Questions and chat happen on the full-screen **Storely AI page** (see §8),
  not in bottom sheets. The Assist bar and the bill-search mic stay as they
  are: both start a voice bill inside New Bill.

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

### Item settings and Categories (added 17 Dec 2026)
Opened from the sliders icon in the Items header (and ⋮ → Item settings).
Grouped white cards on the canvas, each group with a small grey caps label:

1. **Lists:** Categories (count) →, Units →, Item labels →, Godowns →.
   These come first because they are what owners open most.
2. **Prices:** Wholesale price (switch), Party-wise price (switch).
3. **GST:**
   - "Item prices are" with a two-way segmented control: *Including GST* or
     *Plus GST*.
   - Default GST rate → opens a sheet of 0/5/12/18/28% chips.
   - GST by category (switch). Its subtitle says rates are set in Categories.
4. **Serial numbers:** Track serial numbers (switch). When on, two more rows
   appear: Name (e.g. IMEI) → opens a rename sheet, and Show on bill (switch).

Each row is a 40 dp tonal icon tile, a title, a grey subtitle and a trailing
switch, value or chevron. A whole row is the touch target.

**Categories screen** (Lists → Categories):
- App bar shows "Categories" with "N categories" under it.
- A search field appears only when there are more than 8 categories.
- One white card of rows. Each row is a tinted initial tile, the name, "N
  items" in grey, then a grey "GST 5%" pill (only when GST by category is
  on) and a chevron. Sorted A to Z.
- Items with no category show in a separate read-only card, "No category ·
  N items".
- A yellow extended FAB, *Add category*, opens a sheet with Name and the GST
  chips (when GST by category is on) and a sticky Save. Duplicate names
  (ignoring case) are refused.
- Tap a row to open the edit sheet: Name, GST chips, "N items in this
  category", a red *Delete category* text button, and Save.
  - Renaming moves the items with it.
  - Changing the GST asks "Also update existing items?" with *New items only*
    or *Update N*.
  - Delete never deletes items. An empty category goes at once, with Undo. A
    category with items first shows "The N items in it stay. They move to No
    category." with Cancel / Delete, then an Undo snackbar.
- Category GST lives only here. Item settings has just the switch.
- Units uses the same list pattern (add, rename, delete) when it is
  redesigned.

### Account: switch, sign out, remove data (added 17 Dec 2026)
Logic and copy ids (S1–S7, R1, L1, T1) come from the old account switching plan (git history)
§4–5. Prototype: More → Account; side-panel jumps "Account · …", "Shop elsewhere
(R1)" and "Login · …".

- **More → Account section** sits after Settings and before Help.
  - **Account card**, three rows:
    1. **Account row:** a 44 dp round avatar with the initial, the name, the
       email, and a status line with a dot:
       - green "Synced 2 min ago"
       - orange "12 changes waiting to sync"
       - grey "Offline · billing still works"
       - coral, with an alert icon, "Shop belongs to another account" (R1-row,
         replaces "Sync failed"). Tapping it opens R1.
    2. **Switch account:** swap icon, "Use Storely with another Google account".
    3. **Sign out:** logout icon, "Your data stays on this phone".
  - **Remove card**, separate, one danger row: a coral-tint icon tile, the
    coral title "Remove this account's data from this phone" (it wraps, never
    truncated), and the grey line "Use before giving this phone to someone else.
    Your cloud copy stays."
- **Warning sheets** share one pattern:
  - Header: a 44 dp tinted icon tile, then the title.
  - A summary box (paper fill, line border, 14 dp radius) with one line per
    fact, each with its own icon:
    - orange cloud: "{n} changes in {shop} haven't reached the cloud yet"
    - orange alert: the held-records line
    - grey cloud-off: the offline line
    - green shield: the reassurance line ("They stay safe on this phone…")
  - Buttons stacked full width in a sticky footer, so they survive 200 % text.
    Confirm first, Cancel (tonal) under it.
  - Each sheet:

    | Sheet | Confirm button |
    |---|---|
    | S1 Switch | yellow **Switch** |
    | S2 Sign out | ink **Sign out**. It is not yellow, because yellow is for going forward. |
    | S3 Sync first | yellow **Sync now**, disabled when offline, then Close |
    | S4 Held records | yellow **Back up to a file**, tonal **Get Premium**, then a text-style Cancel. After a backup, the sheet turns into "Backup saved" with a red **Remove anyway**. |
    | S5 Final remove | red-filled **Remove** with a trash icon. This is the only red-filled button in the app. |

  - Sheets appear only when needed. With nothing pending or held, Switch and
    Sign out go straight to the progress sheet.
- **App lock step:** before Switch, Sign out (only when something is pending)
  and Remove, a small sheet titled "Confirm it's you" opens the device lock.
- **Progress sheet:** "Switching account" or "Signing out", with the line "Keep
  Storely open." It cannot be dismissed. It shows three steps, each with a
  spinner, then an ink check:
  1. Syncing {shop} (· N left), or "Offline, skipping sync"
  2. Signing out of {masked email}
  3. Opening Google sign-in, or Locking this account's data
  It then lands on Login, the Google picker opens for a switch, and the T1
  snackbar reads "Signed in as {email}".
- **R1 screen** (full screen, no bottom nav, back arrow only):
  - A 64 dp coral-tint store tile, the title, and the body naming only the shop
    name stored on the phone and the signed-in email. It never names the owner.
  - A summary box with two lines: "Its data is safe on this phone. Nothing has
    been deleted." and "Sync for this shop is paused until you choose below."
  - Three stacked buttons: yellow **Start a new shop**, tonal **Sign in as the
    owner**, and outlined **Back up to a file**.
  - A grey footnote explaining that the old shop stays hidden and reopens for
    its owner.
- **Login** (no bottom nav): the logo, "Storely", "Bills, stock and dues for
  your shop", then the L1 hint (yellow-50 card with a shield icon, one per
  saved account, masked email only, never shop names or money), then a white
  56 dp pill "Continue with Google" with the G mark, then the line "After the
  first sign-in, billing works without internet."
- **S6** opens as a sheet after Google sign-in. It has a store tile, the title,
  the body, and a summary line with the shop name, item and bill counts and
  "made on this phone". Then the footnote "Start fresh keeps … hidden, so
  nothing is deleted", then **Use for my account** (yellow) and **Start
  fresh** (tonal).
- **S7** is a full screen with no nav: a cloud-off tile, "Connect to the
  internet once", one line of why, "Signed in as {email}", then **Try again**
  (yellow) and **Use another account** (tonal). It shows no shop data.

### Storely Premium pop-up (added 18 Dec 2026)
This is a promo sheet in the spirit of Indian telecom and wallet offers (see
a reference picture), in Storely's own look. It is one component for
every upgrade entry point. Prototype: side-panel jumps "Premium pop-up",
"Premium · item limit" and "Premium · staff". More → See Premium, Storely
Premium, Staff & roles, and S4 → Get Premium open it too.

- **Surface:** a bottom sheet with a 32 dp top radius, up to 92 % of the
  screen tall, sized to its content.
  - Fill is a warm radial gradient from cream (`#FFF6D6`) through `#FFE27A`
    to yellow-500 at the bottom.
  - A white 48 dp round **×** floats above the sheet's top-right corner.
    Back, the scrim and × all close it.
- **Context chip** (only when a limit or feature triggered it): a white pill
  with an alert icon, for example "100 of 100 items in the cloud" or "Staff &
  roles".
- **Headline:** two lines, 27 sp, extra bold. Line 1 is in yellow-800, line 2
  in ink. White text on yellow fails contrast, so neither line is white.
  Copy changes with the context:

  | Context | Line 1 | Line 2 |
  |---|---|---|
  | general | Grow your shop | with Storely AI + Premium |
  | Storely AI (any AI feature tapped; no chip) | Speak bills, snap items | with more Storely AI |
  | items limit | Your shop is growing! | Back up every item |
  | bills limit | 500 bills done! | Keep every bill safe |
  | staff | Let your staff | make bills too |
  | phone | One shop, | many phones |
  | held records | Don't lose a bill | Back up everything |

- **Art:** a flat illustration of a desktop monitor (on a stand) and a phone showing a bill, drawn
  with ink lines and yellow fills, plus a green tick and a crown badge. No
  photos and no people. A round ink **seal** reading "STORELY PREMIUM · NO
  LIMITS ·" around "∞ CLOUD" overlaps the art and the card corner. It is the
  stand-in for the reference's "1+1 FREE" badge, and it pops in with a small
  rotation, skipped under reduced motion.
- **Price card** (white, 22 dp radius, soft gold shadow):
  - Left: the big price, for example "₹199", with "per month" under it, and a
    yellow-300 divider.
  - Right: three benefits, each a 26 dp ink circle with a yellow icon. They are
    ordered by context, with the most relevant first. Use these standard
    words: *Unlimited cloud* (one line for items and bills together),
    *Staff logins*, *Use on more phones*, and *More AI every day*.
  - **Storely AI strip** (added 18 Dec 2026, since AI is what Premium mainly
    sells): a yellow-50 strip with a yellow-100 top border. It starts with the
    Storely AI wordmark, followed by three white pills with yellow-300 borders
    and ink icons: *Bill by voice*, *Items from photo*, *Ask your shop*. It
    has no quota line.
  - **Benefits** start with *Storely AI*, shown with the logo mark, followed
    by *Unlimited cloud*, *Staff logins* and *Use on more phones*.
  - **Storely AI logo** (`UI/claude-designs/storely-ai-logo.svg`):
    - Mark: a yellow tile (gradient `#FFD84D` to `#F0AE00`, 18/56 corner
      radius) with a large ink four-point spark and a small white spark,
      outlined in ink, at the top right.
    - Wordmark: "Storely" in ink, followed by "AI" in ink on a yellow-500 pill.
    - Yellow only, never violet. The mark replaces the ✦ icon wherever Storely
      AI is named: the Home AI banner label, the pop-up art and the pop-up
      strip.
  - Ink band at the bottom with two extras: *Web access* and *More
    businesses*, each on a yellow tile. The band wraps at 200 % text.
- **Period toggle:** a pill segmented control, *Monthly* / *Yearly* with a
  green "Save 16%" tag. It sits below the card and updates the price.
- **CTA:** an ink 58 dp pill reading **Get Premium**, with a yellow crown. Ink
  rather than yellow, because yellow on a yellow sheet would disappear. It
  opens the Premium request page for now (no Play billing yet). Every AI
  feature marked Coming soon or Preview opens this pop-up in the AI context.
- **Nothing under the CTA** (18 Dec 2026): no fine print and no Maybe later
  button. The × closes the pop-up.
- **Prices are samples.** The real ones come from Google Play's product
  details and are shown in the local format. Never hard-code them.
- **When it appears by itself** (not from a button), all of these apply:
  - At most once a week, and never on the first 3 days after sign-up.
  - Never during billing, payment or a sheet, and never on a bill or receipt.
  - Only at a meaningful moment: crossing 80 % or 100 % of the item or bill
    limit, inviting staff, or a second phone being blocked.
  - Never shown to staff, and never on Premium.
  - Dismissing it counts as seen. "Not now" on a limit trigger waits until the
    next limit step.
- **Accessibility:** focus moves to *Get Premium* when it opens, the toggle is
  a radiogroup, the illustration is hidden from screen readers, and the
  headline is the dialog label.
- **Compact, no scrolling (18 Dec 2026).** The whole pop-up fits on one
  screen at 100 % text, about 80 % of a 412 × 892 phone. At 200 % text it may
  scroll. There is no *Maybe later* or *Not now*: the × is the only way to
  dismiss it. Sizes:

  | Element | Size |
  |---|---|
  | Headline | 23 sp |
  | Art | 220 dp wide, overlapping the card by 16 dp |
  | Seal | 80 dp |
  | Price | 34 sp |
  | Benefits | 13.5 sp, 24 dp icons, 7 dp gap |
  | AI strip | wordmark and 12 sp pills share one wrapping row |
  | Ink band | 30 dp tiles |
  | Period toggle | 40 dp visual, 48 dp hit area |
  | CTA | 54 dp |

  Spacing between blocks is 12 dp.
- **Card layout, final (18 Dec 2026), replacing the strip and band above:**
  - **Benefits** (right of the price, 5 rows, 6 dp gap): Unlimited cloud,
    Staff logins, Use on more phones, Web access, More businesses. Ordered by
    context, with the most relevant first.
  - **Black row = Storely AI.** The ink band now carries only AI, centred: the
    Storely AI wordmark (white "Storely", ink "AI" on a yellow pill), then
    three chips. Each chip is a translucent white fill with a yellow-500 45 %
    border, a yellow icon and white 12 sp text: *Bill by voice*, *Items from
    photo*, *Ask your shop*.
  - The yellow-50 AI strip and the "Storely AI" benefit line are removed, so
    each thing appears once.
  - Still fits without scrolling at 100 % text (the tallest context is about
    the same height as before).
- **Black AI row, compact (18 Dec 2026):** it mirrors the price row above it.
  The Storely AI wordmark sits on the left, followed by a 2 dp yellow divider
  at 50 %. On the right, *Bill by voice*, *Items from photo* and *Ask your
  shop* are stacked as plain lines (yellow icon, white 12.5 sp, 4 dp gap),
  with no pills. Padding is 10/14. Height drops from about 124 dp to about
  80 dp. At 200 % text the wordmark wraps above the lines.

### Storely AI page (added 21 Dec 2026)

A full-screen page replaces the old AI bottom sheets ("Your week, explained"
and "Ask about your shop"). The page is for asking questions and getting
work done by chat.

**Unchanged.** The Home Assist bar and the mic in New Bill's search keep
their current behaviour: they start a voice bill inside New Bill. The
New Bill long-press "Speak a bill" option is also unchanged.

**How to open it**

| From | Opens |
|---|---|
| Home AI banner ("Bill by voice") | The AI page, already listening |
| More → Storely Assist → Ask about your shop | The AI page, empty |
| More → Bill from a paper slip | The photo sheet (take or choose a photo) |
| Reports → Explain my week | The AI page, with "Explain my week" already asked |

Until AI launches, these entry points keep opening the Premium pop-up in the
AI context, as they do now.

**Layout.** The bottom nav is hidden, as in New Bill. From top to bottom:

- **App bar** (white):
  - back;
  - the Storely AI wordmark;
  - Conversations (clock icon);
  - New chat (pencil icon);
  - ⋮ menu.
- **Chat area** on the grey canvas.
- **Composer**, docked at the bottom on white with a top hairline:
  - left: a 48 dp `+` button (tonal circle) that adds a photo;
  - middle: a tonal pill field, "Ask anything", that grows to 5 lines;
  - right: a 48 dp **yellow mic**, which turns into an **ink send button with
    a yellow arrow** as soon as there is text. Enter sends.
- **Follow-up chips** sit above the composer after each answer. There are
  2–3 of them, in the same language as the answer.

**Empty state**

- A 56 dp Storely AI mark.
- The heading "Namaste! How can I help today?".
- One line: "I know ‹shop›'s sales, stock, customers and bills."
- Three language pills: English · हिंदी · Hinglish.
- Four white suggestion cards in a 2 × 2 grid (one column at large text). Each
  has a yellow-100 icon tile, a question and a small category label:
  - Sales: "Aaj kitni sale hui?"
  - Stock: "Which items are running low?"
  - Dues: "Who owes me money?"
  - Make a bill: "Ramesh ka bill: 2 kg chini, 1 Amul butter, 3 Maggi"
- A chip row: "सबसे ज़्यादा क्या बिका?", "Explain my week", and "Read a paper
  bill" with a camera icon.
- **Recent**: the last two conversations, with "See all".

**Messages**

- **The owner's message** is right-aligned on yellow-100, with radius
  20/20/6/20.
  - A spoken message adds "🎤 Spoken · Hinglish" underneath.
  - A photo shows as a 176 dp thumbnail.
- **The answer** has no bubble. It has, in order:
  - a 24 dp mark with "Storely AI";
  - one or two plain sentences with the key numbers in bold;
  - one white **result card**;
  - up to two action buttons;
  - copy, share on WhatsApp and ⋮. ⋮ offers "This was helpful" and
    "Something is wrong".
- **Thinking** shows a small spinner and a step that names the work, for
  example "Adding up today's bills…" or "Checking stock on 18 items…". Below
  it are three yellow shimmer lines. There is no typing dots animation.
- **Language.** The answer follows the language of the question: English,
  हिंदी, or Hinglish in Latin script. The ⋮ menu can fix it to one language.

**Result cards.** Every card uses real shop numbers and the same components as
the rest of the app.

| Asked | Card | Actions |
|---|---|---|
| Sales today | The amount, ▲/▼ against yesterday, hourly bars marked with the busiest hour, a Cash/UPI/Card stack, and "Not yet paid ₹… · Bills ›" | Open Reports |
| What sold most | A top-5 list: rank, item tile, quantity and amount | none |
| Low stock | Item rows with the stock pill and a suggested order quantity | **Send order list** (pick a supplier, then WhatsApp opens) · See in Items (Low stock filter) |
| Dues | Total, then the top 5 customers: amount in ink plus "To collect" in coral; "No payment in N days" only when over 30 days | **Remind N on WhatsApp**: a sheet lists the names and the message, then WhatsApp opens for each |
| Make a bill (typed or spoken) | A draft receipt marked "Not saved": quantity, item, "heard/from ‘…’", amount and total | **Open in New Bill**: fills the draft and the party, and the owner saves it there. Note: "I never save a bill on my own." |
| Paper bill photo | The supplier and date, the lines read from the photo, and any unsure line in orange ("Is ‘Fortune tel 1L’ this item? Change item"), then the total | **Save as purchase**: a confirm sheet states the stock and the amount owed, with Undo after saving · Open supplier |
| Explain my week | Four numbered points | Open Reports |

**Rule.** Storely AI never saves, sends or changes anything by itself. Every
action that writes data or sends a message goes through a button the owner
taps, and through a confirm sheet when the action reaches outside the app
(WhatsApp) or changes stock or money.

**Voice in the composer**

- Tapping the mic swaps the composer for a listening panel:
  - a red dot with "Listening · Hindi, English or both";
  - a live waveform;
  - the live transcript in 17 sp semibold;
  - × to cancel and an ink send button to finish early;
  - the line "Stops when you stop talking".
- Listening ends by itself after a pause and sends the message.
- System Back cancels listening first.
- With reduce motion on, the waveform holds still.

**Photos.** `+` opens a sheet with "Take a photo" and "Choose from gallery",
headed "A paper bill, a supplier bill or an item pack. I'll read it and show
you before anything is saved."

**Conversations page**

- An app bar with back and "Conversations".
- A white search field.
- Day groups (Today / Yesterday / a date), each a white card of rows. A row
  has an icon tile, a title made from the first question, the question as a
  preview, the time, and ⋮ (Rename / Delete, with Undo).
- The footer reads "Conversations are saved with this shop on your account."
- Tapping a row reopens the chat.
- New chat starts empty, and the toast says the old chat is in
  Conversations.

**Plan limits** (the Premium facts are unchanged)

- Free shows a quiet line under the composer, "1 free AI task left today ·
  Premium".
- When the task is used, the answer is a yellow-50 card:
  - "Today's free AI task is used";
  - "Free includes 1 AI task a day. It resets at midnight. Billing, items and
    reports keep working as usual.";
  - **See Premium**, which opens the Premium pop-up in the AI context.
- Premium shows no counter. Never write "unlimited AI".

**Offline.** The answer is a white card: "No internet right now. Storely AI
needs internet. Bills, items and parties still work offline. [Try again]".
The question stays in the chat.

**⋮ menu**

- Reply in: Same language as my question / English / हिंदी / Hinglish.
- What Storely AI can see: only this shop's bills, items and parties.
- Free only: "Free: 1 AI task a day".

**Large text.** Suggestion cards become one column, the composer field
wraps, card rows wrap instead of truncating amounts, and follow-up chips
scroll sideways.

**Open questions**

- How long conversations are kept, and whether staff can see the owner's
  chats.
- Whether each follow-up counts as a new AI task on Free.
- Whether to add a permanent Storely AI button on Home (for example in the
  app bar) for owners who have dismissed the banner.

### New Bill (billing mode)
Party chip (Walk-in by default), search with mic + barcode, frequent items
grid when the cart is empty or the search is idle, cart lines with steppers,
sticky footer (items · total · "Collect ₹x"). Payment sheet: Cash / UPI /
Card / Credit, cash received with note shortcuts and change due, UPI QR. Saved
screen: printed-bill card with tick, WhatsApp first, Print, New bill.

### Parties
Customers / Suppliers segmented control, summary (You'll collect / You'll
pay), filter chips (All, To collect, Overdue, Settled), list with the amount in
ink and one coloured word (To collect / To pay / Settled), no age in the row. Party detail: balance header, actions (Remind,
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
