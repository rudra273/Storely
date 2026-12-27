# Storely AI upgrade: one standard for every agent

Started 23 Dec 2026. **Steps 1 to 3 are built and live on the server and website; the app ships them in 1.1.0** (see Build order).

Storely AI works today. This plan gives its agents one shared structure, designed
step by step. Each decision is added here as it is made.

## 1. Decided

### Agents

| Agent | Job | Code name | Status |
|---|---|---|---|
| **Storely Analyst** | Answers shop questions and drafts bills | `analyst` | Works today as "chat" |
| **Storely Biller** | Adds items to a bill, fast | `biller` | Works today as "voice billing" |
| **Storely Stocker** | Reads supplier bills, item lists and files into a draft | `stocker` | Built on the server and Android, 24 Dec 2026. Not released |
| **Storely Accountant** | Accounting help | `accountant` | Future, not part of this upgrade |

- Agents are named after their job, in plain modern English, under the Storely AI brand.
- Voice and text are ways to talk to an agent. They are never an agent or its name.
- Do not use "CA" in an app name: it is a protected title in India.
- Trademarks are not checked yet. Check before the names appear on the Play Store.

### Code names

- Use `analyst` and `biller` in agent definitions, logs, usage counts and new files,
  for example `agent=biller tool=propose_bill`.
- Keep live API paths (`/ai/chat`), database tables and saved model settings as they are.
- Rename old `assist` names only when that file is being worked on.

### Tools per agent

Each tool is defined once, on the server. Each agent gets only the tools it needs.

| Tool | Analyst | Biller | Staff can use |
|---|---|---|---|
| `propose_bill` | Yes | Yes | Yes |
| `correct_bill_item` (new) | No | Yes | Yes |
| `set_bill_customer` (new) | No | Yes | Yes |
| `search_products` | Yes | Not now | Yes |
| `low_stock` | Yes | No | Yes |
| `inventory_overview` | Yes | No | No |
| `sales_summary` | Yes | No | No |
| `sales_by_day` | Yes | No | No |
| `top_items` | Yes | No | No |
| `profit_summary` | Yes | No | No |
| `list_bills` | Yes | No | No |
| `customer_dues` | Yes | No | No |
| `customer_activity` | Yes | No | No |
| `supplier_dues` | Yes | No | No |
| `purchases_summary` | Yes | No | No |

- `propose_bill` replaces Biller's own `suggest_items` tool. Both already take a
  customer name and the same item details (name, quantity, unit, other spellings).
- `set_bill_customer` takes a name said without an item, at any point of the bill.
- Biller has only these three tools so it stays fast. The phone already matches the products.
- `correct_bill_item` sets a new quantity or removes one item. The phone gives each voice
  item a short ID and the tool must name it, so it can only touch items from this session.
  If it is not clear which item is meant, nothing changes and the user is asked on screen.
- Analyst does not need it: its draft is replaced by calling `propose_bill` again.
- A tool runs only if the agent has it **and** the user's role allows it.
- Biller does not wait for the phone's matches before Gemini replies, as today.
  Unclear items go to the user to choose: a list on the bill in Biller, and the
  "Which one?" popup in Analyst.

### Models and mic

| Agent | Where | Input | Model type |
|---|---|---|---|
| Biller | New Bill | Live voice | Gemini **Live** model |
| Analyst | Storely AI chat | Typing, or the mic | **Normal** model such as Flash, not Live |

- The screen decides the agent. The chat mic belongs to Analyst and no longer opens Biller.
- The chat mic is only another way to enter a question. After that it is handled exactly
  like a typed one: same model, tools and daily question limit.

- The chat mic uses **Android's speech recognition**. The words appear in the message box
  and the user can correct them before sending. Nothing is sent to Analyst until then.
- Quality varies by phone, so test Hindi and Hinglish on real phones before release.
- If a phone has no speech recognition, hide the mic. Typing always works.
- Android's speech service may process the audio online. Check this and cover it in the
  in-app AI notice and the Privacy Policy before release.

### One shared core on the server

