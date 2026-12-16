# Home

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/01-home.png) · [Below the fold](../existing/11-home-lower.png)

**Route** — Home tab

**Review priority** — High · Confirmed

## Current state

The sales card shows ₹3,000 booked and collected via UPI. Cash and Card both show zero. The period selector sits above sales, balances and stock. Add Item, Expenses, Reports and Labels follow.

## The latest paid receipt is missing from Home

The only bill list covers unpaid sales. Reopening the paid receipt takes All bills → invoice. The dark panel reserves space for two unused payment methods.

## Stock status is misleading

Both empty sections retain View All links. With zero catalog items, Home says “All stocked up!” A new shop cannot tell whether stock tracking is configured.

## What works

Keep global search, sync status and a direct route to all invoices.

## Change to test

Lead with Sales and Collected. Show “UPI ₹3,000” and expand for the split, comparison and profit where permitted.

Distinguish no inventory from healthy inventory. Collapse cleared queues and remove empty links.

### Home layout to compare

1. **Header** — current shop, sync health, global search and alerts. Show a text explanation for failed sync. Keep the shop visible when switching businesses.
2. **Today** — lead with the selected period's sales and collections. Separate “Outstanding now” and “Low stock now” from the date filter. In [Home data loading](../../lib/screens/home_screen.dart) those two queries do not follow the sales period.
3. **Frequent actions** — make New bill reachable at all times. Try Add item, Expense and Reports as shortcuts. Let repeat users pin Labels or another task. Avoid duplicating the same primary action in multiple rows.
4. **Latest bills** — show the last three active bills across payment states, newest first, with a visible All bills link. Aim for one full row above the fold at normal size. Open existing detail for sharing or printing. Clearly label this list as independent of the sales period. Offer an Unpaid filter with count and outstanding amount.
5. **Attention** — surface unresolved payments and stock problems with direct actions. Move urgent failures above routine content. For this shop, replace the stock reassurance with one dismissible “Add or import items” banner. Hide after setup. No automatic rotation or persistent promo above billing.
6. **Adapt to activity** — before the first sale, use a short first-bill prompt. After a sale, replace it with activity. During offline use show pending sync separately from payment status. Preserve existing section preferences.

Compare the existing two-tap route to detail with a single tap on a recent bill. Keep financial detail accessible to authorized roles.

## How to verify

Start with no items, add one healthy item, then reduce it below its threshold. Expect three distinct messages. Reopen a paid invoice directly from Home. Change the sales period and verify that current balances remain clearly labeled.

## Evidence

[Flutter source](../../lib/screens/home_screen.dart)

<img src="../existing/01-home.png" width="320" alt="Home on the Galaxy S24 Ultra">

<img src="../existing/11-home-lower.png" width="320" alt="Home showing empty unpaid and inventory sections">
