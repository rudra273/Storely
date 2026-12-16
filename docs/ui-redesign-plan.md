# UI redesign plan (yellow brand, Apple HIG practices)

Status: **done** (phases 0–5 shipped 8 Dec 2026). Android only; Apple's Human
Interface Guidelines (HIG) are the design reference, not a target platform.
Section 1 describes the app as it was before the redesign.

References read for this plan: HIG Typography, Dark Mode, Icons, Materials,
Motion, Right to left, Accessibility, Onboarding, plus Color and App icons.
Logo and its colours: [android-logo.md](android-logo.md).

---

## 1. Where the app is today

Measured on the current code (`lib/theme`, `lib/screens`, `lib/main.dart`) and
on the S24 Ultra (Home, Items, Parties, Store).

| Area | Today | Problem |
| --- | --- | --- |
| Accent colours | Terracotta (selected tab, chips, icons), amber `#F5A623` (Scan, Create buttons, "View All"), black (Bulk Action), red/green amounts | Three competing accents; none match the new yellow logo. |
| Contrast | White text on amber buttons is **2.0 : 1**; white on the new gold would be 1.8 : 1 | Fails WCAG AA (4.5 : 1 for text). |
| Headers | Dark charcoal bar on every tab, white text | Heavy; fights the light content; two status-bar styles. |
| Hero card | Black "Booked" card on Home | Strongest element on screen is not the brand colour. |
| Text | Body 14, many 11–13 px labels; weights up to w900 (23× w800, 6× w900) | Below HIG default 17; too many weights. |
| Hard-coded styling in screens | 680 `Colors.*`, 74 `BoxDecoration`, 67 `fontSize:` literals, 40 radius literals | Bypasses tokens (breaks the CLAUDE.md rule); dark mode drifts. |
| Rows | 69 `ListTile`, 7 `CompactListRow`, plus one-off rows | Three row styles; separators full-width. |
| Icons | 247 `_rounded`, 189 `_outlined`, 16 `_outline`, 24 plain | Mixed families and weights. |
| Touch targets | Several `IconButton`s constrained to 32 × 32 | Below 48 dp (Android) / 44 pt (HIG). |
| Accessibility | 70 tooltips, 9 `Semantics`; no text-scale or reduce-motion handling | Unknown behaviour at 200 % text; animations ignore "Remove animations". |
| Right to left | 44 left/right-specific insets/alignments vs 10 directional | Fine for en/hi today; blocks a future RTL language. |
| Dark mode | Warm charcoal neutrals; terracotta → muted gold | OK base, but tokens are hand-picked per widget. |

---

## 2. Design principles (from the HIG, applied to Storely)

1. **Content first, one accent.** Yellow is the only fill colour. It marks the
   primary action, the selected state and the hero card. Everything else is
   white or neutral. (HIG Color, Materials.)
2. **Terracotta is a line colour, never a fill.** In light mode it is used only
   for row icons, link text ("View all ›") and thin accent lines. No button,
   chip, tab, card or background is ever filled with terracotta.
3. **Dark text on yellow, never white.** Yellow fills always carry ink text or
   icons. Yellow is never used for text on a light background.
4. **Semantic tokens, not hex values.** Screens use `label`, `secondaryLabel`,
   `surface`, `separator`, `accent`, `danger`… and get light and dark for free.
   (HIG Dark Mode: "avoid hard-coded colour values".)
5. **Readable by default, scalable to 200 %.** Body text 17, minimum 11, and
   layouts that wrap rather than truncate. (HIG Typography, Accessibility.)
6. **Never colour alone.** Status always has a word or icon too (To Collect /
   To Pay, Paid / Unpaid / Low). (HIG Accessibility.)
7. **Solid surfaces, no blur.** Translucent "materials" cost too much on
   low-end Android; we keep their intent (clear layer separation) with solid
   colours and hairlines. (HIG Materials; CLAUDE.md performance rules.)
