# Prompt — Section 1: Android Items Page Redesign

Implement a clean, modern redesign of the **Items** section in the Android app (`/Users/rudra/projects/Storely`, branch `package-com-storely`).
**Scope is Android ONLY** — do not touch `storelyapi` or `storelyweb` in this task.

---

## Design Direction
- **Clean, flat, airy UI** — eliminate the heavy "cards everywhere" look. Use clean surface backgrounds, subtle hairline dividers, pill filter chips, crisp typography, and generous spacing.
- **Keep Storely's existing theme & brand colors** (`AppColors` navy/amber, light + dark mode support). Do not copy competitor purple colors.
- **Keep all existing working data/DB logic** (SQLite v31, `item_type`, `tax_type`, `gst_percent`, `cess_percent`, category default GST auto-fill, barcode scan + EAN-13 generate, stock adjust, stock history, labels, export).

---

## 1. Items List Screen (`lib/screens/products_screen.dart` + `lib/screens/products/`)

### Top Bar & Filters
- Clean AppBar: title **Items** (with subtle count when non-empty), inline **Search** toggle, **Item Labels / Export** overflow menu (keep header uncluttered — max 2–3 icons).
- Clean horizontal pill filter bar directly below AppBar:
  - **`Low Stock`** toggle pill
  - **`Category ▾`** dropdown pill
  - **`Filter / Sort`** pill (opens clean bottom sheet for Supplier, Type: Product/Service, Sort order)
- Show active filter chips with quick clear when filters are applied.

### List Rows (No Heavy Boxed Cards)
- Replace heavy bordered/elevated item cards with **clean flat list rows** separated by subtle hairline dividers:
  - Left: Item Name (bold), optional `Service` badge or Category/Code subtitle, Selling Price (and Purchase Price if admin).
  - Right: Stock badge (color-coded for low/out of stock; hidden for Services) + clean quick-action menu (`Adjust Stock`, `Stock History`, `Delete`) — tapping the row opens the full-screen Edit Item page; long-press still works for multi-select.

### Empty State & Bottom Actions (Fix Duplicate Buttons!)
- **Never show 2 duplicate "Add Item" buttons.**
- When the list is **empty** (or non-empty), use **one consistent bottom action area** (no extra "Add Item" button inside the centered empty state when the bottom CTA is already visible):
  - Clean centered empty illustration/icon + `"No items yet"` + short 1-line helper text (no duplicate CTA button in the middle).
  - Bottom sticky/floating pill bar with **two distinct actions**:
    1. Primary pill button: **`+ Create New Item`** (opens full-screen Create Item)
    2. Secondary pill button: **`Bulk Action`** (opens the new Bulk Actions placeholder screen)
- Hide the bottom bar when in multi-select mode.

---

## 2. Bulk Actions Screen (Placeholder for Now)
- Create a dedicated, clean full-screen `BulkActionsScreen` (e.g. `lib/screens/products/bulk_actions_screen.dart`) opened from the **`Bulk Action`** button on the Items screen.
- For now, show a clean flat grouped list layout with clear **"Coming soon — being reworked"** placeholder rows (no heavy cards):
  - *Edit Items in Bulk*: **Edit Bulk GST Tax Rate**, **Bulk Update Category**
  - *Import & Export*: **Import from Excel / CSV**, **Export Items (Excel / CSV)**, **Print Barcode / QR Labels**
- Tapping any placeholder row shows a clean snackbar/note (`"Bulk actions are being redesigned — coming in the next update"`), keeping the screen neat and ready for Section 2.

---

## 3. Full-Screen Create / Edit Item (`lib/screens/products/item_form_screen.dart`)

Redesign the full-screen Create / Edit Item page to be **flat, clean, tabbed, and fast** (no nested cards or long walls of collapsed boxes):

### Top Fixed Header Section (Always Visible)
- Clean AppBar: back arrow, **`Create New Item`** (or **`Edit Item`**).
- **`Item Name *`** text field (clean outlined input, clear placeholder e.g. `Ex: Basmati Rice 1 kg`).
- Compact 2-column row right below:
  - Left: **`HSN`** (switches label to **`SAC`** when `Service` is selected)
  - Right: **`Item Type`** clean pill toggle: **`Product`** | **`Service`**

### Clean Tab Bar (3 Tabs — Flat Underline Indicator)
1. **`Pricing`** tab (default):
   - **`Unit`** selector (e.g., `PCS`, `KG`, `BOX`, with `+ Add custom`)
   - **`Sales Price`** input (`₹`) with inline **`With Tax` / `Without Tax`** selector
   - **`Purchase Price`** input (`₹`, optional) with inline **`With Tax` / `Without Tax`** selector
   - **`GST & Cess`** selector supporting `None`, `Tax Exempt`, `GST @ 0%`, `5%`, `12%`, `18%`, `28%` (+ custom) and optional **`+ Cess (%)`**
   - Show a subtle 1-line hint when GST was auto-filled from the selected Category
2. **`Stock`** tab *(automatically hidden or shows a clean "Services don't track stock" note when `Service` is selected)*:
   - 2-column row: **`Opening Stock`** (with unit suffix e.g. `/PCS`) + **`As of Date`** (date picker, defaults to today)
   - **`Item Code / Barcode`** input field
   - Directly below it, 2 equal-width outlined pill/action buttons side-by-side:
     - **`Generate`** (generates unique collision-checked code, confirms before overwriting)
     - **`Scan Barcode`** (opens camera barcode scanner)
   - **`Low stock alert`** clean flat switch row — when toggled ON, reveals the threshold input
3. **`Other`** tab:
   - **`Item Category`** pill/dropdown selector (with `+ Add Category`; picking a category auto-fills its default GST/Cess on a new item)
   - **`Item Description / Notes`** multiline input (optional)

### Sticky Bottom Footer Bar
- Left: clean text button **`Save & New`** (on Create mode)
- Right: full-height primary pill/rounded button **`Save`** (or **`Update Item`** when editing)

---

## Verification & Phone Install
1. Run `flutter analyze` (must be **0 issues**).
2. Run `flutter test` on item/billing/purchase suites (`test/m1_0_items_gst_test.dart`, `test/purchase_history_screen_test.dart`, etc.) and update widget tests for the redesigned layout.
3. Build & install the **debug APK** onto the connected Android phone (`flutter build apk --debug && adb install -r build/app/outputs/flutter-apk/app-debug.apk`).
4. Commit cleanly in `/Users/rudra/projects/Storely`.
