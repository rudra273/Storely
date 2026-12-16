# Visual design and accessibility

[Audit index](README.md)

## Current evidence

[Home](screens/01-home.md) uses a dark financial card and a gold center control. [Reports](screens/06-reports.md) mixes emoji and monochrome icons. [Create bill](screens/10-create-bill.md) already clips a hint at the captured size. [Create item](screens/12-create-item.md) demonstrates how little space is available with the keyboard open.

See [theme colors](../lib/theme/app_colors.dart) and the [logo asset guide](../docs/android-logo.md). Contrast, touch dimensions and screen-reader order still need measurement.

## Options to test

- **Color** — the live interface uses navy, pale gray and gold. Compare navy primary controls with gold reserved for billing against a restrained gold primary treatment. Keep text and icons alongside status colors. Check normal text at 4.5∶1 and large text at 3∶1 across both themes.
- **Type** — [AppText](../lib/theme/app_text.dart) currently uses 14 for body and 11 for small badges. Compare system type with a 16 sp reading size against the compact version. Test ₹, Indian digit grouping, Hindi, long names and 200% scale. Align amounts with tabular numerals. Standardize “Booked” versus “Sales” and “7 days” capitalization.
- **Layout** — use one spacing scale, consistent header alignment, row dividers and one primary action per step. Reserve cards for distinct groups. Test 360 dp widths, keyboard-open forms and 48 dp touch targets.
- **Artwork** — try small original SVG illustrations for empty inventory, contacts and setup. Use one vector icon family in place of mixed emoji and glyphs in Reports. Offer product thumbnails only if they help distinguish similar items. Keep amounts and receipts visually quiet.