8. **Motion only with purpose, and optional.** Short, standard transitions;
   none when the system asks to remove animations. (HIG Motion.)

---

## 3. Colour

### 3.1 Brand

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `accent` | Gold `#F2B630` | Yellow `#FFD60A` | Primary buttons, Scan button, selected tab indicator fill, focus ring |
| `onAccent` | Ink `#1C1C1E` | Black `#000000` | Text and icons on `accent` |
| `accentSoft` | Cream `#FFF0B8` | `#3A3115` | Selected chips, icon tiles, highlighted rows |
| `onAccentSoft` | Ink `#1C1C1E` | `#FFE68A` | Text and icons on `accentSoft` |
| `heroStart` / `heroEnd` | `#F2B630` → `#D99A12` | `#2C2C2E` → `#1A1A1C` | Home "Booked" card, matching the app icon tiles |
| `tint` | Terracotta `#8C412B` | Yellow `#FFD60A` | **Lines and glyphs only:** row-icon glyphs, link text, thin accent lines. Never a fill. |

Gold `#F2B630`, cream `#FFF0B8` and `#D99A12` are the logo's own colours.
`#FFD60A` is Apple's dark-mode system yellow.

Terracotta is kept from the old brand only as `tint`. It reads well on white
(7.2 : 1) and on cream (6.3 : 1), but not on gold (4.0 : 1) or on dark
surfaces (2.4 : 1), so it never sits on a gold fill, and dark mode uses yellow
for `tint` instead.

### 3.2 Neutrals (white background, Apple greys)

| Token | Light | Dark | HIG equivalent |
| --- | --- | --- | --- |
| `background` | **White `#FFFFFF`** | `#000000` | systemBackground |
| `surface` (cards, rows) | `#FFFFFF` | `#1C1C1E` | secondarySystemGroupedBackground |
| `cardBorder` | `#E5E5EA` | `#38383A` | hairline (1 dp) around cards on the white background |
| `surfaceElevated` (sheets, dialogs, nav bar) | `#FFFFFF` | `#2C2C2E` | elevated background |
| `fill` (inputs, segmented track) | `#E9E9EE` | `#2C2C2E` | tertiarySystemFill |
| `label` | `#1C1C1E` | `#FFFFFF` | label |
| `secondaryLabel` | `#6C6C70` | `#AEAEB2` | secondaryLabel |
| `tertiaryLabel` | `#8E8E93` | `#8E8E93` | tertiaryLabel (chevrons, placeholders only) |
| `separator` | `#C6C6C8` | `#38383A` | opaqueSeparator |

Light mode uses a **pure white background** (chosen 8 Dec 2026). Because a
white card on white has no edge (1.0 : 1), cards carry a 1 dp `cardBorder`
hairline (1.26 : 1, decorative). Simple lists can skip the card and use plain
rows with inset separators instead.

### 3.3 Status (text-safe variants)

| Token | Light text | Dark text | Meaning, always paired with a word or icon |
| --- | --- | --- | --- |
| `success` | `#1E7D34` | `#30D158` | Paid, To Collect, profit |
| `danger` | `#C4161C` | `#FF6961` | Unpaid, To Pay, Out of stock, delete |
| `warning` | `#B25000` | `#FFB340` | Low stock, Partial (orange, so it never reads as the brand yellow) |

Pills use the status colour at 12 % (light) / 20 % (dark) behind the text.

### 3.4 Contrast check (WCAG 2, computed)

