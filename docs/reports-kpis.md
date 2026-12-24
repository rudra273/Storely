# Reports page: KPIs and formulas

What the Reports page shows, why, and how each figure is calculated. The queries
are in `lib/db/database_report_overview.dart`, the periods in
`lib/models/report_period.dart`, the tests in
`test/reports/report_overview_test.dart`.

## Research

Read from the labels, report ids and screen names inside the installed Android
packages of **myBillBook** 8.19.1 and **Vyapar** 35.0.0 (December 2026). This
shows which features the apps contain. It does not show how they look, what they
cost, or the formulas they use, so the formulas below are Storely's own.

| | myBillBook | Vyapar |
|---|---|---|
| Dashboard figures | To collect, to pay, this week's sale, cash and bank balance, stock value | To receive, to pay, sale graph, purchases and expenses, stock and low stock, cash and bank, open sales and purchases, cheques, loans, most used reports |
| Sales reports | Sales summary (also by staff), bill-wise profit, daybook (also by staff) | Sale, bill-wise profit, day book, all transactions, discounts, profit and loss, cash flow |
| Party reports | Statement, all balances, party by item | Statement, all parties, sale/purchase by party and group, sale and purchase ageing |
| Item reports | Stock summary and detail, low stock, items sold, item by party, batch expiry, rate list | Stock summary and detail, low stock, item-wise profit, item by party, by category, batch, serial, discounts |
| GST and accounts | GSTR-1, HSN summaries, TDS/TCS, balance sheet | GSTR-1, 2, 3B, 4 and 9, HSN/SAC, tax rate, TDS/TCS, balance sheet, trial balance |
| Money out | Purchases, expenses by category | Purchases, expenses by category and item, loans |
| Periods | Today, yesterday, this/last week, last 7 days, this/last month, quarter and financial year, last 365 days, custom | Today, this week, month, quarter and financial year, custom |
| Other | Reports sent to the accountant every month | Favourite reports, scheduled reports |

Both put the same three things first: what was sold, who owes money, and whom the
shop has to pay. Neither shows averages, gauges or turnover rates up front, which
fill much of Storely's current page.

## Rules for every figure

- **Period.** Local calendar days. Week is the last 7 days including today, as on
  Home. Month is this month so far, compared to the same days of last month. A
  custom range is compared to the same number of days just before it.
- **Cancelled bills** count nowhere: cancelling soft-deletes the bill, its items
  and its payments.
- **Returns (credit notes)** are stored with negative amounts and quantities. They
  reduce sales, profit and items sold on the day of the return, not the day of the
  original bill.
- **GST** is included in sales and never in profit.
- **Part payments.** The bill counts in full as a sale. Only the unpaid part is
  still to come.
- **No cost price.** Profit is unknown, so the line stays out of profit instead of
  counting as 100% profit. The page should say so when `salesWithoutCost > 0`.
- Money is rounded to paise in the result. Changes are not shown when there was
  nothing to compare to (`changePercent` returns null).

## Sales card

| Figure | What it answers | In | Storely before | Formula | |
|---|---|---|---|---|---|
| Sales | How much did I sell? | Both | `database_kpi.dart:157`, Home `:50` | Sum of `total_amount` of bills and credit notes made in the period | Keep |
| Received on these sales | How much of it is paid? | Both | No | Sales − still to come | **Add** |
| Still to come | How much of it is unpaid? | Both | Home only, `database_kpi.dart:50` | Sum of `balance_due` above 0 on the period's bills, as of now | **Add** |
| Bars | When did I sell? | Vyapar | By day only, `database_kpi.dart:183` | Sales per hour (1 day), day (up to 31), 7 days (up to 92) or month | **Add** |

Use *received on these sales* on this card, because it and *still to come* always
add up to sales. *Money received* below is a different figure: it includes payments
for older bills. It can be negative when the only activity is the return of an
older bill.

## KPI cards

