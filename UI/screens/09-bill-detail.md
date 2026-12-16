# Bill detail

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/09-bill-detail.png)

**Route** — Home → All bills → invoice

**Review priority** — Low · Usability risk

## Current state

A paid walk-in invoice shows Share and Print above the item list, subtotal, total, paid, balance and payment record.

## Repeated amounts compete with the remaining balance

The same ₹3,000 appears as the line amount, subtotal, total, paid amount and UPI receipt. These have different meanings but similar visual weight. The distinction matters more on partly paid bills.

## What works

Keep Share and Print visible. Preserve every tax, payment and adjustment detail for reconciliation.

## Change to test

Preserve both actions. Group total, paid and balance, expanding detailed calculations when needed.

## How to verify

Find the payment method and remaining balance on paid and partial invoices. Locate both receipt actions without opening overflow. Repeat with split payments, discounts and tax.

## Evidence

[Flutter source](../../lib/screens/billing/bill_detail_page.dart)

<img src="../existing/09-bill-detail.png" width="320" alt="Bill detail on the Galaxy S24 Ultra">
