# Storely Android design audit

16 December 2026 · Current state and findings · [Codex Android draft](codex-designs/README.md) · [Independent design brief](independent-design-brief.md)

**Start with the last sale.** A shopkeeper has just taken ₹3,000 by UPI. Home confirms the money arrived. A customer asks for another copy of the bill. Today the shopkeeper has to spot “All bills” inside the sales card, open it and select the invoice. The only list on Home dedicated to bills is empty because this sale is paid. A recent bill row would put the receipt one tap away.

## Reading guide

- [Current state and coverage](current-state.md) records the phone, account state, routes and evidence gaps.
- [Defects and usability risks](defects.md) ranks findings and distinguishes visible problems from hypotheses.
- [Navigation and motion](navigation-motion.md) compares two navigation options and covers gestures, feedback and reduced motion.
- [Visual design and accessibility](visual-accessibility.md) covers color, type, graphics, layout and interaction targets.
- [Research and validation](research.md) links the sources and describes how to compare designs before rollout.

## Screen reviews

Each review includes the current state, evidence, impact, strengths, proposed changes and verification steps. Both Home captures belong to the same review.

| Screen | Entry point | Priority |
|---|---|---|
| [Home](screens/01-home.md) | Home tab | High |
| [Items](screens/02-items.md) | Items tab | Medium |
| [Parties](screens/03-parties.md) | Parties tab | Medium |
| [Store](screens/04-store.md) | Store tab | Medium |
| [Expenses](screens/05-expenses.md) | Home → Expenses | Low |
| [Reports](screens/06-reports.md) | Home → Reports | Medium |
| [Day book](screens/07-day-book.md) | Home → Reports → Day book | Medium |
| [Bills](screens/08-bills.md) | Home → All bills | Medium |
| [Bill detail](screens/09-bill-detail.md) | Home → All bills → invoice | Low |
| [Create bill](screens/10-create-bill.md) | Gold center action on the bottom bar | High |
| [Create item](screens/12-create-item.md) | Home → Add Item | High |
