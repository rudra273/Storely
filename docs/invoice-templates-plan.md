# Invoice templates and printing — plan

Goal: give shops a choice of professional invoice designs (like myBillBook, but
cleaner and easier), with a real preview, theme colours, thermal styles, copies
(Original / Duplicate / Triplicate) and USB thermal printing — first on Android,
then the same on the web, so a bill looks the same everywhere.

Status: plan only. Nothing built yet. Each phase needs a go-ahead.

## What we are building

**Page templates (A4, each also in an A5 version) — 6**

| # | Template | Look | For |
|---|---|---|---|
| 1 | **Advanced GST** | Full GST tax invoice: boxed header, buyer/consignee blocks, HSN, CGST/SGST/IGST columns, HSN summary, amount in words, bank + UPI, signature | GST-registered shops (default for them) |
| 2 | **Tally style** | Ruled grid like a Tally invoice: everything in bordered cells, compact rows, "E. & O.E.", declaration, "for SHOP NAME / Authorised Signatory" | Wholesalers, CA-friendly shops |
| 3 | **Classic** | Today's Storely invoice, kept as it is | Existing users (nothing changes for them) |
| 4 | **Modern** | Theme-colour header band, logo left, large total card, light table | Retail, services |
| 5 | **Simple** | Minimal: no boxes, thin rules, lots of white space | Small shops, non-GST |
| 6 | **Compact** | Dense one-page layout for long item lists | Grocery, hardware |

**Thermal receipts (58 mm and 80 mm) — 4 styles**

| Style | What it shows |
|---|---|
| **Compact** | Short bill: item, qty, amount; fewest lines |
| **Advanced** | Multi-column (item, qty, rate, disc, GST, amount), long names wrap, tax summary |
| **Simple** | Balanced: item + qty × rate, amount; totals |
| **Classic** | Like a shop receipt, no tax breakdown |

All four show subtotal and total discount, follow the show/hide settings, and can
print the logo.

**Theme colour:** 8 preset colours (Storely amber, navy, green, teal, maroon,
purple, grey, black) plus a custom hex. Used for header band, table header and
accents only. Text stays dark, so print and photocopies stay readable.

**Copies:** Original for Recipient / Duplicate for Transporter / Triplicate for
Supplier (GST invoice rule). Choose how many copies to print, or a default in
settings. Each copy is a page with its label at the top.

**USB thermal:** print to a USB (OTG) ESC/POS printer on Android, alongside
Bluetooth. One printer setup for both.

## What stays the same

- Billing maths, totals, rounding, tax and numbering logic don't change. Only how
  the invoice is drawn changes.
- Current users keep **Classic** and their current settings until they choose a
  new template.
- Local-only mode keeps working with no account and no server.

---

## Phase 1 — Foundation (Android)

The invoice code today is one ~990-line file (`lib/utils/bill_pdf_generator.dart`)
that mixes bill data with layout, and the same rules are copied in the thermal
receipt and in a hand-drawn settings preview. Split it so templates only draw.

1. **`InvoiceView` model** (`lib/invoice/invoice_view.dart`): built once from bill +
   shop + settings. Holds every resolved string, row, column, total, tax line,
   HSN summary, payment block and flag. All GST/B2B/place-of-supply/HSN logic moves
   here from the generator. Pure Dart, unit-tested.
2. **`DocumentSpec`**: document type (invoice, bill of supply, credit note; later
   estimate, challan...), title, number label, which blocks show. Credit note stops
   being a special case inside the layout.
3. **Template interface + registry** (`lib/invoice/templates/`):
   `PageTemplate.build(InvoiceView, PageSpec, Theme)` and
   `ThermalTemplate.build(...)`. One file per template; a registry keyed by id.
   `Classic` = today's design moved over unchanged.
4. **Settings fields** (straight into `CREATE TABLE bill_settings`, no migration
   before the first release): `invoice_template` (default `classic`),
   `thermal_template` (default `simple`), `theme_color`, `print_copies`
   (1–3), `copy_labels` (on/off). Synced like the other bill_settings columns;
   regenerate the sync contract.
5. **Real preview**: one `InvoicePreview` widget that renders the actual PDF
   bytes (via `printing` raster) for a sample or real bill. The old hand-drawn
   `_BillPreviewPanel` is deleted.
6. **Tests**: `InvoiceView` unit tests (GST, IGST, non-GST, credit note, discounts,
   round-off); a test per template that the PDF builds and contains the key text;
   Classic output text unchanged from today.

Done when: `flutter analyze` clean, tests pass, Classic prints exactly as before,
and the preview is the real PDF.

## Phase 2 — Templates and colours (Android)

