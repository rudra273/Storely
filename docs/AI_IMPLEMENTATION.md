# Storely Assist | Android implementation plan

**Planning only.** The Android agent owns D0–D6 in `Storely`. Start with [the shared contract, feature matrix and fixtures](AI_ORCHESTRATION.md), [product decisions](../plan.md), [data parity](DATA_MODEL_PARITY.md) and [sync evidence](sync-verification-2026-12-16.md). Preserve current Flutter patterns, local checkout and normal sync. New modules below are proposed.

**First working slice.** A signed-in owner types a mixed-language bill, selects a match from the local catalog, corrects it by touch, loses connectivity and still creates the invoice exactly once. Add voice to that same editor after this works.

## D0 · Prepare without waiting for HTTP handlers

| Entry point today | Planned change |
|---|---|
| `lib/screens/home_screen.dart`, `lib/screens/home/home_assist.dart` | Replace the coming-soon callbacks with contextual actions. Keep the banner dismissal and bottom navigation intact. |
| `lib/screens/scan_screen.dart`, `lib/screens/scan/` | Add an optional mic and chat strip beside the actual bill, with line highlights, unresolved choices, Undo and review. Keep the cart visible. |
| `lib/db/database_checkout_drafts.dart`, `database_bills.dart` and `database_products.dart` under `lib/db/` | Reuse captured scope, cart UUID, expected revision, party prices and existing draft writes. Add ordered operation recovery where necessary. |
| `lib/services/api/api_client.dart`, `server_capabilities.dart` in the same directory | Add typed AI access and session calls alongside the existing API client. Keep long-lived model keys off-device. |
| `lib/screens/products/new_purchase_screen.dart`, `purchase_import_review.dart` | Add a photo source and inbox without disturbing spreadsheet imports or an active manual draft. |
| `lib/db/database_kpi.dart`, `lib/db/database_reports.dart` | Route validated metric queries to existing local calculations and link to reports. |

Inventory active changes in shared files before work. Partition the proposed `lib/services/ai/` transport, local resolver and screen coordinator from UI. Use existing StatefulWidget and DatabaseHelper patterns. Do not move money logic into an AI package. Prepare synthetic item, party, scan and report fixtures. Agree with API on event and report versioning before production networking.

## D1 · Local resolver and cart safety

1. Build a shop-scoped projection over every permitted active product. The picker defaults to a limited set. Avoid using just the loaded picker or an unscoped all-products read. Maintain stable product UUIDs, names, aliases, unit, pack, code and barcode. Support updates from local edits, imports, deletion, conflict resolution and sync. Rebuild after invalidation gaps. Clear per-shop caches on logout, shop change or lost access.
2. Preserve raw mentions. Match exact identifiers first, then normalized tokens, typo distance, Roman Hindi and Devanagari variants plus merchant-approved vocabulary. “Rice”, “rcie”, “chawal” and “चावल” should retrieve relevant choices. Distinguish two 500 ml packs from a loose litre. Reject incompatible conversions. Respect `lib/models/sale_quantity.dart` precision. Never substitute an in-stock brand for an unavailable one.
3. Resolve ambiguous customers locally using safe hints. Do not send the address book or announce balances. Changing the customer must rerun existing party pricing. Offer custom items only through permitted owner/admin controls.
4. Use one serialized edit path for touch, voice, keyboard and barcode. Capture current user, device, shop, cart and revision when dispatching. Persist acknowledged operation IDs with draft changes atomically. Preserve pending/reviewed checkout attempts. Prevent edits to held, switched, handed-off or consumed drafts. Extend SQLite schema only under current baseline and installed-device startup rules.
5. Unit test add versus set versus increment, “डेढ़ किलो”, correction, Undo, duplicates, stale turns, price changes, stock warnings, amount-only bills and item 101. Measure retrieval across 100, 1,000 and 10,000+ items on a budget device.

## D2 · Typed billing and shared daily trial

