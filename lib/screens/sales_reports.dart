part of 'reports_screens.dart';

/// A sales report over a period: the chips, then what [builder] makes of the
/// rows.
class _RangeReport<T> extends StatefulWidget {
  final String title;
  final ReportRange? range;

  /// Extra controls under the period chips.
  final Widget? controls;

  /// Reloads the rows when it changes.
  final Object? order;
  final Future<List<T>> Function(ReportPeriod period) load;

  /// The card above the rows.
  final Widget Function(List<T> rows) summary;
  final Widget Function(T row) row;

  const _RangeReport({
    required this.title,
    required this.range,
    required this.load,
    required this.summary,
    required this.row,
    this.controls,
    this.order,
  });

  @override
  State<_RangeReport<T>> createState() => _RangeReportState<T>();
}

class _RangeReportState<T> extends State<_RangeReport<T>> {
  late ReportRange _range =
      widget.range ?? ReportRange(ReportRangeChoice.month);

  @override
  Widget build(BuildContext context) {
    final period = _range.period;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: widget.title),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportRangeChips(
            range: _range,
            onChanged: (range) => setState(() => _range = range),
          ),
          ?widget.controls,
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: _ReportLoader<List<T>>(
              reloadKey: (period.from, period.to, widget.order),
              load: () => widget.load(period),
              builder: (rows) => _RowList(
                rows: rows,
                summary: widget.summary,
                row: widget.row,
                empty: context.l10n.reportsNoSales,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A summary card and one line per row, or a drawing when there are none.
class _RowList<T> extends StatelessWidget {
  final List<T> rows;
  final Widget Function(List<T> rows) summary;
  final Widget Function(T row) row;
  final String empty;

  const _RowList({
    required this.rows,
    required this.summary,
    required this.row,
    required this.empty,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return AppEmptyState(art: AppArts.bills, title: empty);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      itemCount: rows.length + 1,
      separatorBuilder: (_, i) => i == 0
          ? const SizedBox(height: AppSpacing.sm)
          : const Divider(height: 1),
      itemBuilder: (_, i) => i == 0 ? summary(rows) : row(rows[i - 1]),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final List<Widget> children;

  const _SummaryCard(this.children);

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Name and detail on the left, amount and a smaller figure on the right.
class _ReportRow extends StatelessWidget {
  final String title;
  final String detail;
  final String amount;
  final String? under;
  final Color? underColor;
  final VoidCallback? onTap;

  const _ReportRow({
    required this.title,
    required this.detail,
    required this.amount,
    this.under,
    this.underColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final small = AppText.footnote.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.subtitle),
                    if (detail.isNotEmpty) Text(detail, style: small),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        amount,
                        style: AppText.subtitle.copyWith(
                          fontFeatures: AppText.tabular,
                        ),
                      ),
                    ),
                    if (under != null)
                      Text(
                        under!,
                        textAlign: TextAlign.end,
                        style: small.copyWith(color: underColor),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _openParty(BuildContext context, int partyId) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => PartyDetailScreen(partyId: partyId)),
);

/// Profit in its colour, or "no cost price" when it is unknown.
(String, Color?) _profitText(BuildContext context, double? profit) =>
    profit == null
    ? (context.l10n.reportsNoCost, null)
    : (
        context.l10n.reportsProfitAmount(rupees(profit)),
        profit < 0 ? AppColors.dangerOf(context) : AppColors.successOf(context),
      );

// ── Item sales ──────────────────────────────────────────────────────────────

class ItemSalesScreen extends StatefulWidget {
  final ReportRange? range;

  /// Profit is for owners and admins only.
  final bool showProfit;

  const ItemSalesScreen({super.key, this.range, required this.showProfit});

  @override
  State<ItemSalesScreen> createState() => _ItemSalesScreenState();
}

class _ItemSalesScreenState extends State<ItemSalesScreen> {
  ItemSalesOrder _order = ItemSalesOrder.sales;

  static String _qty(double q) =>
      q.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _RangeReport<ItemSalesRow>(
      title: l10n.reportsItemSales,
      range: widget.range,
      order: _order,
      load: (p) => DatabaseHelper.instance.itemSales(
        from: p.from,
        to: p.to,
        order: _order,
      ),
      controls: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          0,
        ),
        child: Row(
          children: [
            for (final (order, label) in [
              (ItemSalesOrder.sales, l10n.reportsBySales),
              (ItemSalesOrder.quantity, l10n.reportsByQuantity),
              if (widget.showProfit)
                (ItemSalesOrder.profit, l10n.reportsByProfit),
            ])
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ChoiceChip(
                  key: ValueKey('order-${order.name}'),
                  label: Text(label),
                  selected: order == _order,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _order = order),
                ),
              ),
          ],
        ),
      ),
      summary: (rows) => _SummaryCard([
        _Line(
          l10n.reportsSales,
          rupees(roundMoney(rows.fold(0.0, (s, r) => s + r.sales))),
          bold: true,
        ),
        _Line(l10n.reportsItemsSold, '${rows.length}'),
      ]),
      row: (r) {
        final (profit, color) = _profitText(context, r.profit);
        return _ReportRow(
          title: r.name,
          detail: '${_qty(r.quantity)} ${r.unit ?? ''}'.trim(),
          amount: rupees(r.sales),
          under: widget.showProfit ? profit : null,
          underColor: color,
        );
      },
    );
  }
}