| Pair | Ratio | Rule |
| --- | --- | --- |
| `label` on `surface` (light / dark) | 17.0 / 17.0 | ≥ 4.5 ✓ |
| Dark `onAccentSoft` on `accentSoft` / dark tile glyph `#FFD60A` on `#2C2C2E` | 10.4 / 9.9 | ✓ |
| `secondaryLabel` on white (`surface` and `background`) | 5.2 | ≥ 4.5 ✓ |
| Terracotta `tint` on white / on cream tile | 7.2 / 6.3 | ✓ |
| Dark `tint` `#FFD60A` on `#1C1C1E` | 12.1 | ✓ |
| Terracotta on gold / on dark | 4.0 / 2.4 | ✗, never used |
| `secondaryLabel` on `fill` (inputs) | 4.3 | Placeholders only; typed text is `label` |
| `secondaryLabel` on `surface` dark | 7.7 | ✓ |
| Ink on gold `accent` | 9.3 | ✓ |
| Black on `#FFD60A` (dark accent) | 14.9 | ✓ |
| Ink on cream `accentSoft` | 14.9 | ✓ |
| `success` / `danger` / `warning` text on white | 5.2 / 6.0 / 5.2 | ✓ |
| Dark `success` / `danger` / `warning` on `#1C1C1E` | 8.4 / 6.0 / 9.5 | ✓ |
| `tertiaryLabel` on white | 3.3 | Non-text only (chevrons, placeholders) |
| Today: white on amber buttons | **2.0** | ✗, fixed by ink-on-gold |

A unit test will compute these ratios from the tokens so a future colour change
cannot silently break them.

---

## 4. Typography

Font stays the Android system font (Roboto, with Noto Sans Devanagari for
Hindi). HIG: "minimise the number of typefaces". Sizes follow Apple's text
styles (iOS "Large" size), in logical pixels:

| Token | Size / line height | Weight | Use |
| --- | --- | --- | --- |
| `largeTitle` | 34 / 41 | Bold 700 | Tab titles (expanded header) |
| `title1` | 28 / 34 | Bold 700 | Hero amount (₹ on Home) |
| `title2` | 22 / 28 | Bold 700 | Screen titles of pushed pages, big totals |
| `title3` | 20 / 25 | Semibold 600 | Card titles, sheet titles |
| `headline` | 17 / 22 | Semibold 600 | Row titles, button labels |
| `body` | 17 / 22 | Regular 400 | Paragraphs, inputs |
| `callout` | 16 / 21 | Regular 400 | Secondary row text in dense lists |
| `subheadline` | 15 / 20 | Regular 400 | Row subtitles, chip labels |
| `footnote` | 13 / 18 | Regular 400 | Section headers (sentence case), helper text |
| `caption1` | 12 / 16 | Regular 400 | Tab-bar labels, meta |
| `caption2` | 11 / 13 | Medium 500 | Pills only; never smaller |

- Weights: only 400, 500, 600 and 700. No w800/w900.
- Money uses tabular figures (`FontFeature.tabularFigures()`) so columns of
  amounts line up.
- Section headers are sentence case at `footnote`; no letter-spaced capitals.
- **Text scaling:** honour the system font size up to 200 %. Rows switch to a
  stacked layout (amount under the title) above 130 %. No truncation in
  scrollable lists. The tab-bar label is the only text kept small (HIG:
  "prioritise important content").

---

## 5. Layout, spacing and shape

- **Grid:** 4 dp. Tokens stay `xs 4, sm 8, md 12, lg 16, xl 20, xxl 24, xxxl 32`.
- **Screen margins:** 16 dp. Section gap 24 dp. Card inner padding 16 dp.
- **Touch targets:** minimum **48 × 48 dp** (Android), which also satisfies
  HIG's 44 pt. Remove the 32 × 32 `IconButton` constraints. Spacing between
  tappable things: 8 dp minimum.
- **Radius:** `sm 8` (pills, small tiles), `md 12` (inputs, buttons), `lg 16`
  (cards, grouped lists), `xl 24` (sheets). Nothing else.
- **Elevation:** no shadows on cards or rows. Separation comes from
  the `cardBorder` hairline (light) or `background` vs `surface` (dark). One
  soft shadow is allowed on floating buttons and sheets.

---

## 6. Components

