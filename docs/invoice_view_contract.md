# Invoice view contract

One bill must read the same on the phone, in the server PDF and on the web. Every
GST, B2B, place-of-supply, HSN, discount, total, payment and copy rule is resolved
once into an **invoice view**; templates only lay that view out.

| Side | Builder | Checked by |
|---|---|---|
| Android (reference) | `lib/invoice/invoice_view_builder.dart` + `lib/invoice/builders/` | `test/invoice_view_vectors_test.dart` |
| API | `storelyapi/app/domains/billing/invoice_view.py` | `storelyapi/tests/test_invoice_view_unit.py` |
| Web | the same JSON from the API, or a port checked against the vectors | (storelyweb) |

Shared test vectors: [`invoice_view_vectors.json`](invoice_view_vectors.json), copied to
`storelyapi/tests/fixtures/invoice_view_vectors.json`. Regenerate after an intended
change to the Android builders, review the diff, and copy the file:

```
STORELY_WRITE_INVOICE_VECTORS=1 flutter test test/invoice_view_vectors_test.dart
cp docs/invoice_view_vectors.json ../storelyapi/tests/fixtures/invoice_view_vectors.json
```

Without the variable the test fails when the Android view no longer matches the
committed file (same pattern as `test/sync/sync_data_contract_test.dart`).

## Input

The stored rows exactly as synced (SQLite and PostgreSQL use the same column names):

| Key | What |
|---|---|
| `bill` | one `bills` row (`bill_number`, `bill_type`, `document_type`, customer and GST snapshot columns, `subtotal_amount` ... `total_amount`, `paid_amount`, `balance_due`, `payment_method`, `lifecycle_status`, `cancel_reason`, `original_bill_number`, `notes`, `created_at` as shop-local ISO text) |
| `items` | its `bill_items` rows in print order (`product_name`, `hsn_code_snapshot`, `unit_name`, `quantity`, `selling_price_snapshot`, `taxable_value_snapshot`, `gst_snapshot`, `gst_percent_snapshot`, `cgst/sgst/igst_amount_snapshot`, `cess_percent_snapshot`, `cess_amount_snapshot`, `discount_mode/value/amount`, `tax_mode`, `mrp_snapshot`) |
| `shop` | the `shops` row (`name`, `address`, `phone`, `email`, `gstin`) or null |
| `gst_scheme` | `regular`, `composition`, `unregistered` (app setting) or null (= unregistered) |
| `settings` | the `bill_settings` row (all `show_*` flags as 0/1, titles, UPI, bank, terms, `paper_size`, `invoice_template`, `thermal_template`, `theme_color`, `print_copies`, `copy_labels`) |
| `paper` | per-print paper override (`a4`, `a5`, `80mm`, `58mm`) or null (= `settings.paper_size`) |
| `copies` | per-print copies override (clamped to 1..3) or null (= `settings.print_copies`) |

Missing settings keys take the phone's defaults: every `show_*` on except
`show_digital_signature`; title `TAX INVOICE`; footer `Thank you for your business.`;
templates `classic` / `simple`; no theme colour; 1 copy; copy labels on.

Rules applied before anything is resolved:

- A credit note stored negative (`document_type = credit_note`, `total_amount < 0`) is
  printed positive: every bill amount and every item quantity is sign-flipped.
- Line totals use the phone's `BillItem` getters, each rounded once for the whole line
  (half away from zero): `line_amount = round((taxable + gst + cess) x qty)`,
  `taxable = round(taxable x qty)`, `cess` (a cess-only line takes the remainder),
  `gst = line_amount - taxable - cess`, CGST = half of GST, SGST = GST - CGST.
- **GST is shown when the bill carries it** (any CGST/SGST/IGST/cess on the bill or any
  line GST), never from the shop's current registration, so old GST bills keep their tax.

## Output (the resolved view)

Amounts that a template may calculate with are strings with 2 decimals (`"-0.40"`);
every printed amount is also given as text in rupees with Indian grouping
(`₹1,23,456.00`, `-₹22.42`, never `-₹0.00`).

### Document and header