// ── Customer sales ──────────────────────────────────────────────────────────

class CustomerSalesScreen extends StatelessWidget {
  final ReportRange? range;

  const CustomerSalesScreen({super.key, this.range});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _RangeReport<CustomerSalesRow>(
      title: l10n.reportsCustomerSales,
      range: range,
      load: (p) =>
          DatabaseHelper.instance.customerSales(from: p.from, to: p.to),
      summary: (rows) => _SummaryCard([
        _Line(
          l10n.reportsSales,
          rupees(roundMoney(rows.fold(0.0, (s, r) => s + r.sales))),
          bold: true,
        ),
        _Line(
          l10n.homeNotYetPaid,
          rupees(roundMoney(rows.fold(0.0, (s, r) => s + r.stillToCome))),
        ),
      ]),
      row: (r) => _ReportRow(
        title: r.name ?? l10n.homeWalkInCustomer,
        detail: l10n.homeBillCount(r.billCount),
        amount: rupees(r.sales),
        under: r.stillToCome > 0.005
            ? l10n.dayBookPartPaid(rupees(r.stillToCome))
            : null,
        underColor: AppColors.dangerOf(context),
        onTap: r.partyId == null ? null : () => _openParty(context, r.partyId!),
      ),
    );
  }
}

// ── Bill-wise profit ────────────────────────────────────────────────────────

/// For owners and admins only.
class BillProfitScreen extends StatelessWidget {
  final ReportRange? range;

  const BillProfitScreen({super.key, this.range});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = DateFormat('d MMM', context.dateLocale);
    return _RangeReport<BillProfitRow>(
      title: l10n.reportsBillProfit,
      range: range,
      load: (p) => DatabaseHelper.instance.billProfits(from: p.from, to: p.to),
      summary: (rows) => _SummaryCard([
        _Line(
          l10n.homeGrossProfit,
          rupees(roundMoney(rows.fold(0.0, (s, r) => s + (r.profit ?? 0)))),
          bold: true,
        ),
        Text(
          rows.any((r) => r.costMissing)
              ? l10n.reportsProfitPartial
              : l10n.reportsBeforeExpenses,
          style: AppText.caption,
        ),
      ]),
      row: (r) {
        final (profit, color) = _profitText(context, r.profit);
        final document = r.isReturn
            ? l10n.dayBookCreditNote(r.billNumber)
            : l10n.dayBookBill(r.billNumber);
        final name = r.customerName.trim();
        return _ReportRow(
          title: name.isEmpty || name == Party.walkInName
              ? l10n.homeWalkInCustomer
              : name,
          detail: '$document · ${date.format(r.date)}',
          amount: rupees(r.sales),
          under: profit,
          underColor: color,
        );
      },
    );
  }
}

// ── Supplier dues ───────────────────────────────────────────────────────────

/// For owners and admins only.
class SupplierDuesScreen extends StatefulWidget {
  const SupplierDuesScreen({super.key});

  @override
  State<SupplierDuesScreen> createState() => _SupplierDuesScreenState();
}

class _SupplierDuesScreenState extends State<SupplierDuesScreen> {
  int _reload = 0;

  Future<void> _open(int partyId) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PartyDetailScreen(partyId: partyId),
      ),
    );
    // A payment there lowers what is owed.
    if (mounted) setState(() => _reload++);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: l10n.reportsSupplierDues),
      body: _ReportLoader<SupplierDues>(
        reloadKey: _reload,
        load: DatabaseHelper.instance.supplierDues,
        builder: (dues) {
          final unrecorded = dues.purchasesWithoutPayment;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (unrecorded > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: Text(
                    l10n.reportsPurchasesUnrecorded(unrecorded),
                    style: AppText.caption,
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: _RowList(
                  rows: dues.rows,
                  empty: l10n.reportsNoSupplierDues,
                  summary: (_) => _SummaryCard([
                    _Line(l10n.reportsPay, rupees(dues.total), bold: true),
                  ]),
                  row: (r) => _ReportRow(
                    title: r.name,
                    detail: r.phone ?? '',
                    amount: rupees(r.amount),
                    onTap: () => _open(r.partyId),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