Both agents run through the same server code. It is not a third agent, and users never see it.

| The core does this for every agent | Each agent defines only |
|---|---|
| Login, shop membership and role | Instructions |
| Daily limits | Model and backup model |
| Reading the agent's definition | Its tools, from the shared list |
| Checking every tool call | Input type: text or live audio |
| Switching to the backup model | Which daily limit it uses: questions or voice minutes |
| Counting usage | |

- The connection to Gemini stays separate: Live streaming for Biller, normal requests for
  Analyst.
- Login, roles and daily limits are already shared today. Tool checks and agent
  definitions are not. This finishes the shared part; it is not a rebuild.
- A new agent, such as Accountant, is a new definition plus any new tools it needs.

### One tool runner on Android

- One piece of code runs every tool for both agents, on the phone's SQLite and item matching.
- Only the display differs: Analyst shows a draft card, Biller adds to the open bill.
- Retest voice billing on a real phone after Biller moves to it.

```
     Storely Analyst        Storely Biller
             └───────┬───────────┘
        Shared agent core (server)
                     │
        One shared tool list (server)
                     │
        One tool runner (Android)
```

### What Biller must do (user, 23 Dec 2026)

- Be faster and more accurate than today.
- Keep listening while it works. "2 kilo aloo", then quickly "2 kilo namak": the second
  item must not wait for the first to finish.
- The mic never pauses while an item is being found, added or chosen.
- **Unclear items go in a list on the bill**, not a popup. The user taps to choose when
  ready. The bill shows how many need a choice and reminds the user before checkout.
  An unclear item is never guessed and never counted in the total.
- **One item fits (trial in the debug app, 26 Dec 2026):** when only one item in the shop has
  every word that was said ("Maggi" for "Maggi Noodles 70g"), it goes on the bill marked
  "Check", with Change and a tick. Several fits are never guessed; they show as buttons. The
  phone remembers choices per shop, softly: an earlier choice is only offered first when several
  items fit, and a size that is said always wins. Phone only: the website still asks.
- **Name of a spoken item:** `mention` is raw speech and is never trusted as the item's name, as
  the model has sent only the quantity there. The phone shows, prefills and remembers the first of
  `names`. An earlier choice skips Check only when it is the one item that fits what was said now, in a
  unit accepted before ("packet" for an item sold by the piece is asked once).
- **Biller can add and correct.** "Nahi, 3 kilo" or "namak hata do" changes or removes an
  item it added by voice in this session. Every change shows on screen with Undo.
- Items added by hand, prices, discounts and payment stay touch only.
- **The daily limit counts minutes of open mic**, not spoken turns. The user is warned
  before it ends, and the mic turns off by itself after a period of silence. Items already
  added stay on the bill. Set the numbers after the model test, from the real cost per bill.
- **GPT-Live 1.2 will be offered to some paid users.** Gemini Live serves everyone else.
  Which paid users, and at what limit, is still open.
- Test only two models: **Gemini Live 1** (`gemini-live-1`) and **GPT-Live 1.2**
  (`gpt-live-1.2`).

### Memory and checkpoints

**Rule (phone only, 23 Dec 2026): the phone keeps the content. The server keeps only the control data.**

| | Analyst | Biller |
|---|---|---|
| **Context** (what the model sees now) | The chat history, sent with each request | Held by the live model while the connection is open |
| **Checkpoint** (what we resume from) | Chat history on the phone, saved after each answer | The bill draft in the phone's SQLite, saved after each item |
| **Long-term memory** | None at first | None at first; see section 2 |

**Today**

- Analyst: the phone keeps the chats in secure storage, with model history for the latest 10.
  History is capped at 60 steps and 96 KB; the oldest turns are dropped first. The server
  also stores each chat's latest reply with its full history, so a lost reply can be resent.
- Biller: every spoken turn starts with no memory. The server stores the proposed items.

**Server keeps, for both agents:** IDs, agent, status, step number, tool names waiting for a
result, a hash of the history (to detect changes), limits and usage counts. **It does not keep**
questions, answers, history, tool results, item names, transcripts or audio.

