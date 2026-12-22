# Storely Assist | Cross-repository implementation plan

**17 December 2026 · Implementation in progress · Contract v1**

Start here before assigning work. This document coordinates three independent repositories. It defines the intended behavior and proposed interfaces. No AI endpoint, schema, permission change or rollout in this plan has shipped. Existing billing, security, sync and entitlement rules still apply.

| Assignment | Read next | Owns |
|---|---|---|
| Integration lead | [Current product decisions](../plan.md) and this document | Shared semantics, dependency order, cross-repo evidence and rollout |
| API agent | [storelyapi plan](../../storelyapi/docs/AI_IMPLEMENTATION.md) | API schemas, authorization, daily trials, provider routing, jobs, web resolution, admin policy and audit |
| Android agent | [Storely plan](AI_IMPLEMENTATION.md) | Flutter Assist, offline catalog and reports, live local cart, photo review and ordinary checkout |
| Web agent | [storelyweb plan](../../storelyweb/docs/AI_IMPLEMENTATION.md) | Merchant Assist, live browser checkout and the separate developer AI console |

Keep siblings named `Storely`, `storelyapi` and `storelyweb` for cross-links. The implementation plans live in each repo's `docs/`. Use one integration lead and three repo agents. The lead coordinates, without acting as a fourth writer in the feature code.

## Implementation checkpoint on the isolated ai branches

The testable increment includes G0–G2 work and G3 voice billing. All three AI worktrees are siblings under the same parent. Use the existing `ai` branch in each checkout. Keep the original development folders and their running services separate. The rest of this document describes the target architecture.

