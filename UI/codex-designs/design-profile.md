# Storely for Android · Design profile 01

**Review draft** · Light mode · Home, Items, New bill, Parties and More · 360–412 dp phones

A merchant should be able to reopen the last receipt, see what needs attention and start a sale from the first screen. Manual billing stays one tap away. AI has a separate, optional place beside each task. All names, transactions and generated drafts in the preview are examples.

## What came from the ten references

| References | Keep | Adapt for Storely |
|---|---|---|
| [Dashboard](../ref/1000135093.jpeg), [Parties](../ref/1000135095.jpeg), [Items](../ref/1000135097.jpeg) | Recent activity, filter chips, visible stock, reachable actions | One primary bill action. Put inventory import beside item creation. |
| [Discovery](../ref/1000135099.jpeg), [Settings](../ref/1000135101.jpeg) | Group related tools and give them recognizable icons | Put less frequent tools in More. Reserve a dedicated discovery tab until there is evidence people need it. |
| [Business menu](../ref/1000135103.jpeg), [Transactions](../ref/1000135105.jpeg) | Pale canvas, grouped shortcuts and direct receipt access | Keep the last three sales visible when possible. Give each row a name, amount, time and text status. |
| [Offer sheet](../ref/1000135107.jpeg), [Home](../ref/1000135109.jpeg), [Language](../ref/1000135111.jpeg) | Illustrated focal point, confident type and simple choices | One dismissible banner with a task. No autoplay or blocking promotion. Open a sheet only after a tap. |

## Visual language

| Role | Light appearance | Use |
|---|---|---|
| Ink | #142139 | Titles, totals and text on gold |
| Link | #2455D6 | Secondary text links such as View all |
| Storely gold | #FFCA48 | Shop identity, New bill and primary actions. Pale yellow marks selections. |
| Canvas and surface | #F3F6FB and #FFFFFF | Flat page and grouped content |
| Supporting text | #56657C | Times, units and invoice numbers |
| AI | #543DB3 on #EFECFF | Sparkle plus an explicit AI label |
| Paid and due | #116747 on #E1F6EB and #99410B on #FFF0DD | Always spell out the state |

Use Android system Roboto and the platform Devanagari fallback. Try 26 sp for the leading figure, 20 for page titles, 16 for section headings, 14–16 for rows and 12 for metadata. Use tabular figures and Indian digit grouping. Show paise when present. Test long Hindi labels, 200% type and TalkBack before committing to a scale.

Start with 16 dp page margins, 12 dp group gaps, 16 dp corners and low elevation. Use 22–24 dp outline icons inside 48 dp tap areas. Small original vector illustrations distinguish AI tasks and product categories. Keep receipt rows free of decorative artwork. Keep the preview in light mode regardless of device or chat appearance.

## Five screens

- **Home** — shop identity, sync and alerts. The first draft’s white card leads with total sales and collections. Below the divider, show To collect, Low stock and Bills. Follow with Add item, Expense, Parties and Reports, then the lavender Bill by voice preview and Latest bills. With no tracked inventory, offer setup instead of claiming healthy stock.
- **Parties** — dedicated page with customer and supplier filters, search, balances, a dismissible ledger shortcut, Add party and Ledger. To collect on Home opens the matching party list. Keep the paired To collect and To pay cards on Parties.
- **More** — dedicated business profile, tools, settings and support page with search. Keep frequent tasks visible and group less common options by purpose.
- **Items** — search, stock filters, illustrated product rows and a persistent Add item. AI can propose a batch from a supplier invoice. Keep manual entry and file import available. Review quantities, existing matches and price before accepting a batch.
- **New bill** — open a dedicated editor with the customer, optional AI shortcut, product search and barcode entry. Quantity controls recalculate the total. Review precedes confirmation. Back preserves unfinished work. Keep a direct path to walk-in billing.

Navigation in this draft is **Home · Items · New bill · Parties · More**. Latest bills appears only on Home. View all opens searchable bill history within Home, including payment and cancellation filters. New bill opens the editor. More and Parties are full pages.

## AI and trust

The demo uses fixed examples only. It reads no files, records no audio and sends no data. In a future connected version, let people opt into text, voice or photo for a single task. Request access only after they choose an input. Identify uncertain fields, show the affected shop and let users edit or discard. Never issue an invoice, adjust stock, message a customer or record a payment from an AI suggestion alone. Leave manual controls available offline. Hide unavailable features in production until they work.

## Motion and review

Use Android predictive back on detail routes and standard bottom sheets. Try 150 ms for tab emphasis and 200–250 ms for sheet entry. Keep page changes immediate, avoid horizontal swipes across primary destinations and respect Remove animations. Do not animate currency counts.

**Open for revision** — No design decisions are final. Compare the banner position, shortcut order, yellow actions and selected tabs against the supplied light-mode references before implementation.