- **Lost reply:** the phone resends the same step and the server asks the model again, without
  counting another question. This is safe because no tool saves anything.
- Content already stored is cleared once, by a migration. After that there is nothing to
  clean up.

**Biller during a live session**

- After each change the phone sends a short text note: item IDs, names, quantities and which
  are unclear. The model then knows what is on the bill, including edits made by hand.
  Gemini: `client_content` with `turn_complete` false. GPT-Live: the current
  bill goes into the instructions of its second model, which is the one that calls the tools.
- **If the connection drops:** open a new session and start it with the current bill as text.
  Do not use the provider's resume feature: Google keeps session content for up to 24 hours
  when it is on, and GPT-Live's docs describe no resume after a drop.
- Speech during a drop may be lost. Show that the mic is reconnecting; never replay audio.
- The unclear list and voice item IDs are saved with the draft, so closing the app loses
  nothing. This needs an additive SQLite migration.
- Provider limits: Gemini Live 1 closes audio sessions at 15 minutes unless context compression
  is on, connections at about 60 minutes, and after 120 seconds without input. GPT-Live
  summarises older conversation by itself. Neither matters if the bill is the checkpoint.

**Trade-off:** chats do not follow the user to another phone or the web, and are lost if the
app is removed.

### Biller: listen and work at the same time

Approved 23 Dec 2026, subject to the model test below.

