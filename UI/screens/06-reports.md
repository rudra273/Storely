# Reports

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/06-reports.png)

**Route** — Home → Reports

**Review priority** — Medium · Confirmed

## Current state

A horizontally scrolling report row sits over a second strip for dates. Stock value is partially visible. Booked, Collected and Average order value show ₹3.0K for one sale.

## A single data point gets a full trend chart

One dot cannot establish a trend. The chart consumes much of the screen and the partly hidden shortcuts require exploration. The emoji heading also uses a different icon treatment from the report tiles.

## What works

Keep quick access to Day book and the ability to customize the dashboard.

## Change to test

Show common reports and “All reports”. Use a single period control. Show an exact daily value until a trend exists.

## How to verify

Check zero, one and multiple dates. Verify the exact value is available, the period stays apparent and users can locate Stock value and tax reports without guessing where to swipe.

## Evidence

[Flutter source](../../lib/screens/analytics_screen.dart)

<img src="../existing/06-reports.png" width="320" alt="Reports on the Galaxy S24 Ultra">
