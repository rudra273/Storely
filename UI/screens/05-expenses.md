# Expenses

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/05-expenses.png)

**Route** — Home → Expenses

**Review priority** — Low · Usability risk

## Current state

The selected month and ₹0 total sit at the top. Example expenses appear in the middle. Add expense sits at the bottom right.

## The empty-state guidance is far from Add expense

The examples, zero total and action are three separate areas to scan. An empty previous month may also look like a shop that has never recorded expenses.

## What works

Keep month navigation, total and the persistent entry point for busy months.

## Change to test

Put a short example and Add expense together. Retain the month selector and reachable action once populated.

## How to verify

Compare an empty current month, a previous empty month and a month with entries. Confirm users can identify the selected month before starting an expense and cancel without changing totals.

## Evidence

[Flutter source](../../lib/screens/expenses_screen.dart)

<img src="../existing/05-expenses.png" width="320" alt="Expenses on the Galaxy S24 Ultra">
