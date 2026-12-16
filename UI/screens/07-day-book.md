# Day book

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/07-day-book.png)

**Route** — Home → Reports → Day book

**Review priority** — Medium · Usability risk

## Current state

The daily summary shows ₹3,000 in sales, +₹3,000 received via UPI and ₹0 net cash. A dated transaction appears below.

## Digital receipts and physical cash need clearer labels

The totals are consistent. The risk is interpreting net cash as total receipts when digital payments account for the entire day. The small explanation carries much of that distinction.

## What works

Preserve signed amounts, daily navigation and the explanation of how cash is calculated.

## Change to test

Label physical cash separately and group digital receipts alongside it. Preserve the calculation explanation.

## How to verify

Ask how much was received digitally and how much should be in the drawer. Repeat with cash, UPI, refunds and cash expenses. Check that an unpaid invoice is never presented as cash received.

## Evidence

[Flutter source](../../lib/screens/reports_screens.dart)

<img src="../existing/07-day-book.png" width="320" alt="Day book on the Galaxy S24 Ultra">