| KPI | What it answers | In | Storely before | Formula | |
|---|---|---|---|---|---|
| Profit | Did I earn anything? | Both | `database_reports.dart:217` | (Taxable value − cost) × quantity, for lines with a cost. Net profit also takes off expenses | Keep |
| Money received | How much came in, cash or UPI? | Both | `database_kpi.dart:170`, `:199` | Payments received in the period for any bill, less refunds. A return adjusted against a bill moves no money and is left out | Keep |
| To collect | Who owes me? | Both | `database_reports.dart:287` | Unpaid balances of all bills, plus customers' opening balances. *Overdue* is the part older than 30 days | Keep |
| To pay | Whom do I owe? | Both | One supplier at a time, `database_parties.dart:37` | Per supplier: opening balance plus unpaid purchases, less payments waiting to sync. Suppliers paid in advance do not reduce the total | **Add** |
| Purchases | How much stock did I buy? | Both | List only, `database_reports.dart:479` | Quantity × cost of stock received on supplier bills. Stock added straight to an item is its own line, *Stock added*. Reversed purchases are out. Goods sent back to the supplier are not taken off | **Add** total |
| Expenses | What did the shop cost me? | Both | `database_reports.dart:217` | Sum of expenses dated in the period | Keep |
| Low stock | What must I reorder? | Both | `database_products.dart:288` | Tracked items at or below their own minimum, or the shop's. Includes sold-out items, also counted alone | Keep |
| Stock value | How much money is in stock? | Both | `database_reports.dart:576` | Quantity × purchase price. Unregistered shops add the GST they paid | Keep |
| Returns | Why is sales less than my bills? | Vyapar | No | Sum and number of credit notes in the period | **Add** |
| Bills and average bill | How busy was I? | – | `database_kpi.dart:216` | Invoices made; sales ÷ invoices | Keep, small |

Four cards are enough at the top: **profit, money received, to collect, to pay**.
The rest belong in smaller rows or on their report's tile.

## Reports grid

| Report | In | Storely before | |
|---|---|---|---|
| Day book | Both | `database_reports.dart:179` | Keep |
| Profit and loss | Both | `database_reports.dart:217` | Keep |
| Item sales and profit | Both | Top 10 only, `database_kpi.dart:683`, `:701`, `:371` | **Add** `itemSales` |
| Customer sales | Vyapar | Top 10, all time, ignores returns, `database_kpi.dart:637` | **Add** `customerSales` |
| Bill-wise profit | Both | No | **Add** `billProfits` |
| Customer dues by age | Vyapar | `database_reports.dart:287` | Keep |
| Supplier dues | Both | No | **Add** `supplierDues` |
| Stock value | Both | `database_reports.dart:576` | Keep |
| Expiring stock | Both | `database_reports.dart:414` | Keep |
| Purchases | Both | `database_reports.dart:479` | Keep |
| Expenses | Both | `database_expenses.dart:77` | Keep |
| Tax summary, GSTR-1 | Both | `database_reports.dart:521`, `lib/services/gstr1_export.dart` | Keep |

`itemSales` and `customerSales` are net of returns and include GST. An item sold
and fully returned in the period is not listed. Customers are grouped by their
saved party, else by phone, else by name; walk-in sales share one row. In
`billProfits` each return is its own row, so the rows add up to gross profit in
the profit and loss report. Item sales leave out cess.

## Drop from the page

The queries stay, as the AI tools use some of them.

| KPI | Why |
|---|---|
| Discount rate, items per bill, bills per day | No action follows from them |
| Inventory turnover (`database_kpi.dart:488`) | Mixes kilos and pieces, and uses today's stock as the average |
| Gross margin and repeat customer gauges | Targets such as "> 20%" do not fit every trade |
| Commission and net profit (`database_kpi.dart:345`) | This "net profit" ignores expenses, so it disagrees with profit and loss |
| Inventory value (`database_kpi.dart:448`) | Counts untracked items and ignores purchase GST, so it disagrees with the stock value report |
| Lifetime value, bills per customer, active, new and lapsed customers | Customer sales answers this better |
| Top suppliers, new products, stock adjustments, catalogue coverage, void rate, devices | Rarely needed; purchases and the audit log cover them |
| Sales and profit by category, busy day | Useful in some shops, not on the main page. Possible later reports |
| Slow and dead stock (`database_kpi.dart:508`) | Useful, but an item added yesterday already counts as dead. Fix before showing |

## Needs a schema change (not built)

| KPI | In | What is missing |
|---|---|---|
| Overdue by due date | Vyapar | Bills have no due date. Until then *overdue* means older than 30 days |
| Cash in hand and bank balance | Both | An opening balance, and cash put in or taken out. The day book shows only the day's cash change |
| Sales by staff member | myBillBook | Bills do not store who made them |
| Other income in profit and loss | Vyapar | No table for income outside sales |
