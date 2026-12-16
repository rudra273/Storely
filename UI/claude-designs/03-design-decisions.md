# 03 · Design decisions and reasoning

Each decision names the problem it solves (see `01-analysis.md`) and the
trade-off accepted.

---

### D1. Yellow becomes the hero surface; navy retires to "ink"
**Problem:** The dark navy hero makes Storely look like any fintech app; yellow
is a 56 dp circle. **Decision:** Today's sales sits on a solid Storely-yellow
summary card with ink text and a white inset panel for money received (an
earlier ticket-notch version was dropped after review: Storely is not a
ticket app). Ink (`#16171B`) replaces navy for text and dark
buttons. **Why:** The most-looked-at number on the most-opened screen now
carries the brand. Yellow with near-black text has ~13:1 contrast, so it is
also the most legible pair in the system. **Trade-off:** Yellow surfaces must
stay rare (one per screen) or they lose meaning and tire the eye.

### D2. "New Bill" is a labelled yellow pill inside the nav, not a QR circle
**Problem:** QR means scan/pay in India; no label. **Decision:** Receipt-plus
icon, "New Bill" label, pill shape that stays within the 80 dp bar. Long-press
gives *Scan barcode / Speak a bill / Quick amount*. **Why:** Discoverable for
first-time users, fast for experts (long-press), and does not overlap list
content. **Trade-off:** Slightly less dramatic than a floating circle.

### D3. Billing is a focused mode, and drafts are never lost
**Problem:** Billing is a task, not a place, but it must be one tap away.
**Decision:** Tapping New Bill opens a full-screen mode with the nav hidden.
Back/close saves the draft automatically; a dot on New Bill shows a waiting
draft. **Why:** Removes the "discard changes?" dialog, which interrupts a
counter conversation, and prevents lost bills when the phone rings.
**Trade-off:** Drafts need a visible home (shown at the top of Bills history).

### D4. Frequent items fill the empty bill
**Problem:** The empty create-bill screen wastes the moment the owner needs
the most help. **Decision:** A 3-column grid of the 9 most-billed items; tap
adds 1, tap again adds another, a badge shows the count. **Why:** In a kirana,
~20 items make most bills. Tapping beats typing. **Trade-off:** The grid is
personal and must be learnt from history; new shops see "Add your first items".

### D5. Money direction colours
**Problem:** Only "Paid" had a colour. **Decision:** Green = in/paid, coral =
they owe you, blue = you owe them, orange = stock risk/partial. Always with an
arrow or a word. **Why:** Owners scan for "who owes me" more than anything
else; colour lets them find it in a list in under a second. Coral instead of
pure red keeps the screen from feeling alarming. **Trade-off:** Four semantic
hues to maintain; documented in the profile.

### D6. Whole rupees on summaries, paise on bills
**Problem:** `.00` noise and `₹3.0K` imprecision. **Decision:** One rule per
context (profile §4). **Why:** Narrower numbers survive 200% text; bills stay
legally exact. **Trade-off:** Summaries round; tapping through always shows
exact figures.

### D7. One "Needs attention" stack instead of separate empty cards
**Problem:** "All bills are paid!" and "All stocked up!" cards push content
down. **Decision:** A single card that lists only real problems; when there
are none, a one-line "All good: nothing needs you today" replaces it.
**Why:** Zero states should cost one line, not two cards.

### D8. Latest bills on Home, with customer first
**Problem:** History hidden behind a chip; rows show numbers, not people.
**Decision:** Five latest bills on Home with View all. Rows lead with the
customer name, then number and time; amount and status on the right.
**Why:** "Did Sunita pay?" is a who-question.

### D9. "Store" becomes "More", organised by intent
**Problem:** "Store" holds settings, profile, plan; Owner shown as a warning.
**Decision:** More = shop card with plan usage, "My business" grid (the things
you *look at*), Assist, Settings (the things you *configure*), Help. Role is a
neutral tag. **Why:** Matches the requested nav, and splits "use" from
"configure" which is how owners think.

### D10. No persistent second bottom bar
**Problem:** Items and Parties stacked a button bar above the nav. **Decision:**
Extended FAB ("Add item", "Add party") that shrinks to an icon on scroll.
"Add item" opens the form directly (scan and photo are optional shortcuts
inside the form). Import, export and labels live in the ⋮ menu; bulk edits
come from long-press selection, as in Gmail, Files and Google Photos. Only
the empty state shows Add and Import side by side. **Why:** Adding one item
is the common case and should be one tap; power actions stay two taps away
without a second button covering the list.

### D11. Assist (AI) lives where the work is
**Problem:** Future AI features could easily become a cluttered tab or a
banner carousel. **Decision:** One visual marker (the spark). Four entry
points only: Assist bar on Home, mic in bill search, "From photo" in the Add item form,
"Explain my week" in Reports. A preview list in More. All results are drafts
for the owner to confirm. **Why:** AI should shorten existing tasks, not add a
new place to visit. Drafts protect trust in a money app. **Trade-off:** Less
marketing visibility for AI; the Home Assist bar compensates.

### D12. Hinglish voice examples
**Decision:** Voice hints and the demo use mixed Hindi/English ("do kilo
chini, ek Amul butter"). **Why:** That is how counter conversations actually
sound; showing it signals the feature will understand real speech.

### D13. Bill detail looks like a bill
**Problem:** Detail page looks like settings. **Decision:** Receipt card with
dashed dividers, monospace-free tabular numbers, and
WhatsApp as the first action, then Print, Record payment, Duplicate.
**Why:** The customer often looks at the phone; a receipt look builds trust.

### D14. Create item: one short form, price first
**Problem:** Price hidden behind tabs; HSN first. **Decision:** Name, sale
price, opening stock above the keyboard; "More details" expands the rest.
**Why:** Most shops need three fields. Everything else is progressive.

### D15. Plan usage as a calm meter
**Decision:** "86 of 100 items backed up · 312 of 500 bills" with two thin
yellow meters in More only (no Home banner). **Why:** Free-plan
limits are real; surprising users when sync stops would break trust.

### D16. Motion that explains, never decorates
**Decision:** Material 3 fade-through for tabs, shared axis for push, sheets
slide, predictive back on every screen, count-up only on the hero. Full reduced
motion mode. **Why:** Low-end Android phones are common in this user base;
fewer, purposeful animations stay smooth and respect users who turn them off.

---

## Things deliberately **not** done

- No promotional carousels, "For You" tab or interstitials.
- No dark hero, no gradients except the Assist shimmer.
- No new navigation destinations beyond the five requested.
- No changes to the actual Flutter app.
- No implementation plan (as requested).

## Open questions for review

1. Should Home's range switch remember the last choice, or always open on
   Today?
2. Is "To pay" (suppliers) useful for most Storely shops today, or should it
   appear only once a supplier exists? (The prototype shows it.)
3. Long-press on New Bill: is it discoverable enough, or should the billing
   screen itself expose Speak / Scan up front? (It does both in the prototype.)
4. Should Assist ship first as voice billing (highest time saving) or as photo
   item entry (highest onboarding saving)?