| Field | Meaning |
|---|---|
| `document.type` | `invoice`, `bill_of_supply` (registered shop, no GST on the bill), `credit_note` |
| `document.title` | custom title (upper case) if not `TAX INVOICE`; else `TAX INVOICE` (GST), `BILL OF SUPPLY` (registered, no GST), `BILL` (unregistered); `CREDIT NOTE` |
| `document.number_label` | `Invoice No` / `Credit Note No` |
| `document.legend` | composition shop without GST: the CGST Rule 49 legend, else null |
| `document.against_number` | the invoice a credit note reverses |
| `document.shows_balance` | true: Paid / Balance due + UPI; false: how a credit note was settled |
| `document.shows_mrp_saving` | sales only |
| `paper` | `a4`, `a5`, `80mm`, `58mm` (unknown = `a4`) |
| `style.page_template` / `style.thermal_template` | stored ids (any well-formed slug is kept; renderers draw `classic` / `simple` for an unknown id) |
| `style.theme_color` | `#RRGGBB` upper case or null |
| `number` | printed number (`Bill #id` for a device-local `SHOP-LOCAL-` number) |
| `raw_number` | number as stored (receipts) |
| `date_text` / `date_text_short` | `14 Nov 2026, 03:42 PM` / `14 Nov 26, 03:42 PM` (A5 meta uses the short one) |
| `shop_name` | shop name or `Storely` |
| `show_title`, `has_logo`, `has_signature` | header switches; pictures must be real PNG/JPEG/GIF/WebP |
| `void_label` | `VOID` or `VOID · reason` for a cancelled bill, else null |
| `copies` | one entry per copy (1..3): `ORIGINAL FOR RECIPIENT`, `DUPLICATE FOR TRANSPORTER`, `TRIPLICATE FOR SUPPLIER` when copies > 1 and copy labels are on, else null |

### Parties

`seller`, `buyer`, `consignee`: `{heading, lines[], has_name}` or null when no line is
visible. When `has_name`, `lines[0]` is the name.

- `seller` (`Seller / From`): name, address, `Phone: `, `Email: `, `GSTIN: ` by the shop switches.
- `buyer` (`Buyer / Bill To`): B2B (bill type b2b or a customer GSTIN) is named by legal,
  then trade name; then `Trade Name: `, `Legal Name: `, `Contact: `, `GSTIN: `, `Phone: `,
  `Address: `, `Place of Supply: 27 - Maharashtra`.
- `consignee` (`Ship To / Consignee`, B2B only): name, address, `GSTIN: `, `State: `.

### Meta (details strip)

`meta[]`: `{kind, label, value}` with kinds `number`, `against_invoice`, `date`,
`place_of_supply` (bill's state, else customer GSTIN, else the shop's state; `-`),
`supply_type` (`Intra-state` / `Inter-state` / `-`), `tax_mode` (GST bills only:
`Prices incl. GST` / `Prices excl. GST`).

### Item rows

`columns[]` (`{kind, label}`) and `rows[][]` (one string per column):
`serial #`, `item Item`, `hsn HSN` (when shown and any HSN or GST), `quantity Qty`
(`2.50 kg`), `mrp MRP` (when a line saved against MRP), `rate Rate` (GST layout:
taxable rate; else selling price), `discount Disc.` (when a line has one:
`₹52.50 (10%)`), `gst_percent GST %`, `gst_amount GST` (GST layout only), `amount Amount`
(GST layout: line amount incl. tax after discount; else selling price x qty).

`tax_table` (null unless GST is shown): the full GST item table:
`columns[]`, `rows[][]`, `rates[][]` (the small rate printed beside a tax amount:
`9%` beside CGST/SGST, `18%` beside IGST, cess %), `totals[]` (`Total` under Item, sums
under value columns, `''` elsewhere). Columns: `serial`, `item`, `hsn HSN/SAC`,
`quantity` + `unit`, `rate` (pre-tax unit price before discount), `discount`
(gross - taxable), `taxable`, `cgst` + `sgst` or `igst`, `cess`, `amount`.
Rate x Qty - Disc. = Taxable on every line.

### Totals

`totals[]`: `{kind, label, amount, text, style}`; `style` is `normal`, `muted`, `grand`.