### 6.1 Screen header (replaces the dark charcoal bar)
- **Light large-title header** on the white `background`, like iOS large titles:
  `largeTitle` that collapses to an inline `headline` title on scroll, with the
  existing actions (search, settings, notifications) as 48 dp icon buttons.
- Home keeps the "Storely" wordmark and shop name.
- Status bar icons follow the theme (dark icons in light mode).
- Pushed pages use the same header, collapsed, with a back button.

### 6.2 Bottom navigation (restyle only)
Same five slots, same order, same centre Scan button and same flows; only the
look changes (CLAUDE.md: no structural change to `AppShell` / `_BottomNavBar`).
- Bar: `surfaceElevated` with a top hairline `separator`; no heavy shadow.
- Selected tab: filled icon on a cream (`accentSoft`) capsule + `label` text at
  `caption1` semibold. Unselected: outline icon + `secondaryLabel`.
- Scan: gold `accent` circle, ink icon (today white on amber, 2.0 : 1).
- Each item fills the full 48 dp tall hit area; labels never truncate.

### 6.3 Cards
- `AppCard`: `surface`, radius 16, 1 dp `cardBorder` hairline, no shadow.
  In dark mode the `#1C1C1E` surface on black gives the edge; the hairline
  stays for consistency.
- **Hero card** (Home "Booked"): logo-gold gradient, ink text in light mode;
  dark graphite gradient with white text in dark mode. It mirrors the app
  icon's Default and Dark versions.
- KPI tiles (Customers owe you, Running low): plain cards with a leading icon
  tile; value in `title2`, label in `subheadline` `secondaryLabel`.

### 6.4 Rows and grouped lists (one row style for the whole app)
- New `AppListSection` (inset grouped list: optional `footnote` header and
  footer, radius-16 card) and `AppListRow` replace `CompactListCard`,
  `CompactListRow` and most bare `ListTile`s.
- Row: min height 48 (one line) / 64 (two lines); padding 16 horizontal,
  12 vertical; title `headline` or `body`, subtitle `subheadline`
  `secondaryLabel`; trailing value `body` `secondaryLabel` + chevron
  `tertiaryLabel`.
- **Separators are inset** to start at the title (not under the icon), like
  iOS. The last row has none.
- Money rows: amount right-aligned, tabular, status colour plus its word
  ("₹595 · To collect").
- At 130 %+ text, the trailing value moves under the title.

### 6.5 Row icons
- **Icon tile:** 32 dp rounded square (radius 8), cream `accentSoft` fill with
  a terracotta `tint` glyph at 20 dp in light mode; in dark mode `#2C2C2E`
  tile with a `#FFD60A` glyph. One style everywhere, so no multi-colour tiles.
- Danger rows (Delete, Sign out) use a `danger` glyph on a 12 % danger tile.
- **One icon family:** Material Symbols **Rounded**, outline style, weight 400
  to match Regular text; filled only for the selected tab (HIG Icons: same
  size, weight and detail level everywhere). See decision D2.
- Sizes: 24 dp in app bars and the tab bar, 20 dp in rows and tiles, 16 dp
  inline with `footnote` text. Icons scale with text size.
- Every icon-only button has a tooltip / semantic label.
- Directional icons (back, chevrons, "next") mirror in RTL; logos, the QR mark,
  the ₹ sign and real-world objects never mirror (HIG Right to left).

### 6.6 Buttons and inputs
- **Primary:** gold fill, ink label, `headline`, radius 12, height 52, full
  width on forms. One primary button per screen.
- **Secondary:** `fill` background, `label` text (replaces outlined terracotta
  buttons and the black "Bulk Action" pill).
- **Tertiary / link:** terracotta `tint` text, semibold, with a chevron
  (e.g. "View all ›"); `#FFD60A` in dark mode. Yellow is never used as text
  colour in light mode.
- **Destructive:** `danger` text button; confirmation dialog for anything that
  deletes data.
