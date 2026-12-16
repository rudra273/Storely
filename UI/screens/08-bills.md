# Bills

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/08-bills.png)

**Route** — Home → All bills

**Review priority** — Medium · Confirmed

## Current state

Active and Cancelled tabs sit above the daily total. The sole row includes an invoice number, time, amount and Paid badge. A New Bill button sits at the bottom.

## The list drops the walk-in identity

The detail screen identifies a walk-in sale. The list omits that cue. Finding a specific receipt among several similar amounts may require opening each one.

## What works

Keep the explicit Paid label, date grouping, filters and New Bill action.

## Change to test

Reuse one receipt row on Bills and Home with walk-in or name, time, number, amount and status.

## How to verify

Compare two equal-value sales, one named and one walk-in. Find the correct invoice, open it and return with search, filters and scroll position intact. Check partial and cancelled states.

## Evidence

[Flutter source](../../lib/screens/bills_screen.dart)

<img src="../existing/08-bills.png" width="320" alt="Bills on the Galaxy S24 Ultra">
