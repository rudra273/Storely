# Create bill

[Audit index](../README.md) · [Issue register](../defects.md) · [Open full screenshot](../existing/10-create-bill.png)

**Route** — Gold center action on the bottom bar

**Review priority** — High · Confirmed

## Current state

The center control has a QR symbol and the accessibility label “Scan”. Tapping it opens Create Bill / Invoice. The empty editor defaults to Walk-in / Cash and has a separate barcode button beside item search.

## Scan opens the bill editor and the search hint clips

The entry cue implies a camera. A merchant trying to bill without a barcode has little indication that this is the right control. The search hint ends in “bar…” and the disabled footer says “Bill” without explaining the next step.

## What works

Keep walk-in entry, held bills, manual search and a dedicated scanner.

## Change to test

Name the entry “New bill”, keep scan explicit beside “Find item”, and test “Review bill” for the next step.

## How to verify

Ask users to begin a sale without a barcode, then start a scan. Verify TalkBack announces the actual destination, search fits at large text, Back preserves a draft and review cannot accidentally submit a sale.

## Evidence

[Flutter source](../../lib/screens/scan_screen.dart)

<img src="../existing/10-create-bill.png" width="320" alt="Create bill on the Galaxy S24 Ultra">