1. Build the 5 new page templates (Advanced GST, Tally style, Modern, Simple,
   Compact), each with its A5 version (same template, A5 page spec: smaller
   type and margins, columns that drop out by priority).
2. Theme colour applied by every template that uses colour (Advanced GST, Modern,
   Simple, Compact; Tally and Classic stay black/grey by design but use the colour
   for the title).
3. The 4 thermal styles, used by both the receipt PDF and the ESC/POS text mode so
   the printed slip and the shared receipt match. Thermal starts following the
   show/hide settings and prints the logo.
4. Hindi checked on every template (Noto Sans + Devanagari already in place).
5. Visual check on the phone: every template × A4/A5 and every thermal style ×
   58/80 mm, light and long bills (1 item, 40 items, long names), GST and non-GST.

## Phase 3 — Invoice settings UX (Android)

Rebuild Store → Bill Settings into one clear screen, better than myBillBook's:

- **Top: template gallery.** Thumbnails rendered from the real templates; tap to
  select. Paper toggle (A4 / A5 / Thermal) above it. Theme colour chips below.
- **Live real preview** that updates as settings change (phone: preview on top,
  scroll for settings; a "Full screen preview" button).
- **Settings in short, plain sections**, each a list of switches:
  Business details · Party details · Item columns · Totals & tax · Payment
  (bank, UPI QR) · Footer (terms, notes, signature) · Print (copies, labels).
- **Invoice number made simple:** one line "Next invoice: INV/25-26/0042" with
  Prefix and Next number fields; financial year added automatically. Reset each
  year: on/off. The token pattern editor moves under "Advanced".
- Search inside settings keeps working (`settings_search`).
- Show/hide while making a bill: a small "Invoice options" button on the checkout
  sheet for one-off changes (e.g. hide prices for a delivery copy).

## Phase 4 — Printing (Android)

1. **Copies:** print/share N copies with Original / Duplicate / Triplicate labels.
2. **System print dialog** (`Printing.layoutPdf`) for normal printers and
   "Save as PDF".
3. **USB thermal (OTG):** pick a USB ESC/POS printer; same receipt pipeline as
   Bluetooth. Package to be chosen in a short spike first (candidates:
   `flutter_pos_printer_platform` for USB+BT+network, or `usb_serial` + our
   ESC/POS bytes). Test on the user's phone with a real USB printer.
4. **One printer setup screen:** connection (Bluetooth / USB), paper (58/80),
   thermal style, test print. Today the printer's paper size lives apart from the
   bill settings; merge them.

## Phase 5 — Server and web

Same templates, same names, same settings — the bill looks the same on the
phone, on the web and in the server PDF.

1. **Shared invoice view contract:** document the `InvoiceView` fields in
   `docs/` and add test vectors (bill → view) that Android and the API both
   check, like the billing vectors we already share.
2. **API:** `invoice-settings` gains `invoice_template`, `thermal_template`,
   `theme_color`, `print_copies`, `copy_labels` (baseline SQL, sync allow-list).
   `GET /bills/{id}/pdf?template=&copies=` renders the 6 page templates and 4
   thermal styles as Jinja/WeasyPrint templates sharing one CSS base.
3. **Web:** `src/billing/invoice/` gets one React component per template on the
   same view model; the settings page gets the same gallery, colours, sections
   and simple numbering as Android; preview is the real document.
4. **Web printing:** browser print with copies; thermal via 58/80 mm print CSS
   (works with installed USB thermal printers). Direct WebUSB printing is optional
   and Chrome-only, so it is left for later.
5. Visual comparison: the same bill on Android PDF, server PDF and web print.

## Later (not in these phases)

- More document types on the same templates: estimate/quotation (convert to
  bill), delivery challan, proforma, payment receipt, purchase and debit note
  PDFs; a numbering series per document type.
- E-invoice / e-way bill, festive templates, custom template editor.

## Order and size

| Phase | Where | Size |
|---|---|---|
| 1 Foundation | Android | Medium (refactor, no visible change except real preview) |
| 2 Templates + colours | Android | Large |
| 3 Settings UX | Android | Medium |
| 4 Printing (copies, print dialog, USB) | Android | Medium (USB needs a real printer) |
| 5 Server + web | API + web | Large |

Phases 2 and 3 can run in parallel after Phase 1. Phase 5 can start once the
`InvoiceView` contract from Phase 1 is fixed.

## Open questions

1. "Bill edits easy": do you mean editing the invoice settings (Phase 3), or
   editing a saved bill's items after it is made (a separate, bigger feature:
   stock and payments have to be adjusted)?
2. Default template for GST-registered shops: Advanced GST or keep Classic?
3. Do you have a USB thermal printer to test with? (Phase 4.)
