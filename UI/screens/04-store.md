# Store

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/04-store.png)

**Route** — Store tab

**Review priority** — Medium · Usability risk

## Current state

Search settings is followed by the shop profile, the business switcher, Add a business, Premium and settings groups.

## Two Shop 1 rows lead to different tasks

The repeated shop name and similar leading icons make profile editing and switching easy to confuse. On this phone only the first settings rows fit above the navigation bar.

## What works

Preserve settings search, visible business identity and owner or staff context.

## Change to test

One current-shop block with explicit Edit profile and Switch business. Keep search and group settings by task.

## How to verify

Find Bill Settings, edit the current profile and switch businesses in separate trials. Verify the active business is obvious afterwards and staff only see permitted actions.

## Evidence

[Flutter source](../../lib/screens/store_screen.dart)

<img src="../existing/04-store.png" width="320" alt="Store on the Galaxy S24 Ultra">
