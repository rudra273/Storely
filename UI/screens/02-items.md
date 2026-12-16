# Items

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/02-items.png)

**Route** — Items tab

**Review priority** — Medium · Usability risk

## Current state

An empty catalog offers Create New Item and Bulk Action. The empty-state copy mentions importing a list. Search, settings and overflow remain visible.

## Import is hidden behind Bulk Action

A merchant bringing a catalog from another system must infer which action starts import. A first-time user may also interpret bulk operations as requiring selected rows.

## What works

Keep the bottom action within thumb reach and retain a route to manual entry.

## Change to test

Show Add item and Import items for a new shop. Introduce bulk operations after the first import or entry.

## How to verify

Ask a first-time owner to import a list without guidance. Check that they can find import, cancel safely and still create one item. Repeat with an existing catalog and selection mode.

## Evidence

[Flutter source](../../lib/screens/products_screen.dart)

<img src="../existing/02-items.png" width="320" alt="Items on the Galaxy S24 Ultra">
