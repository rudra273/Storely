# 01 · Independent UI/UX analysis

Author: Claude (Opus 5.5), 16 Dec 2026.
Inputs used: only the 12 screenshots in `UI/existing/` and the 10 images in
`UI/ref/`. No other design documents, mockups or AI proposals were read.

---

## 1. What Storely is today, read from the screens

Storely is a counter-side tool. The owner of a kirana, hardware, medical or
stationery shop opens it many times a day for three jobs, in this order of
frequency:

1. **Make a bill** while a customer waits (seconds matter, one hand, noisy shop).
2. **Check money**: how much was sold, how much came in by cash vs UPI, who
   still owes.
3. **Keep the shelf right**: add items, fix prices, see what is running low.

Everything else (reports, expenses, labels, settings, plans) is occasional.
The current UI gives the occasional jobs roughly the same visual weight as the
frequent ones.

## 2. Screen-by-screen observations

### Home (01, 11)
| Observation | Why it matters |
|---|---|
| The top third of the screen is a dark navy block. Yellow, the brand colour, appears only on the centre nav button. | The app reads as a generic fintech dashboard, not as Storely. Brand recall is weak. |
| "Booked" and "Collected" are accountant words. | A shop owner thinks "Sales today" and "Money received". "Booked" needs explaining. |
| Every amount shows paise (`₹3,000.00`, `₹0.00`). | On a glance screen the `.00` is noise and makes numbers wider than they need to be, which hurts at 200% text. Paise belong on bills, not dashboards. |
| "+₹3,000.00 vs yesterday" has no direction colour or percentage. | The owner cannot tell at a glance if the day is good. |
| Cash / UPI / Card is three text columns. | Proportion (mostly UPI today) is the insight; text hides it. |
| The Today / 7 days / Month switch sits above and outside the card it controls. | Weak relationship; it looks like a page-level tab. |
| "Customers owe you" and "Running low" tiles spend most of their area on an icon box and a chevron. Zero states show "₹0.00" and "0". | Low information density; zero looks like an error instead of good news. |
| Quick Actions (Add Item, Expenses, Reports, Labels) lack the most common money action: **record a payment received**. | The second most frequent task has no shortcut. |
| Unpaid Bills and Needs Attention each have "View All" **and** a "•••" menu. Their empty states are full-width cards. | Redundant controls; empty states push useful content down. |
| Latest bills are not on Home; "All bills" is a small chip inside the dark hero. | History is the most common "check" action and is hidden. |
| The cloud icon in the header is ambiguous (sync? backup? upload?). | Status should say what it means ("Synced 2 min ago"). |

### Bottom navigation (all tab screens)
| Observation | Why it matters |
|---|---|
| The centre button shows a **QR-code** icon with no label. | QR means "scan" or "pay" to Indian users (UPI). It does not say "new bill". |
| It is a floating circle that overlaps the bar. | Fine visually, but it competes with list content and FABs above it. |
| "Store" is actually settings + profile + plan. | The label promises a storefront and delivers settings. |

### Items (02) and Parties (03)
| Observation | Why it matters |
|---|---|
| Two persistent buttons (Create New Item / Bulk Action) form a second bar above the nav. | Two stacked bottom bars eat ~20% of the screen, forever. |
| "Bulk Action" is vague. | It means import/export; say so. |
| Items app bar has search + gear + overflow. Parties has search + gear. | Settings on a list screen is unusual; it belongs in More. |
| No filters (low stock, category), no stock value, no customer/supplier split. | Lists will become hard to use beyond ~30 rows. |
| Empty states are a grey icon in a white box. | Correct, but joyless and not on-brand. |

### Store / settings (04)
| Observation | Why it matters |
|---|---|
| "Owner" is shown in an orange chip with an **alert** icon. | It looks like a warning. A role is not a problem. |
| "Shop 1" appears twice (profile card and My business). | Duplication; unclear which one to tap. |
| Premium card is a thin yellow outline among settings. | Plan + usage (100 items / 500 bills free) is important and deserves a clear meter. |

### Expenses (05), Reports (06), Day book (07)
| Observation | Why it matters |
|---|---|
| Expenses: one big number, empty canvas, dark extended FAB. | Fine structure; needs categories and recent entries to be useful. |
| Reports mixes an emoji (money bag) with line icons, Title Case with ALL CAPS labels, and abbreviations (`₹3.0K`). | Inconsistent voice; abbreviations lose precision people care about. |
| Reports stacks two horizontally scrolling chip rows; the first is cut off ("Sto…"). | Two scroll rows at the top is hard to scan. |
| Discount rate shown in green with "Target < 5%". | Owners did not set a target; this is invented pressure. |
| Day book: "Net cash for the day +₹0.00" while ₹3,000 arrived by UPI. | Technically correct (cash only) but reads like a bug. Label should say "Cash in drawer". |

### Bills (08), bill detail (09)
| Observation | Why it matters |
|---|---|
| Bill row shows number and time, not the **customer**. | People remember who, not `INV/2627/B0001`. |
| Active / Cancelled tabs. | Owners filter by Paid / Unpaid far more than by cancelled. |
| A "New Bill" extended FAB duplicates the nav button. | Two ways to do the same thing on one screen. |
| Detail: Share and Print are small outlined buttons; no WhatsApp, no "Record payment", no "Duplicate bill". | Sending the bill on WhatsApp is the main follow-up action in India. |
| Detail looks like a settings page, not like a bill. | A receipt-like presentation builds trust with the customer looking at the phone. |