- **Inputs:** `fill` background, no border at rest, 2 dp `accent` ring on focus,
  label above the field, error text in `danger` with an icon.
- **Segmented control** (Today / 7 days / Month): `fill` track, selected
  segment `surface` with a subtle shadow (iOS style), `label` text.
- **Chips / filters:** `fill` at rest, `accentSoft` + check icon when selected.

### 6.7 Status pills
`caption2` text, radius 8, status colour at 12 %/20 %, and an icon for Low /
Out / Unpaid so status never depends on colour alone.

### 6.8 Sheets, dialogs, snackbars
- Bottom sheets: `surfaceElevated`, radius 24 top corners, drag handle, respect
  keyboard insets (CLAUDE.md).
- Dialogs: same surface, `title3` title, actions right-aligned.
- Snackbars: inverse surface (dark in light mode, light in dark mode), no
  auto-dismiss for errors that need action (HIG: avoid time-boxed UI).

### 6.9 Empty, loading and error states
Keep `AppEmptyState`, `AppErrorState` and `AppSkeletonList`, restyled with the
new tokens: icon tile in `accentSoft`, `title3` title, `subheadline` message,
primary button for the next step.

---

## 7. Dark mode

- Pure black `background`, `#1C1C1E` cards, `#2C2C2E` sheets, nav bar and
  inputs: base and elevated levels as in iOS.
- Brighter accents in dark (`#FFD60A`, `#30D158`, `#FF6961`, `#FFB340`), not
  inversions of the light ones.
- In-app logo: the "Clear (dark)" variant (already done on the welcome screen).
- Images with white backgrounds (product photos, invoice previews) get a
  6 % dark overlay in dark mode so they don't glow.
- **Appearance setting:** the HIG advises against an app-only appearance
  switch. Storely has System / Light / Dark. See decision D4.

---

## 8. Motion

- Use the platform's page and sheet transitions; no custom flourishes on
  frequent actions (adding items to a bill, switching tabs).
- Durations: 150 ms for small state changes (chip select, segmented control),
  250 ms for sheets and page changes. Standard easing.
- Respect Android "Remove animations" (`MediaQuery.disableAnimations`):
  animations become instant or a fade.
- Never make people wait for an animation; motion is never the only feedback.
  Pair important results (bill saved, payment recorded) with a light haptic and
  a visible confirmation.

---

## 9. Accessibility checklist (applies to every screen)

- [ ] Text contrast ≥ 4.5 : 1; large or bold text and icons ≥ 3 : 1 (Section 3.4).
- [ ] Works at 200 % system font size: no clipped text, no overlaps, primary
      actions still visible.
- [ ] Every tappable element ≥ 48 × 48 dp with ≥ 8 dp spacing.
- [ ] Every icon-only control has a semantic label; decorative images are
      excluded from semantics.
- [ ] Status shown by colour also has a word or icon.
- [ ] Focus order and TalkBack reading order follow the visual order; money is
      read as currency ("595 rupees").
- [ ] Animations off when the system removes animations.
- [ ] No timed auto-dismiss for anything people must act on.
- [ ] Destructive actions ask for confirmation.

---

## 10. Right to left (future-proofing)

Storely ships English and Hindi (both left to right), so no RTL language now.
While touching shared widgets, switch to `EdgeInsetsDirectional`,
`AlignmentDirectional` and `TextAlign.start/end`, so a future RTL language
(for example Urdu) mostly works. Numbers keep their digit order; mirror only
directional icons; never mirror the logo.

---

## 11. Onboarding

The welcome flow already follows the HIG (short, optional cloud join). Keep it
to: language → Start fresh / Join → straight into Home.
- Postpone non-essential setup (GST, printer, bill settings) until first use.
- Ask for camera permission when someone first opens Scan, with one line on why.
- Replace any multi-step intro with small contextual tips shown once near the
  feature (first bill, first low-stock item), dismissible, and findable again
  in Store → Help.

