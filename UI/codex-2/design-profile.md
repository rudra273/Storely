# Storely for Android · At the counter

**Design review · Light mode · Mehta Mart, Pune**  
Open [index.html](index.html) in a browser. No installation, account or connection is needed. The figures belong to a fictional shop on 16 December 2026.

## What the merchant sees first

A yellow shopfront frames one number, the value of the selected day’s sales. The check and clock below it split that amount into collected and pending. Tap the date to compare days, the total to open those bills, or either subtotal to see its receipts. Parties carries the balance across all dates.

The four shortcuts cover Add item, Expense, Low stock and Reports. The small red count belongs to Low stock. Sold-out products have a separate filter in Items. **Latest bills** stays on Home. Each row pairs a familiar name or walk-in bag with a bill number, time, amount and written payment state.

## One-handed use

**Home / Items / New bill / Parties / More** stays in that order. A raised yellow plus opens an empty walk-in editor. It also shows the piece count when a bill is in progress. The editor replaces the tab bar with the total and Review bill. Back keeps the basket. Saving creates a receipt and clears the basket.

Items opens stock details when a product is tapped. Parties opens the bills behind a balance. More gives bill settings the first position under Business. Lavender and explicit AI labels identify optional previews. A draft stays separate until the merchant accepts it. A bill still needs a separate save.

## Visual choices

| Element | Treatment |
| --- | --- |
| Shop identity | A shuttered storefront mark, an illustrated kirana with a parked scooter, and distinct product packs. Hand-drawn shortcut symbols share the pack colours. |
| Primary action | Storely yellow `#FFCB29` with ink `#1C2028`. White surfaces and fine dividers keep transaction rows aligned. |
| Meaning | Green `#087453` for received amounts, burnt orange `#A4410F` for unpaid bills. Text accompanies colour. |
| Type | Local DM Sans, platform Devanagari fallback. Typical sizes are 34–38 px for sales, 22 for page titles, 15–16 for names and 13 for metadata. Indian grouping and tabular figures support comparison. |
| Geometry | 16–18 px outer margins. Most controls are 44–54 px high, with full-width receipt rows and fixed actions above the gesture area. |
| Motion | 150 ms page fade and 180 ms sheet entry. Reduced motion removes both. Totals change immediately. |

More includes Hindi, a 125% type setting and an offline indicator. Item names remain shop data. Search accepts common Hindi product terms. Long names wrap in rows and the full shop name is editable from its header. Controls stay in the scrollable area when vertical space is limited.

## Editable files

[Layout](index.html) · [Styles](storely.css) · [Interactions and sample records](storely.js) · [Product and shortcut artwork](art.js) · [Shop illustration](assets/kirana.svg) · [Lucide icons](assets/icons.js)

The [DM Sans licence](assets/LICENSE) and [Lucide licence](assets/lucide-license.txt) accompany the local assets. [storely-android.html](storely-android.html) contains the self-contained chat preview. Both versions use the same design.