**Today it takes turns.** The phone waits for 1.2 seconds of silence, then switches the mic
off. Gemini Live finds the items, the phone matches and adds them (waiting on the "Which
one?" popup if needed), confirms to the server, and only then listens again. Anything said
in between is lost. Each turn opens a new Gemini connection, and the server allows one turn
at a time.

**New design: three jobs that run side by side.**

1. **Listen:** the mic and one Gemini Live connection stay open for the whole bill.
2. **Understand:** Gemini calls `propose_bill` for each item as it hears it, without
   waiting for the earlier result.
3. **Add:** the phone matches items in parallel but writes them to the bill one by one, in
   spoken order, so totals and stock stay correct.

- Confirm with the item appearing and a short sound, not speech, so the mic does not hear
  the app talking. The speaker button on New Bill is removed.
- Each item has its own ID, so a retry or reconnect never adds it twice.

**Does new speech cancel an item?** Google says calls declared `NON_BLOCKING` are never
cancelled by an interruption on `gemini-live-1`. Today's code declares `BLOCKING`, which can
be. Confirm with real overlapping speech. Fallback: keep the mic open and send each phrase
on its own connection, several at once.

**Must change with it:** the voice limit, which counts turns today; the server's
one-turn-at-a-time rule; and the 30-second turn and five-minute connection limits.

### Biller: which live model

Official docs read 23 Dec 2026. Prices are for listening or connection time, in USD.

| Model | Keeps hearing while tools run | Price per minute | Fit |
|---|---|---|---|
| `gemini-live-1` | Yes, `NON_BLOCKING` by default | 0.005 in, 0.018 when it speaks | **Test.** For everyone else. Released 16 Dec 2026. Google's recommended Live model; better multi-step tool use than Gemini 4 Live |
| `gemini-4-live` | Yes | Same | Not tested. Released 2 Dec 2026. First audio over 3 times faster than 3.8 Live |
| `gemini-3.8-live` | Yes | Same | Code default today, now "previous generation". Released 15 Sep 2026. Not tested; to be replaced |
| `gemini-live-duplex-1` | Yes, full duplex | 0.09 | No: best in English, and Google says not to use it for always-on listening |
| `gpt-live-1.2` | Yes, full duplex; tools go through a second model | 0.05, plus the second model | **Test.** For some paid users. About 10 times the listening price |
| `gpt-realtime-2.1`, `-mini` | Not stated in the pages read | Priced by tokens | Not shortlisted |

- Gemini's price can rise on long bills, because earlier audio may be billed again.
- Google lists Hindi for the Gemini models except Duplex, which is tuned for English. No
  official page read gives Hinglish accuracy for any model. Our own test decides.
- GPT-Live needs a second API key, a second connection type and a privacy notice change.
  Both providers must use the same `propose_bill` tool, limits and tool runner.

**Test:** the same recordings on `gemini-live-1` and `gpt-live-1.2`: Hindi, Hinglish and
English; quick back-to-back items; corrections; shop noise and other people talking.
Measure correct items, missed items, wrong items, time from speech to item, and cost per bill.

**Ready, not run yet (24 Dec 2026):** `scripts/live_model_test/` on `ai-biller-live` (storelyapi) has 44
sentences, a recording page and the test. Its README has the steps. Decided 24 Dec 2026: grams are
written in kg ("200 gram" is 0.2 kg) and a dozen as 12 pieces. Contract section 6.3 has the rule.

### Analyst: which normal model

Decided 23 Dec 2026. Official docs read the same day. USD per 1M tokens.

| Plan | Model | Input / output |
|---|---|---|
| **Free** | Gemini 3.5 Flash-Lite (`gemini-3.5-flash-lite`) | 0.30 / 2.50 |
| **Premium** | GPT-6 Luna (`gpt-6-luna`) | 0.10 / 0.50 |

- Luna is the newest Luna model and costs less than Flash-Lite. OpenAI's own GPT-Live 1.2
  example also uses it as the second model that handles tools.
- Send OpenAI requests with `store: false`. OpenAI may still keep abuse-monitoring logs for up
  to 30 days. Name both providers in the AI notice and the Privacy Policy.
- Each agent's definition sets its thinking level. Luna thinks at `medium` by default; start
  with `none` or `low` for speed.
- `gemini-helium` and `gemini-4-hydrogen` are no longer the defaults. They think at `high`
  unless told otherwise and our chat request sets no level, which likely caused the timeouts.
- Before release, test both with real shop questions in Hindi, Hinglish and English: right
  tool, right dates, right answer, time.

### Two providers for Analyst

- **Backup both ways:** Luna backs up Flash-Lite and Flash-Lite backs up Luna, so one provider
  being down does not stop Analyst. A backup call never costs the user another question.
- **Our own history format:** today the phone stores Gemini's message steps as they are. Store
  a neutral format instead (question, tool call, tool result, answer) and convert it for each
  provider, so a chat can switch model, for example on upgrade to Premium.
- Provider-only data, such as Gemini's thought signatures, is used within one question only and
  is never sent to the other provider.
- **One small adapter per provider** inside the shared core. Roles, limits, tools and checks
  stay the same for both.
- Because of the backup, a Free question can reach OpenAI and a Premium one can reach Google.
  The AI notice must name both for everyone.

### Android and web together

Decided 23 Dec 2026: this upgrade covers both. The agents, tool list, limits and models are the
same. Only the place where tools run differs.

| | Android | Web |
|---|---|---|
| Analyst's tools run on | The phone's SQLite | The API, on the cloud database, reusing its existing reports |
| Biller adds items to | The bill draft on the phone | The open bill in the browser |
| Records covered | Everything on the phone | Synced records only (Free: 100 items, 500 bills) |

- The web says its answers cover synced records only.
- Both tool runners must pass the same shared test cases: same data in, same figures out.
- Free web stays read-only: Analyst may answer questions there, but not draft bills.

### Parallel work

Independent parts are built at the same time, in separate sessions or subagents.

## 2. Proposed, not decided

### Web chat memory

The server keeps no chat content, so a web chat lives only in the open browser tab and is gone
when it closes. This is the safest choice on shared shop computers.

### Build order

**Step 1, first and alone: the shared contract.** Approved 23 Dec 2026:
[shared contract v3](ai-contract/README.md). Tool list, neutral history format, Analyst and
Biller messages, shared test cases. Every other part depends on it.
The model test can run at the same time, because it uses no app code. It needs an OpenAI key,
which the user adds to the server settings.

**Step 2, in parallel after step 1:**

| Part | Repository | Work |
|---|---|---|
| A. Core and Analyst | storelyapi | Shared core, Gemini and OpenAI adapters, server keeps no content, migration |
| B. Server tools | storelyapi | Web's tool runner on the cloud database |
| C. Android | Storely | One tool runner, Analyst mic, Biller screen, list of unclear items, Undo |
| D. Web | storelyweb | Analyst chat, Biller on the bill page |

**Step 3, after A:** E. Live Biller on the server (storelyapi): always-open session, both live
models, minute limit. C and D build their Biller against test messages from step 1 until it is
ready.

**Status, 24 Dec 2026:** steps 1 to 3 are built. Not tested with real models yet. The website
refuses out-of-stock items by voice, every branch holds the current contract copy, and
`/platform/ai` has the three daily seconds limits.

**Step 4, one session:** join everything, run the security check, test on a real phone and
browser, then release.

**Step 4 status, 24 Dec 2026:** all parts are merged into local `dev` in the three
repositories, not pushed. The security check
of all three is done, on the code only. Two problems were found and fixed: a used Biller ticket could
be renewed, so two connections could share one time count; and Android's error log could hold a few
spoken words. Still to do: the model test, the phone and browser test, release.

- One session per set of files. A, B and E share storelyapi, so each gets its own worktree and
  branch. Only A adds the API migration.
- Old API messages keep working until the web and apps have moved to the new ones.
- Nothing merges to `main` or deploys without the user.


### Learned item choices (later step)

When the user keeps choosing Amul for "milk", remember it on
the phone. The tool runner uses it, not the model. The user can see and clear it.

### Storely Stocker: photo and file import

Approved and built 24 Dec 2026 on the server and Android, tested only with made-up bills, lists and files.
It still needs the test with real ones. The website is last.

**One entry in both places: "Add using AI"**, with the Storely AI mark. It opens: take a photo, choose
photos, Excel or CSV file. The normal import stays, without AI.

| | New Purchase | Items (menu and Item settings) |
|---|---|---|
| Photo | Supplier bill | Printed or handwritten item list or price list |
| File | Supplier's bill file | Any item list, such as one from Tally |
| Result | Fills the purchase draft | Adds the items the owner approves |

Stock from a photo of a list is added only when a quantity is written and the owner turns it on. A file adds
its quantities after the owner confirms, as the normal import does.

**Shared rules**

- Stocker is its own agent, separate from Analyst and Biller, with its own instructions, limit and
  usage count. It has no chat and no tools: one request, one fixed answer. It
  uses the shared core for login, role, limits, backup model and usage counts.
- AI only reads. Our code does the maths, matching and checks. The owner reviews and saves.
- Nothing changes stock, dues or items before the owner saves. A bill is never assumed paid.
- A photo of a product or its label never adds stock.
- The shop's saved items, customers and past prices are never sent to the model. A file's first 15 rows
  are, after consent.
- Text in a photo or file is data, never an instruction.
- Owner and admins only, the same as purchases on the server today.
- Both need internet. Typing a purchase, and choosing columns by hand, work without it.

#### 1. Supplier bill photo to purchase draft

1. On New Purchase the owner taps **Add using AI** and takes or picks 1 to 5 photos of one bill.
2. The phone shrinks the photos and sends them. The server passes them to the model and keeps
   no photo and no bill content.
3. The model returns what is printed, as text. A value it cannot read is empty and marked
   unclear, never guessed.
4. The phone checks the answer, matches items and fills the open purchase draft.
5. The owner fixes the marked fields and saves as usual.

| Read from the bill | Fields |
|---|---|
| Bill | Supplier name and GSTIN, bill number, date, charges, discount, round-off, printed total |
| Each line | Name, quantity, free quantity, pack, rate, discount, GST %, HSN, MRP, batch, expiry, line amount |

The purchase draft already holds these, except the GSTIN and line amount, which are used only for
matching and checking.

**Checks by our code**

- Quantity × rate, less discount, must match the printed line amount.
- All lines, GST, charges and round-off must match the printed total.
- Whether rates include GST is taken from which way the totals agree. If neither does, ask.
- The GST rate must be a real one, the GSTIN valid, and the date not in the future.
- A failed check marks the field unclear. The draft already blocks saving until it is checked.
- Looking at one marked bill detail clears only that mark (built).

**Matching items**

| Case | What happens |
|---|---|
| Same barcode, item code or exact name | Matched |
| A name this supplier used before | Matched from memory (already built) |
| Similar names | The owner chooses from a list |
| Nothing similar | "Create new item", filled from the bill. The owner sets the selling price |

If the matched item uses another unit, the owner confirms the pack size.

**Same bill twice:** the existing check on supplier and bill number runs before saving. A second
photo of the same bill is a different file, so file keys alone cannot catch it. If the bill has
no number, warn when supplier, date and total are the same. A phone that has not synced still
finds a repeat from another phone late ([backlog](../plan.md), Purchases).

**Work needed**

| Part | Work |
|---|---|
| Contract | Answer shape and made-up test bills, copied to all three repositories |
| Server | A bill-reading route, photo input for the model connection, larger body allowed on that route, and a daily bill count (new migration) |
| Phone | Up to 5 shrunk photos, the checks, matching and draft filling |
| Privacy Policy | Say that bill photos go to our server and the AI provider |

#### 2. Any Excel or CSV file

Covers both existing imports: supplier bills in New Purchase, and item lists with opening stock.

1. Today's heading rules run first. If they find every needed column, AI is not used.
2. Otherwise AI gets the first 15 rows and returns only the heading row and what each column means.
3. The owner always sees the column choices with sample rows, and can change any of them.
4. Our code reads every row. AI never rewrites a value.
5. The phone remembers the choices for files with the same headings, so AI is not needed again.

Also fix, without AI:

- An item list may leave out quantity (stock 0) and purchase price (left blank).
- Accept Indian dates such as 24/12/2026 and 12/27 for expiry.
- Accept common Hindi headings.
- Read the unit in a quantity such as "40 Pcs". Ask before an item list changes an item's unit.
- Old `.xls` stays unsupported; the message already says to save it as `.xlsx`.

There is no separate Tally import. Build one only if real Tally exports fail here.

#### Testing before release

- Real bills: 10 to 15 photos from the user, private details covered, kept out of git. Include
  handwritten, Hindi, long and blurred ones.
- Run the same bills through Gemini 3.5 Flash-Lite and GPT-6 Luna, after checking that each
  accepts photos. Compare correct lines, cost and time, then choose the main and backup model.
- **Must pass:** no wrong quantity, rate or total reaches the draft without being marked unclear.
- Files: 1 or 2 real Tally or Excel exports, plus made-up ones with odd headings.

#### Build order

1. Contract and made-up test bills.
2. Server bill reading.
3. Phone photo import, then the real-bill test on the user's phone.
4. File column matching on the server and phone.
5. Website: both features on the purchase page.

#### Decided by the user, 24 Dec 2026

| Question | Decision |
|---|---|
| Daily limit, shared by photos and files | Free 1, Premium 20 reads. Confirm after the test shows the real cost |
| Keep the photo with the purchase? | Not now. It is a separate item in the backlog |
| Photo button in Analyst chat | Send the owner to New Purchase instead of only showing the text |

#### Later

PDF bills, shelf or packet photos, and suggested selling prices.

## 3. Still to design

- **Biller's backup model** when Gemini Live 1 is busy or down. Decide after the test.
- **Unused settings:** the "scans" and "search" model routes are not used by any code.
  Use them or remove them. Bill photos would use an agent-style definition, not "scans".
- **Old typed help and bill entry on the web** (`/questions`, `/sessions/{id}/turns`): remove once
  Analyst and Biller replace them.

## 4. Rules that stay

- An agent never saves a bill or changes stock, money or records. The user saves at
  checkout.
- The phone's SQLite is the source of shop data on Android.
- The Gemini key stays on the server.
- Database changes are new migrations only. Released ones are never edited.
- Play builds keep AI off unless built with `STORELY_AI=true`.

How chat works today: [AI chat contract](AI_CHAT_CONTRACT.md).
