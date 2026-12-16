# Create item

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/12-create-item.png)

**Route** — Home → Add Item

**Review priority** — High · Confirmed

## Current state

Name receives focus. HSN, Product or Service, Pricing and Stock tabs, unit and category are visible above Save & New and Save. The phone keyboard fills the lower screen.

## The keyboard pushes sale price below the visible area

A user can reach Save before seeing the sale price. If a field needs attention outside the visible area, users must discover where to scroll. This capture establishes visibility only. No save or validation failure was tested.

## What works

Keep the persistent save controls and the separate Stock tab.

## Change to test

Test name → sale price → unit first, preserve required tax fields, scroll directly to validation errors and keep entered values across tabs.

## How to verify

With the keyboard open, enter a name and price, switch tabs and return. Verify no values disappear, the first invalid field receives focus and Save & New is distinguishable from Save. Repeat for services and a tax-registered shop.

## Evidence

[Flutter source](../../lib/screens/products/item_form_screen.dart)

<img src="../existing/12-create-item.png" width="320" alt="Create item on the Galaxy S24 Ultra">