### Create bill (10)
| Observation | Why it matters |
|---|---|
| Title "Create Bill / Invoice" is long; two unexplained icons (ⓘ, archive). | The archive icon presumably means drafts; it should say so. |
| Below the search, the screen is empty ("No items added yet"). | This is the moment to show **frequent items** to tap. Empty space here costs seconds per bill. |
| Disabled Total and Bill buttons are grey boxes that look like inputs. | Disabled state should still read as a button and show ₹0. |
| Barcode scan in the search field is good. | Keep it. Add voice next to it. |

### Create item (12)
| Observation | Why it matters |
|---|---|
| HSN and Product/Service come before price. Sale price is **not visible** above the keyboard (Pricing tab shows only Unit and Category). | Price is the one field every item needs; HSN is optional for most small shops. |
| Pricing / Stock tabs split a short form. | Tabs hide required fields; a single scroll with progressive "More details" is simpler. |
| "Save & New" as a text button next to "Save". | Good idea; keep, but make the pairing clearer. |

## 3. Cross-cutting issues

1. **Brand.** Navy is doing the brand's job; yellow is an accent. Users will
   remember "the dark app", not "the yellow app".
2. **Language.** Accounting terms (Booked, Day book, Dues ageing, HSN first)
   over shop terms (Sales, Money in, Who owes me).
3. **Number formatting.** `.00` everywhere, `₹3.0K` elsewhere. One rule is
   needed: whole rupees on summaries, paise on bills, Indian grouping
   (`₹1,24,500`) always, lakh short form (`₹2.4 L`) only where space is tight.
4. **Two bottom bars.** Persistent action bars above the nav on Items and
   Parties.
5. **Status colours.** Only green (Paid) is defined; no consistent colour for
   "owes you", "you owe", "low stock", "overdue".
6. **Empty and zero states.** Visually treated like content cards, pushing real
   content down; no guidance or delight.
7. **No AI or voice affordances yet**, but also no clutter, which is a good
   starting point.

What is already good and should survive: generous touch targets, clean
sans-serif type, consistent radius, barcode in bill search, the Day book idea,
"Save & New", offline-first behaviour, and the language-first onboarding.

## 4. What the references teach (and what to avoid)

| Ref | What works | What to avoid |
|---|---|---|
| myBillBook dashboard (…093) | **To Collect / To Pay** as two colour-coded tiles: instantly readable. Two task buttons (Received Payment, + Bill) near the thumb. | Promo banner at the top of Home; "Discover" marketing row between money and transactions; three floating buttons over content. |
| myBillBook parties (…095) | Filter chips **To Pay / To Collect** at the top of the list. Arrow direction next to balance. | Two promo cards inside the list; a video tutorial card larger than the data. |
| myBillBook items (…097) | Filter chips (Low stock, Category). Sales and purchase price on the row. | Negative stock shown as plain `-1.0`; promo banner. |
| myBillBook "For You" (…099) | Grouped feature tiles with illustrations. | A whole nav tab for upsell. Storely must not spend a nav slot on marketing. |
| myBillBook More (…101) | A plain, grouped list (Settings / Others) is easy to scan. | Subscription plan styled as a warning-coloured row. |
| Vyapar menu (…103) | "My Business" group (Sale, Purchase, Expenses, Reports) as the mental model for "More". | "Get Desktop" in the bottom nav; carousel promo. |
| Vyapar home (…105) | Transaction cards with **inline Print and Share**; Total vs Balance side by side. | Red CTA (red = error/debt in a billing app); duplicated party names. |
| Jio interstitial (…107) | Confident, large type for one number. | Full-screen interstitial ads: never in a work tool. |
| Jio home (…109) | Big tappable tiles with friendly 3D icons; a bottom sheet "drawer" shape. | Density of offers; brand colour on every surface. |
| HelloJio language (…111) | Native script **first**, English in brackets. Big radio rows, one primary button. | — (adopt this pattern for language settings). |

Summary of the lesson: the references are strongest where they show **money
direction** (collect vs pay), **task buttons near the thumb**, and **native
language**. They are weakest where marketing takes space from work. Storely's
advantage can be calm: a premium tool with zero ads inside the working screens.

## 5. Opportunities (feed into the design profile)

1. Make yellow the surface of the single most important thing on Home (today's
   sales), with ink text. Brand and hierarchy in one move.
2. Turn "New Bill" into a labelled, unmistakable nav action that opens a
   focused billing mode with frequent items, voice and barcode.
3. Put money direction everywhere: green = money in / they paid; coral = they
   owe you; ink-blue = you owe them; orange = stock risk.
4. One "Needs attention" stack instead of separate empty cards.
5. Latest bills on Home with View all, and bill rows that lead with the
   customer.
6. A receipt-like bill detail and a satisfying "bill saved" moment with
   WhatsApp first.
7. A single, quiet AI entry ("Assist") that lives where the work is (bill,
   item), not a separate tab.
8. Plan usage (free limits) shown as a calm meter, not a warning.
