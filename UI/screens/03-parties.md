# Parties

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/03-parties.png)

**Route** — Parties tab

**Review priority** — Medium · Usability risk

## Current state

The empty state describes customers and suppliers. The footer offers Create Party. Search and settings appear in the header.

## Customer and supplier actions use a different label

People who think in terms of customers or vendors may hesitate at “Party”. The screen gives no preview of how the choice affects customer balances and supplier payments.

## What works

Keep one place to search all trading relationships and retain walk-in billing.

## Change to test

Test “Add customer or supplier” with a type choice. Keep walk-in billing available.

## How to verify

Ask someone to add a supplier and then a customer. Check role selection, duplicate names, search dismissal with Back and whether each balance is understood.

## Evidence

[Flutter source](../../lib/screens/parties_screen.dart)

<img src="../existing/03-parties.png" width="320" alt="Parties on the Galaxy S24 Ultra">
