# Storely · Design review

[Open the prototype](index.html) · [Design profile](design-profile.md)

## Where a sale can slow down

I inspected [all 12 current screens](../existing/) and [all 10 references](../ref/) before opening Codex 1. These are design observations from the screens and interactive prototypes. No merchant interviews were conducted.

| Job | Possible hesitation | Response |
| --- | --- | --- |
| Quick sale | The yellow scanner on the current Home gives no clue that it starts a sale. The empty editor provides little guidance after choosing a customer. | Label the centre action New bill. Start with Walk-in customer selected and show the product list immediately. Each plus becomes a quantity control in place. |
| Reopen a receipt | The current Home emphasises unpaid bills and alerts. A customer returning for a paid receipt may remember only the time or amount. | Put mixed-status bills directly under shortcuts. View all searches names, amounts and bill numbers. A receipt shows each quantity and price. |
| Check dues | Today’s sales and a balance across several days answer different questions. The original empty Parties screen offers few clues about this distinction. | Home shows ₹2,515 pending against today’s bills. Parties shows ₹4,215 outstanding across all dates. Both lead to the underlying records. |
| Restock | The original item form separates pricing and stock. The keyboard obscures much of the form. | A stock row opens directly to packs received. New items show pack size, price and quantity together. Sold-out stock and low positive quantities have separate filters. |

The references suggested recent transactions, paired balances, compact filters, illustrated shortcuts, grouped settings and a simple language picker. The initial layout reserved one illustrated area for sales and kept the space between shortcuts and receipts clear. Promotional carousels and floating actions in the reference screens would compete with the next transaction.

## Compared with Codex 1

I read the [first design profile](../codex-designs/design-profile.md), opened the [first prototype](../codex-designs/index.html), reopened Neha Sharma’s paid #1048 and increased the rice quantity from two to three. Its total changed from ₹385 to ₹505.

- **Kept** the sales-first hierarchy, labelled shortcuts, pinned billing action and recent rows with names and amounts. The second design uses a yellow shop scene and one quieter white list. The illustration costs some height. Removing the Home AI banner gives that space back to receipts.
- **Changed** the summary to show how the selected day’s sales divide into paid and unpaid. All-date dues move to Parties. That takes an extra tap from Home but removes ambiguity about the period. Low stock takes the shortcut previously used for Parties, which already has a tab.
- **Changed** the prefilled editor to a blank basket with products ready to add. The merchant makes the first selection. The chance of carrying example items into a new sale falls. The fuller receipt takes more space than the original summary sheet and supports checking individual charges.
- **Moved AI into the task.** Voice and text live in New bill. Photo entry lives in Items and Add item. This makes the previews less visible on first launch and keeps normal checkout direct.

## Rendered checks

I exercised both **360 × 800** and **412 × 892** CSS-pixel frames in the in-app browser. I repeated the four paths after the spacing and navigation adjustments.

| Path | Observed at both widths |
| --- | --- |
| Walk-in sale | Searched `rice`, added Basmati rice at ₹120, increased to two packs and reviewed ₹240. Back retained the basket. |
| Receipts | Opened Priya Shah’s #1054, paid ₹725 by UPI. Used View all → Unpaid, searched Rajesh, opened #1052 and returned to the two matching unpaid bills with the query intact. |
| Inventory | Reviewed Masala tea with three packs left. Opened Add from photo, changed draft Moong dal from 12 to 22 packs, then discarded it. The filter still showed 3, 4 and 2 packs. The catalogue still contained 11 items. |
| Parties and More | Rajesh Kumar’s ₹2,075 matched ₹1,255 plus ₹820. More → Bill settings showed MM-1055, prefix, UPI and receipt footer. |

Additional checks covered the long catering business name, Hindi search for `चावल`, enlarged text, the offline indicator and recovery from zero results. I edited the sample voice text to `1 milk, 2 tea`, increased milk to two and discarded a ₹350 draft. In the embedded preview I also saved a separate ₹530 UPI sale. Sales rose to ₹13,605, rice dropped to 16 packs and tea to one. In the standalone browser, Back kept the Unpaid filter. Recording ₹1,255 against #1052 reduced today’s pending amount to ₹1,260.

I moved receipt actions into the fixed footer after seeing them below the fold at 360 px. I separated helper text from headings, enlarged quantity controls and adjusted the visible Home receipt count by height to keep complete rows clear of the raised button. The short desktop preview shows two rows. The two review phones show three and four.

## Simulation boundary

The sample ledger runs in memory. Refreshing resets business changes. The day summary groups payments by the bill’s issue date. Payments settle a whole bill. Inventory uses whole packs and whole-rupee prices. The voice action supplies a transcript, text matches a local catalogue, and the photo uses an illustrated supplier slip. No microphone, camera, AI service, real payment, printer, sharing or sync is connected.

The device chrome is illustrative. Browser checks do not establish native Android keyboard behaviour, predictive Back, TalkBack, physical reach or full Hindi localisation. Reduced-motion and short-viewport rules are included. Those OS settings were not tested on a physical phone. The design remains open for feedback.
