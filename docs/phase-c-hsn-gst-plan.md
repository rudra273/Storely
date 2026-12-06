# Phase C — HSN/SAC & GST rate finder: data plan

Status (6 Dec 2026): tooling, API endpoint and app finder built. GSTN HSN
directory imported (21,928 HSN + 681 SAC codes, file dated 1 Dec 2026) with a
starter `search_words.csv` (everyday, Hinglish and Hindi words).
Rate table, **common goods only** (owner's choice, 6 Dec 2026): 171 rows in
`gst_rates.csv` covering the goods in `search_words.csv`, each with its exact
notification entry. Read from 9/2025 (+ 18 Sep 2025 corrigendum, 01/2026,
02/2026) and 10/2025 (+ corrigendum, 03/2026); PDFs and SHA256SUMS in
`storelyapi/reference/gst/source/` (git-ignored). Not covered: services, tobacco,
bricks, handicrafts, and goods outside the common list (code-only there).
Nil rows (10/2025) set the item to Tax Exempt. **Needs owner + CA review
before release.**

## What exists today

- Items already store `hsnCode`, `hsnType`, `hsnDescription` (`lib/models/product.dart`),
  typed by hand on the item form; categories carry default HSN and GST
  (`lib/models/pricing.dart`).
- There is no reference data: no code list, no rates, nothing to search.

## Key fact that shapes the design

An HSN code does **not** map to one GST rate. Rates are set in notification
schedules by heading or sub-heading **plus a description and conditions**
(price slabs, "other than…", packaged/unpackaged). Example: footwear depends on
the sale price per pair. So the finder must **suggest** one or more rate rows
with their wording, and the shop owner picks. It never sets a rate silently.

## Data, in two layers

### 1. Code directory (codes + official descriptions)

- Source: GST portal, Services › User Services › Search HSN Code ›
  "Download HSN Directory in Excel Format" (GSTN). It has goods (HSN) and
  services (SAC) codes with technical descriptions, but **no rates**.
- Use: search by code or words, check a typed code exists, fill the
  description.
- Size: tens of thousands of rows (about 1.5–2 MB raw, roughly 0.4–0.5 MB
  gzipped). Not shipped in the app: downloaded once (see below).

### 2. Rate table (curated)

Built by hand from the official notification texts, one row per schedule entry:

| field | example |
|---|---|
| `hsn_prefixes` | `6403`, `6404`, `6405` |
| `description` | Footwear of sale value not exceeding ₹2,500 per pair |
| `rate` | 5 (total GST; CGST+SGST = half each, IGST = full) |
| `condition_note` | sale value ≤ ₹2,500 per pair |
| `source` | Notification 9/2025-CT(R), Schedule I, S. No. … |
| `effective_from` | 2025-09-22 |

Sources, checked on CBIC's Tax Information Portal on 6 Dec 2026
(taxinformation.cbic.gov.in, GST > Notifications > Central Tax (Rate)):
- Goods: **9/2025-CT(R)** (17 Sep 2025, in force 22 Sep 2025; replaced 1/2017)
  and its 18 Sep 2025 corrigendum, as amended by **19/2025** (31 Dec 2025,
  tobacco), **01/2026** (30 Apr 2026, Finance Act 2026; with its 6 May 2026
  corrigendum) and **02/2026** (28 Oct 2026, 57th GST Council).
- Exempt (nil) goods: **10/2025-CT(R)** (replaced 2/2017) and its 18 Sep 2025
  corrigendum, as amended by **03/2026** (28 Oct 2026).
- Special cases: 13/2025 (handicrafts, amends 21/2018), 14/2025 (bricks).
- Services: **11/2017-CT(R)** as amended over the years, lately by
  **15/2025** and **06/2026** (28 Oct 2026). Exempt services: 12/2017 as
  amended by 16/2025 and **07/2026**. 11/2017 has many amendments since 2017,
  so services need a consolidated text (a CA's, or CBIC's if published).
- Cross-check: CBIC's GST Ready Reckoner (CGST rates on goods as on
  22 Sep 2025) and a state consolidated chart (e.g. West Bengal, 16 Apr 2026).

Matching: given an item's code, show every rate row whose prefix matches,
longest match first, each with its description and condition.

## One source, served by our API (built)

- `storelyapi/reference/gst/`: `hsn_directory.csv` (from the GSTN Excel),
  `gst_rates.csv` (curated), `manifest.json` (`as_of`, sources). Rules in
  `app/domains/reference/gst.py`; `make gst-import FILE=...`, `make gst-check`.
- `GET /v1/reference/gst` (public, no account, 60/hour per IP): the checked
  bundle, gzip, `ETag` = SHA-256 of the body, `If-None-Match` → 304.
- Phone (`lib/services/gst_reference.dart`, `GstReferenceStore`): downloads on
  first use of the finder, verifies the body against the ETag, keeps it in app
  storage, works offline after that, re-checks at most once a day. No internet
  on first use → "connect once" message; typing the code always works.
- Updating rates = edit the CSV, review, deploy the API. No app release.
- Web: same endpoint when the web finder is built.

## Validation (automated)

- Every rate row's prefix exists in the code directory.
- Rates come from the allowed set (0, 0.25, 1.5, 3, 5, 18, 40, plus any special
  rate listed in the source) and must not be blank.
- No two rows have the same prefix and identical conditions.
- Each row has a source reference and an `effective_from` date.
- A "golden" test set of about 50 common shop items (rice, soap, mobile,
  footwear by slab, beverages after May 2026, and so on) with known rates.

## In the app (after the data exists)

- Item form (built) and, later, the category screen: a search sheet. Built:
  code prefix; English words at word starts, plurals folded; a code also
  matches its broader headings' words (so "Other" sub-codes are found, shown
  as "Other · Under 6403: …"); everyday, Hinglish and Hindi words from
  `search_words.csv` ("mobile", "chappal", "चावल"), ranked first when the
  query is exactly one of them. The GSTN file has no trade-name column, so
  `search_words.csv` is how common names get in. Picking a code fills HSN
  and description and **suggests** GST; the user confirms.
- Each suggestion is labelled "Rates as of <as_of> · check with your CA".
- No change to bills already issued.

## Effort and risk

- Code directory import: small (scripted).
- Rate table: the real work. About 1–2 days for the goods schedules plus
  services, then a **review by a CA**. A wrong rate ends up on real invoices.
- Updates: rate changes come by notification at any time. Re-check CBIC
  notifications since `as_of` regularly; a reviewed change ships with an API
  deploy.
- Reuse: notifications are published in the Official Gazette. Confirm with
  your CA or legal adviser before shipping derived data. Do not copy
  third-party compilations (ClearTax, Petpooja, etc.).

## Decisions needed

1. ~~Scope of the first release?~~ **Decided 6 Dec 2026: goods and services
   (HSN and SAC).**
2. ~~Who reviews the rate table?~~ **Decided 6 Dec 2026: both, the owner and a CA**,
   before each release of the data.
3. ~~Bundle only, or bundle plus a server update endpoint?~~ **Decided 6 Dec 2026
   (changed the same day): download on first use from our API, kept on the
   phone; nothing added to the app size.** No third-party API: none is official
   or free, and ours keeps item searches private and rates CA-reviewed.
4. ~~Hindi search words in the first release, or later?~~ **Decided 6 Dec 2026:
   later; then built the same day on request** as a starter
   `search_words.csv` (about 110 rows). Grow it from real searches.
