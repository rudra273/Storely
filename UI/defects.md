# Defects and usability risks

[Audit index](README.md) · [Capture conditions](current-state.md)

**Confirmed** means the mismatch or layout condition is visible on the phone. **Usability risk** means the effect on a user still needs testing. No frequency or conversion data was collected.

High priority covers misleading business status or friction in a core entry path. Medium covers discovery or interpretation. Low covers presentation refinements. Priorities are provisional.

| Priority | Review | Evidence | Finding |
|---|---|---|---|
| High | [Home](screens/01-home.md) | Confirmed | “All stocked up!” appears with an empty catalog. |
| High | [Home](screens/01-home.md) | Confirmed | The latest paid receipt is missing from Home |
| High | [Create bill](screens/10-create-bill.md) | Confirmed | Scan opens the bill editor and the search hint clips |
| High | [Create item](screens/12-create-item.md) | Confirmed | The keyboard pushes sale price below the visible area |
| Medium | [Items](screens/02-items.md) | Usability risk | Import is hidden behind Bulk Action |
| Medium | [Parties](screens/03-parties.md) | Usability risk | Customer and supplier actions use a different label |
| Medium | [Store](screens/04-store.md) | Usability risk | Two Shop 1 rows lead to different tasks |
| Medium | [Reports](screens/06-reports.md) | Confirmed | A single data point gets a full trend chart |
| Medium | [Day book](screens/07-day-book.md) | Usability risk | Digital receipts and physical cash need clearer labels |
| Medium | [Bills](screens/08-bills.md) | Confirmed | The list drops the walk-in identity |
| Low | [Expenses](screens/05-expenses.md) | Usability risk | The empty-state guidance is far from Add expense |
| Low | [Bill detail](screens/09-bill-detail.md) | Usability risk | Repeated amounts compete with the remaining balance |

## Cross-screen checks

- Compare the current balances on Home with the report period. Users should be able to distinguish today's sales from current dues and stock.
- Follow one receipt from Home to Bills, detail and Day book. Check customer identity, payment status, terminology and exact amount across views.
- Compare Back from Items search, Parties search and bill entry. Verify that transient views close first and unsaved data survives cancellation.