- Non-GST layout: `subtotal`, `discount` (`Discount (5%)` / `Discount (₹20.00 off)`,
  negative), `grand` (`Grand total`).
- GST layout: `discount` (muted, `Discount (5%) on ₹1,260.00`), `taxable`
  (`Taxable Amount`), `cgst`, `sgst`, `igst` (when the split is shown), `cess`,
  `gst_total` (`GST Total`), `grand`.

`mrp_saving_text` (`You saved ₹35.00 on MRP`), `amount_in_words`
(`Rupees One Thousand ... and Fifty Paise Only`).

### Tax summary

`hsn_summary` (GST shown and HSN summary on): `{headers, rows}` with `HSN/SAC`,
`Taxable`, `Rate`, `CGST` + `SGST` or `IGST`, `Cess` (when any), `Total Tax`; one row per
HSN and rate, sorted by HSN; CGST/SGST split once per row.

### Payment and footer

`payment`: `lines[]` (`{label, value, bold}`: `Paid` `₹500.00 (UPI)`, `Balance due`;
credit note: `Refunded` / `Adjusted ... against INV/...`, `Reason`), `bank_details`,
`upi` (`{upi_id, link, amount, caption}`; only for a live bill with a balance due, the
QR switch on and a valid UPI id; link is the NPCI deep link with every value
URL-encoded). `notes`, `terms_text`, `footer_text` (footer switch).

### Receipt (thermal)

`receipt`: the narrow layout's own facts: `has_gst` (from the bill totals),
`title`, `shop_lines` (as stored), `visible_shop_lines` (by switches), `customer_name`,
`customer_lines`, `tax_mode_text`, `void_reason`, `lines[]` (`name`, `quantity`, `unit`,
`price`, `amount`, `discount`, `tax_rate`), `tax_lines[]`, `discount`
(`amount`, `amount_off`, `percent`), `total`, `mrp_saved`,
`payment_lines[]`, `upi`, `item_count`, `show_shop_name`, `show_number`, `show_date`,
`show_tax_breakdown`, `subtotal`, `total_discount`, `tax_added` (tax on top of
exclusive prices), `tax_total`, `tax_summary[]` (by GST rate).

## Templates and settings

| Setting | Values |
|---|---|
| `invoice_template` (A4/A5) | `advanced_gst`, `tally`, `classic` (default), `modern`, `simple`, `compact` |
| `thermal_template` (58/80 mm) | `compact`, `advanced`, `simple` (default), `classic` |
| `theme_color` | `^#[0-9A-F]{6}$` or null; presets `#F5A623` amber, `#1F3A5F` navy, `#2E7D32`, `#00796B`, `#7B1E2B`, `#5B3E8C`, `#5F6B73`, `#212121` |
| `print_copies` | 1..3 |
| `copy_labels` | 0/1 (labels print only when copies > 1) |

Theme colour (the phone's `PageTones`): text stays dark; the colour only fills light
bands and draws rules. `tint` = colour mixed 86% with white (title band, table header,
grand total), `wash` = 95% (zebra rows), `accent_ink` = colour mixed 45% with black when
its luminance is above 0.35, else the colour (titles). Receipts are monochrome.

Server: `GET /v1/shops/{shop}/bills/{id}/pdf?paper=&template=&copies=` (defaults from the
saved settings; a page template on A4/A5, a receipt style on 58/80 mm, copies 1..3).
The A4/A5 `classic` page there is the server's original layout (unchanged); every other
page template and all four receipt styles (classic included) are drawn from this view as
the phone draws them. Stored ids are only checked to be well-formed (`^[a-z0-9_-]{1,40}$`)
so a template id from a newer app version still syncs; unknown ids print with `classic`
(pages) / `simple` (receipts). The REST settings API and the `template=` parameter accept
only the known ids above.

## "by Storely"

Both sides draw the small logo and "by Storely" at the foot of every page and receipt
(`lib/invoice/templates/storely_mark.dart`, `app/domains/billing/storely_mark.py`; keep the
drawings the same). It is not part of the shared vectors. A Premium shop can turn it off in Bill
Settings: the phone saves `app_settings` key `invoice_storely_mark` = `0`, and the choice counts
only while the shop is on Premium.