---

## 12. Rollout (refactor phases)

Each phase ends with `flutter analyze` clean, tests green, and light/dark
screenshots on the emulator (plus 200 % text for phases 2–3).

| Phase | Scope | Notes |
| --- | --- | --- |
| **0. Tokens** ✓ | Rewrite `AppColors` (semantic tokens §3, light + dark), `AppText` (§4), radius/touch constants, `StorelyTheme` component themes. Old names (`terracotta`, `amber`, `navy`, `brandOf` …) become deprecated aliases that point at the new tokens, so nothing breaks. Contrast unit test. | Whole app turns yellow/neutral at once, before any screen work. |
| **1. Shared widgets** ✓ | Header (§6.1), bottom nav restyle (§6.2), `AppCard`, `AppListSection`/`AppListRow`, icon tile, buttons, pills, sheets, states. | Nav is restyle-only. |
| **2. Main tabs** ✓ | Home → Items → Parties → Store, then Billing (Scan, item picker, checkout, bill detail). Replace hard-coded colours, sizes and radii with tokens as each file is touched. | Largest phase; one PR per tab. |
| **3. Secondary screens and sheets** ✓ | Reports, Expenses, Purchases, Godowns, settings pages, all bottom sheets and dialogs. | |
| **4. Accessibility and motion pass** ✓ | 200 % text fixes, TalkBack labels, touch targets, reduce-motion, directional insets in shared widgets. | Checklist §9 on every screen. |
| **5. Clean-up and docs** ✓ | Remove deprecated colour aliases, update `CLAUDE.md` (drop "Terracotta"), widget/golden tests, before/after screenshots. | Aliases removed; contrast and 200 % text tests instead of golden images. |

### 12.1 What shipped, and what is left

- Every legacy colour name (`terracotta`, `amber`, `navy`, `brandOf`,
  `inkOf`, `bgOf` …) is gone; code uses the semantic tokens. `AppColors.success`
  / `error` / `warning` remain as shared constants for `const` contexts.
- Appearance now defaults to System (D4). Page transitions are skipped when
  the phone removes animations. Header and tab-bar text grow at most 20 %.
- Tests: `test/theme/color_contrast_test.dart` (every text pair ≥ 4.5 : 1) and
  `test/large_text_test.dart` (main tabs at 200 % text, light and dark).
- Left for later: about 200 left/right paddings in screens (switch to
  start/end when a screen is next edited); settings rows shorten their
  trailing value at 200 %; Reports card titles are stored in capitals; a few
  chart axis labels are 9–10 px; no TalkBack walk-through yet.

Not in scope: changing flows, navigation structure, features or the database.

---

## 13. Decisions needed before Phase 0

| # | Question | Recommendation |
| --- | --- | --- |
| D1 | Body text size: Apple's 17, or 16 for denser billing lists? | **17** for body and row titles; `callout` 16 where density matters (item picker). |
| D2 | Icon family: add `material_symbols_icons` (Rounded, weight-matched like SF Symbols), or stay with built-in `Icons.*_rounded`? | **Material Symbols Rounded**: one consistent family with outline/fill and weight. It adds one dependency (fonts only). |
| D3 | Replace the dark charcoal headers with light large-title headers? | **Yes**. Cleaner, one status-bar style, and closest to the HIG. |
| D4 | Keep the in-app System / Light / Dark setting? | **Keep it, default System** (common on Android; HIG prefers system-only). |
| D5 | Link / "View all" text colour in light mode? | **Decided 8 Dec 2026: terracotta `#8C412B`** (7.2 : 1), with row-icon glyphs in the same colour. Terracotta is never a fill. |
| D6 | Light background? | **Decided 8 Dec 2026: pure white `#FFFFFF`**, cards with a `#E5E5EA` hairline. Apple greys for text, fills and separators. |