- Load versioned capabilities and AI access for the signed-in shop. On an older server or a disabled feature, keep manual flows intact. Access is a display hint. The API enforces rights.
- Present the remaining shared Free allowance (one by default, configurable to two), a midnight IST reset, exhaustion message and manual continuation. Refresh after settlement, reconnect, resume, midnight and plan change. Do not use the local device clock as quota authority. A failed task with no usable result can release the reservation. A completed draft edit spends once, including later corrections within that session.
- Bind the session to the selected cart. If another draft exists, offer continue or hold before replacing it. Show tentative speech as pending text. Validate only complete operations, resolve in a batch and show distinct missing, ambiguous and low-stock states. Apply eligible rows, keep unresolved rows out of totals, then acknowledge the persisted revision. Send only permitted minimal outcomes to the session.
- “Bas, UPI” opens review with a proposed method. It cannot confirm money received. Revalidate changed lines and permissions. Use existing `BillTotals.calculate`, invoice identity, checkout save, renderer and sync/reconciliation. No second bill created via the assistant. Verify F01, F02 and manual recovery after reopening SQLite.

## D3 · Voice and mixed input

Add Android microphone permission and an in-language explanation only at first use. The current manifest includes camera permission, which does not grant audio. Use authenticated session tickets and the new Storely voice channel, independent of sync. Negotiate format, bound buffers, stop playback on interruption and handle audio focus, headset changes, calls and denial.

Support tap to start/stop, push-to-talk, quiet replies, visible listening, an idle pause, remaining-time warning, and keyboard/touch alternatives. Stop capture on app lock, background, navigation away, session expiry or shop switch. Close obsolete streams and ignore late callbacks. On connection loss preserve the draft and identify unfinished speech. Resume the same valid task by ID and last sequence or continue manually. Never replay recorded audio automatically. Test Hindi, English, Hinglish, multi-item speech and one interruption racing a tap.

## D4 · Help and business questions

Offer Assist from home and relevant item/report views. Keep separate intents for Storely help, general answers, local lookup and private analytics. Enforce role checks before reading or speaking results. For owners/admins use canonical local report methods when cloud coverage is incomplete. Display exact dates, units, device source, known sync gaps and report links. Keep sales distinct from collections. Use precomputed figures for totals. Do not merge device and cloud totals or expose cost/supplier fields to staff. Test F03 and F07.

## D5 · Photo review and inventory

- Offer separate **Create items** and **Receive purchase** actions. Capture or select 1–5 pages, reorder, retake, check glare, remove location metadata and confirm upload. Use the approved upload destination only. A scoped object-storage host needs an explicit app network policy review. Support retry per page, process restart, expiry and cancellation with the same task identity.
- Show groups, page evidence, duplicate holds, missing values and editable mappings to existing or staged items. Preserve quantities, lots and expiry. Keep an inbox distinct from the single editing composer. A label alone cannot receive stock. Require deliberate group selection and user confirmation. Stop at the existing 200-row limit and account for all excluded rows.
- Current `lib/db/database_purchase_documents.dart` captures a null invoice number and unrecorded payment. Coordinate `lib/models/purchase_composer_draft.dart`, `lib/models/purchase_import_review.dart`, native snapshot/sync and the API duplicate contract before broad posting. Never infer supplier payment from a photo. Preserve non-AI purchases.
- Use existing `commitProductPurchaseBatch` after review and duplicate checks. If a cross-device claim is required but unavailable, save the AI draft for later verification. Keep manual workflows available. Verify F06 on two devices and with the web contributor.

## D6 · Release evidence

Add focused tests under `test/checkout/`, `test/home/`, `test/inventory/`, `test/purchases/`, `test/reports/` and `test/sync/`. Use shared, versioned fixture copies. Update English/Hindi ARB sources and regenerate via the existing localization workflow. Verify long translations, 200% scale, screen-reader labels and 48 dp controls. Run `flutter analyze`, targeted `flutter test` suites, then the full Flutter suite. Use isolated synthetic device accounts and a dedicated QA build.

Report p50/p95 from speech end to saved visible edit, correction rate, unknown SKU recovery, lost-response behavior, trial balance, CPU/memory and microphone shutdown. Test old server, revoked role, pending save, device movement, offline session, process death and rollback. Disabling Assist must leave the same saved checkout available. Coordinate device and real API runs with the integration lead.
