# Claude designs: Storely Android redesign, "Counter"

An independent proposal by Claude (Opus 5.5), 16 Dec 2026. Only the screenshots
in `UI/existing/` and the references in `UI/ref/` were used as inputs. No other
design documents, mockups or AI proposals were read. Nothing here is final, and
the Flutter app was not changed.

| File | What it is |
|---|---|
| [01-analysis.md](01-analysis.md) | Independent UI/UX analysis of the current app and the references |
| [02-design-profile.md](02-design-profile.md) | The design profile: principles, colour, type, spacing, components, screens, motion, accessibility |
| [03-design-decisions.md](03-design-decisions.md) | The reasoning behind the main decisions, what was left out, and open questions |
| [prototype/index.html](prototype/index.html) | Interactive high-fidelity prototype. Open it in any browser; no build step needed |

## The idea in one paragraph

Storely is used at the shop counter, so the design is called **Counter**.
Storely yellow becomes the surface of the most important number (today's
sales), shown on a solid yellow summary card with a white inset panel for money
received. Ink replaces
navy. Every amount shows which way money flows: green for money in, coral
for "they owe you", blue for "you owe them", orange for stock risk. **New Bill**
becomes a labelled yellow button in the nav. It opens a focused billing mode
with frequent items, barcode and voice, and it never loses a draft. AI
("Assist", marked by a spark) lives inside the tasks it speeds up. It does not
get its own tab, and it only ever produces drafts that the owner confirms.

## Prototype: what works

- All five destinations: **Home · Items · New Bill · Parties · More**.
- Home: Today / Week / Month switch with count-up, money tiles, Assist bar,
  quick actions, Needs attention, a dismissible plan banner, latest bills, and
  View all (bill history with filters, then bill detail).
- New Bill: frequent-item grid, search (Enter adds the top match), barcode
  scan demo, a **voice bill demo in Hinglish**, quick amount, a party picker,
  steppers with undo, and a payment sheet (cash with change due, UPI QR, card,
  pay later on the customer's account). After saving, a "Bill saved" screen
  offers WhatsApp and Print. Stock and Home figures update.
- Items: search, filters, one card per item, a quick stock and price sheet,
  and an Add item button that opens the form straight away. The form has
  Scan barcode and **From photo (Storely AI)** shortcuts. Import, export and
  labels are in the ⋮ menu, long-press selects items for bulk changes, and
  the empty state offers Add and Import.
- Parties: customers and suppliers, filters, party ledger, WhatsApp reminder
  preview, and record payment with undo.
- More: shop card with free-plan meters, My business grid, Assist previews
  ("Explain my week" demo), settings, a native-script language picker, and
  display & accessibility settings.
- Interactions: fade-through tab switches, shared-axis push and pop, sheets,
  snackbars with undo, **predictive back** (drag from the phone's left edge),
  <kbd>Esc</kbd> for back, long-press on New Bill, and **Reduce motion** and
  **Large text** switches in the side panel.

Sample data is a kirana shop in Ahmedabad: 18 items, 12 parties and 13 bills.
Money is stored in paise as integers.