- **Provider boundary.** Gemini handles typed help and typed or spoken bill additions through the [API contract](../../storelyapi/docs/API_CONTRACT.md). Configure `STORELY_GEMINI_API_KEY` only in the API checkout. A developer must enable the policy with fresh MFA in `/platform/ai`. Test with synthetic data only. Without credentials or an enabled policy, manual checkout remains available.
- **Voice pilot.** Enable the [voice protocol](../../storelyapi/docs/API_CONTRACT.md#live-voice-billing) in the isolated API and use Assist from checkout. The Android and browser clients detect a pause and apply clear additions to the open draft, then resume listening after the reply. Use the stop control before leaving checkout. Physical microphones and deployed proxy upgrades still need verification.
- **Trial flow.** The developer can choose one or two trials and a turn limit. Opening a bill is free. A proposal reserves a slot. Acknowledging at least one applied addition consumes it. Unmatched proposals with no applied edits release it. The same bill can continue once the daily allowance is spent. A help response uses a separate trial. Test both on separate synthetic accounts or configure two trials.
- **Billing example.** Seed a milk product sold by pack and rice sold by kg. Use “add 2 packs milk and 1 kg rice” in checkout. Review the draft and select unresolved products. For a separate addition use “डेढ़ किलो चावल” with an appropriate catalog entry. Each request is independent. Gemini receives no catalog or previous turn. Checkout remains responsible for posting.
- **Evidence.** [API integration tests](../../storelyapi/tests/test_ai_e2e.py) exercise real authentication and PostgreSQL, including concurrent phone/web use, denial after plan changes, replay and stop. Compare the [source fixture](../../storelyapi/tests/fixtures/ai/v1/F01.json) with [Android](../test/fixtures/ai/v1/F01.json) and [web](../../storelyweb/src/assist/F01.json). It covers the initial proposal and acknowledgement only. The remaining F01–F09 acceptance criteria below remain release gates.
- **Database rehearsal.** The SQL baseline includes `08_ai.sql`. A previously stamped 0001 database needs the new file applied explicitly by the owner in a transaction after backup and rehearsal. Fresh install and repeated application were checked on a disposable PostgreSQL instance. No shared environment was upgraded.
- **Before a real pilot.** Complete recovery across process restarts, session reconciliation on policy changes, retention, provider adapters, spend accounting, policy audit and rollback, authorization and fault tests. Qualify real model routes before exposing any merchant content. Voice is separately gated. Analytics and photo intake remain planned. Verify the whole checkout flow on a device and browser against the same test API before calling G2 complete.

## 1. Product boundary

One assistant can answer questions, show business insights, edit a live bill by voice or chat, and turn up to five photos into reviewed item or purchase drafts. Start with English, Hindi and mid-sentence Hinglish. Let users switch between typing, speech, barcode entry and taps without replacing the active bill.

- **Android** owns the current local draft and checkout. Use the full shop-scoped SQLite catalog, including records beyond free sync limits. Manual billing must survive disconnects and unavailable AI.
- **Web** operates on the cloud snapshot. Its editable draft lives in the existing composer. The server produces monetary previews and final totals. A live update means the draft on the current device changes during the conversation. Simultaneous cross-device editing is outside v1. Use the existing explicit draft handoff if eligible.
- **Storely API** authenticates, selects the plan, meters usage and contacts providers. A model can suggest a change or a read. It cannot commit a sale, confirm funds, post stock, share a document, issue credit, execute SQL or grant access. Final actions use existing reviewed domain paths with their own idempotency.
- **Developer console** manages Storely-wide AI policy and costs. A shop owner or shop admin never acquires platform authority by subscription. Do not expose raw keys, merchant content or private transcripts in the console.

### Feature matrix for the first rollout

| Surface | Free owner | Premium owner or admin | Premium staff |
|---|---|---|---|
| Android | Shared daily trials for supported tasks on the authorized phone | All enabled tasks within account budgets | Permitted help, product lookup and catalog billing only |
| Web | Typed read-only help, stock and permitted reports under the same daily limit, subject to the narrow API exception below | Chat, live voice billing, reports, item and purchase review | Same restricted field and billing rules as staff on Android |
| Platform AI | No access by shop role | No access by shop role | No access by shop role |

For Free web, propose only a narrowly validated read-only question POST. It can account for the trial but cannot mutate shop data. Keep it disabled until API tests prove the exception. No Free web checkout, business draft writes, scan uploads, handoffs or generic session POSTs. Deny suspended accounts and nonmembers using existing rules. Recheck revocation, device eligibility, role and plan on resume, reads and delivery. Staff never get cost, supplier or privileged analytics context. Developer endpoints require the existing platform grant and fresh MFA session separately.

### Providers and allowance

The [API model routing table](../../storelyapi/docs/API_CONTRACT.md#model-routing) specifies defaults and failure handling. The platform developer can change each task in **AI management → Model routing**. Review the preview before publishing. Model selection is shared by Android and web. Help and simple bills begin with Gemini 3.5 Flash-Lite. Complex bills begin with Helium. Analysis, scans and embedding search can be configured ahead of release and stay inactive until their handlers ship.

Confirm account capabilities, retention, rate limits, regional availability and measured cost before use. Direct Google Gemini API keys managed in AI Studio and OpenRouter keys remain separate backend secrets. Use isolated unpaid Google development credentials only for synthetic fixtures. Production uses approved commercial routes even for Storely Free. Singapore is the intended API and database deployment region, with no assumption about provider data residency.

**Free allowance.** Launch with one successful AI task per owner per calendar day, adjustable to two in the console. Reset at midnight Asia/Kolkata using server time, with no carryover. Share across features, shops, devices and eligible web reads. A bill session includes clarifications, corrections and input switches on one draft. A question includes its clarifications. One submitted scan batch of 1–5 photos counts once. Internal model calls, retries and local manual actions consume no extra trials. Bound duration, turns, pages, tokens, concurrent sessions and spend separately. Premium has independent configurable budgets. Do not hardcode illustrative workbook volumes as entitlements.

Reserve atomically before provider work. Count the first durably accepted draft edit, usable answer or delivered review as success. Release on genuine failure before a result. Do not refund undo, discard or reconnect after delivery. Reconcile lost acknowledgements by task ID. An in-flight task stays assigned to its start day across midnight. Show remaining allowance and exact reset time. Manual billing remains available when exhausted.

## 2. Shared contract v1

**Ownership.** This section is the proposed baseline for the first contract PR. The API agent owns the wire schemas. After agreement, executable HTTP definitions come from FastAPI OpenAPI, socket messages from a versioned discriminated union and published JSON Schema, and behavior from shared fixtures. Record any approved changes here and in the API contract before clients adopt them. Do not invent a separate protocol per client.

### Proposed merchant routes

Relative to `/v1/shops/{shop_id}/ai`. All identifiers are opaque. Never accept owner identity, privilege, price, provider or quota from a client as authoritative.

| Method and path | Input and result |
|---|---|
| GET `/access` | Contract version, enabled tasks and modes, role-filtered limits, remaining trials, reset timestamp and availability reason. No trial spent. |
| POST `/questions` | One read-only typed request with request key, intent, locale, prompt and optional clarification reference. Return task ID, answer or clarification, evidence and allowance. Only proposed Free web POST exception. |
| POST `/sessions` | Request key, task, locale, mode, optional cart reference and revision. Return session ID, task ID, expiry, policy version, limits and allowance. Opening an idle session alone costs no trial. |
| POST `/sessions/{id}/turns` | Typed input or choice, turn ID, current revision and minimal context. Return ordered events for the same editor used by speech. |
| POST `/sessions/{id}/events` | Client acknowledgements, safe local resolutions and revision updates, or explicit end/cancel. Idempotent by event ID. |
| POST `/sessions/{id}/ticket` and WS `/live` | One-use, short-lived stream grant. Authenticate the first frame before media. No tokens in URLs. Separate from the mobile sync socket. |
| POST `/scans` | Request key, item or purchase mode and ordered manifest. Return batch ID and expiring scoped uploads. No stock changes. |
| POST `/scans/{id}/submit` | Verify hashes and page count, reserve one trial and enqueue. Return 202 with a task ID. A duplicate returns the same task. |
| GET `/tasks/{id}` and POST `/tasks/{id}/cancel` | Scoped recovery, job state, latest sequence, result or failure, settlement and remaining allowance. Guard all reads. Free web uses GET only for its own question recovery. |

Use the current authenticated clients, device rules, HTTPS and bounded requests. A read-only cloud question can complete via one HTTP response. Android requests needing local evidence can use a session with typed events. Do not open a long-running database transaction for voice, document work or model latency.

### Required records and event semantics

| Record | Minimum contract and invariant |
|---|---|
| Access | `contract_version`, `features`, `modes`, `limits`, `remaining`, `reserved`, `reset_at`, `reason`. Remaining is spendable now. Use explicit unlimited/not-applicable semantics for Premium. UTC timestamps with offsets, render the reset in IST. |
| Task | Stable `task_id`, `request_key`, kind, lifecycle state, `trial_state`, `expires_at`. Separate trial states none, reserved, consumed, released from job state. Reusing the same key and body returns the original outcome. Changed body conflicts. |
| Event | `v`, `type`, `event_id`, `session_id`, `task_id`, `turn_id`, `seq`, optional `cart_id`, `base_revision`, typed payload. Sequence server events per session. Drop repeats, reconcile a gap, discard events for a different scope. Audio frames have a distinct negotiated format. |
| Draft proposal | Stable Storely-issued `op_id` per edit, operation type, line handle or raw mention, quantity as a decimal string, unit, pack and optional candidate handle. Allow set customer, add, set quantity, increment, remove, undo, choose, propose payment method and review. No direct payment or posting operation. |
| Resolution and acknowledgement | Per-operation applied, needs choice, unavailable, invalid or stale, plus committed revision and safe display summary. Opaque choices expire with the turn or draft. Bind to the selected shop and actor. Only applied rows affect totals. |
| Evidence | Allowlisted metric, date range, timezone, source (device or cloud), as-of time, coverage, value, unit and drill-down target. A model may explain authorized facts. The report engine owns all numbers. |
| Scan | Batch, stable page IDs, groups, document identity, extracted raw and normalized values, evidence page/region when available, line IDs, product candidates, warnings, nullable fields and state. Preserve leading zeros and keep receipt date distinct from invoice date. |

Event vocabulary to freeze at contract review: `session.ready`, `input.partial`, `draft.proposed`, `choice.required`, `draft.ack`, `report.requested`, `report.result`, `answer.ready`, `audio.interrupted`, `allowance.changed`, `task.error`, `session.closed`. The first contract PR must specify sender, payload, expiry, retry and ordering for every variant. Never apply partial JSON or transcript text. Use one serialized editor per cart across voice, chat, touch and barcode. Recheck revision on receipt. If stale, refresh or ask rather than silently rebase a quantity change.

**Errors.** Use the existing `error.code` and `error.message` envelope, with a safe correlation ID. Preserve authentication, membership, plan and device errors. Agree on these proposed codes before client work. A 403 never triggers a provider fallback.

| Proposed response | Both clients |
|---|---|
| 409 `ai_stale_revision` or `ai_key_conflict` | Retain current edits. Fetch the current state and reconcile the original operation before retrying. Never invent a new sale ID. |
| 422 `ai_invalid_task` | Keep user input editable and highlight the invalid field. Do not dispatch to another model. |
| 429 `ai_daily_limit` | Show remaining count and `reset_at`. Allow ordinary checkout and continued work within an already authorized task. |
| 429 `ai_throttled` or 503 `ai_unavailable` | Respect retry delay. Offer manual continuation and reconcile an uncertain task before starting new work. |

### Worked handoff for F01

| Order | Sender and event | State observed by the other side |
|---|---|---|
| 1 | Client starts a bill on cart C at revision 7 | API opens session S under task T. The first model request reserves one slot. |
| 2 | Server sends a draft proposal for two milk packs and one kilo of rice | The client accepts the milk once and keeps rice unresolved. Its acknowledgement references the two operation IDs, revision 8 and the choice handles. The trial settles once. |
| 3 | Merchant types “regular, डेढ़ किलो” within S | Resolve the chosen rice item at 1.5 kg. Save revision 9. Web waits for the matching monetary preview. |
| 4 | Merchant taps milk down to one | Persist revision 10 and send the new revision to S. A delayed edit based on 9 cannot overwrite it. |
| 5 | Connection drops before the final acknowledgement | Reconnect by task ID and acknowledged sequence. Return the stored outcome for identical operations. A different payload under the same ID conflicts. The trial balance stays unchanged. |

Revisions here illustrate ordering. Each client can map its native revision to an opaque cart version. Never share a SQLite row ID with web or assume equal revision numbering across clients. For HTTP and socket conformance, include language, actor role, initial cart, input order, expected per-operation outcomes, final cart, money strings and trial state in each synthetic fixture.

### Proposed developer contract

Use `/v1/platform/ai` outside shop routes. GET `/overview`, `/providers`, `/policy`, `/usage`, `/audit` and POST `/policy/validate`, `/policy/publish`, `/policy/rollback`, `/providers/{id}/probe`, `/stop`. Validate returns a dry-run diff and affected plan/task combinations. Mutations carry request key, expected version and reason. Return a new version and redacted audit reference. Version conflicts return 409. Probes use synthetic data and an explicit cost cap. The browser sees credential aliases, readiness and rotation dates only. No arbitrary URLs or raw-key retrieval. Revalidate platform access on every request.

## 3. Parallel delivery and ownership

| Gate | API agent | Android agent | Web agent | Evidence to advance |
|---|---|---|---|---|
| G0 · Review | A0 define schemas, event fixtures, privacy and role matrix | D0 map local state, sample catalogs, permission tests | W0 map developer gate, browser policy and checkout locks | Three owners agree on sample journeys, request shapes and unknown-state behavior. No provider calls. |
| G1 · Foundations | A1 authorization, metering and Gemini text provider. A2 minimum administration | D1 build resolver and cart editor tests against fixtures | W1 merchant shell, W2 developer screens against fixtures | Generated contracts match. Denial, double-reservation, stop switch and stale-policy tests pass. |
| G2 · First vertical slice | A3 typed billing, lookups, acknowledgements | D2 typed edits, persisted draft and checkout | W3 server preview, review, retry and locks | Same fixture produces the same bill on each supported channel. Only a user action can save. |
| G3 · Independent capabilities | A4 voice, A5 reports and A6 scans behind separate flags | D3 voice, D4 questions, D5 intake | W4 browser voice, W5 questions, W6 intake | Release each feature independently after its own gates. Scanning awaits receipt identity and duplicate safeguards. |
| G4 · Pilot | A7 provider qualification, recovery, budget and enforcement | D6 device evidence, accessibility and sync | W7 merchant and platform browser evidence | Staging with synthetic data first. Then opted-in adult owners on approved routes. Expand to staff only after field isolation tests. |

Within one repo, the named repo agent owns shared files. Independent modules can proceed concurrently after the interface freeze. Keep one writer for API router registration and SQL baseline, one for Flutter checkout/localizations, one for web routing, generated types and shared clients. In web, merchant and developer views can be separate work packages under that owner. Do not start three unrelated billing editors.

### Contract handoff and merge order

1. Work in the three existing isolated `ai` checkouts after checking branch and local changes. Preserve in-progress work. Scope implementation branches and commits to one repo. Agree on G0 before any implementation. No deployment or real shop fixtures are implied by this plan.
2. API owns the contract PR and a proposed `tests/fixtures/ai/v1/` set with manifest, machine-readable event schema, input events, expected states, errors and redacted results. Include non-HTTP message types explicitly in the schema export. No live vendor credentials in fixtures. Both clients can start local UI, resolver, reducer and fixture tests while HTTP handlers are pending.
3. **One integration writer.** API's `make openapi` writes into the sibling web checkout. At a coordinated handoff the web agent runs it from the API directory against the agreed local build, inspects the diff, then runs `make api-types` and `make api-types-check` in web. Only web commits its generated files. API agent supplies the API revision and fixture manifest. Android consumes versioned test copies and verifies digest/contract parity. Do not hand-edit generated web types. Verify sibling paths for worktrees first.
4. Merge backward-compatible API and schema with flags off, then web developer controls, then merchant web and Android clients independently. Old servers or clients must still bill manually. One coordinator schedules shared Docker resets, integration fixtures, schema exports and device tests. Repo agents can run isolated unit suites simultaneously.
5. Publish a release record with three revisions, fixture version, contract diff, successful tests, remaining risks, approved providers, usage ceilings, owner cohort and rollback owner. Disable a task, channel or provider without a client release. Drain active work, preserve drafts, reconcile reservations and revert policy by publishing a new version. Never reverse posted transactions as part of an AI rollback.

### Shared acceptance fixtures

| ID | Scenario | Required outcome |
|---|---|---|
| F01 | Ramesh, two milks at ₹30 each and ambiguous rice. Choose regular at ₹55/kg, say “डेढ़ किलो”, tap milk down to one. No tax or rounding in this fixture. | Draft totals ₹60, ₹142.50, ₹112.50. Ambiguity stays pending. One task across speech, text and touch. “UPI” cannot mark received. |
| F02 | Replay a turn, edit manually while a reply is delayed, disconnect after persistence and lose a final response | No duplicate lines, overwrites, charges, invoices or stock movements. Reopen the correct draft. |
| F03 | Product 101 and bill 501 exist only on the phone | Android can use local records. Web identifies cloud-only coverage. No adding cloud and phone totals together. |
| F04 | Free Android bill races a Free web question for the last trial. Repeat at 23:59 and 00:00 IST with limits one and two. | One winner for one slot. Failure before result releases it. Acknowledged work stays charged to the start day. No carryover. |
| F05 | Staff asks for margin, a shop admin visits the AI console, a role changes mid-session, a second shop guesses a task ID | Server denies each unauthorized action without exposing data. Clear cached content immediately. |
| F06 | Five photos include a repeat, multiple invoices and a product label. Device B submits a second photo of the same invoice. | Correct page accounting, no silent line loss, no stock on extraction, duplicate review or atomic prevention before posting. |
| F07 | Owner asks about sales versus collections, returns or missing costs | Match canonical report fixtures and show range, source and coverage. Unsupported claims withheld. |
| F08 | Invalid model route, stale publish, global stop, provider timeout or budget exhaustion | Fail safely, retain redacted audit history, permit manual work. No production fallback to test keys. |
| F09 | Old client/server, microphone refused, two browser tabs, screen lock or shop switch | No orphaned microphone, leaked task or new post. Keyboard and existing checkout still work. |

### Ready-to-use agent briefs for a later implementation request

- **API:** Read this plan and the API plan. Own A0–A7. Deliver the contract and fixtures first. Publish the API revision and handoff instructions. Leave both client repos untouched.
- **Android:** Read this plan and the Android plan. Own D0–D6. Start local resolver and draft tests while A0 is reviewed. Use agreed fixtures and preserve the existing checkout and sync.
- **Web:** Read this plan and the web plan. Own W0–W7, both merchant AI and developer management. Coordinate generated-client updates. Keep platform controls entirely separate from merchant permissions.

Each handoff should state completed IDs, changed interfaces, fixture revision, tests run, any blockers and what the other agents can pick up. Bring contract conflicts to the lead before changing behavior in only one client.
