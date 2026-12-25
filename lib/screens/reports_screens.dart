import 'package:flutter/material.dart';
import 'dart:io';

import 'package:excel/excel.dart' as xl;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/bill_totals.dart';
import '../models/checkout_settlement.dart';
import '../models/party.dart';
import '../models/purchase_document.dart';
import '../models/report_period.dart';
import '../models/shop_profile.dart';
import '../services/ca_files.dart';
import '../services/gstr1_export.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../services/needs_action.dart';
import 'expenses/expense_category.dart';
import 'expenses_screen.dart';
import 'parties_screen.dart';
import 'products_screen.dart';
import 'purchases/purchase_widgets.dart' show supplierMethodLabel;
import 'job_gate.dart';
import '../models/shop_job.dart';

part 'ca_files_screen.dart';
part 'report_ranges.dart';
part 'sales_reports.dart';

/// Every report as a grid of icons on the Reports screen: three per row, two
/// at large text. Sales reports open on the page's [range]. Without
/// [showCosts], reports with cost prices are left out.
class ReportShortcuts extends StatelessWidget {
  final ReportRange range;
  final bool showCosts;

  /// Supplier dues and purchases, for people who may see supplier bills.
  final bool showPurchases;
  final ValueChanged<Widget> onOpen;

  const ReportShortcuts({
    super.key,
    required this.range,
    required this.showCosts,
    this.showPurchases = true,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = <(AppLineIcons, String, Widget)>[
      (AppLineIcons.dayBook, l10n.moreDayBook, const DayBookScreen()),
      if (showCosts)
        (
          AppLineIcons.profit,
          l10n.reportsProfitLoss,
          ProfitLossScreen(period: range.period),
        ),
      (
        AppLineIcons.itemSales,
        l10n.reportsItemSales,
        ItemSalesScreen(range: range, showProfit: showCosts),
      ),
      (
        AppLineIcons.customerSales,
        l10n.reportsCustomerSales,
        CustomerSalesScreen(range: range),
      ),
      if (showCosts)
        (
          AppLineIcons.billProfit,
          l10n.reportsBillProfit,
          BillProfitScreen(range: range),
        ),
      (AppLineIcons.dues, l10n.reportsDues, const ReceivablesScreen()),
      if (showCosts) ...[
        if (showPurchases)
          (
            AppLineIcons.supplierDues,
            l10n.reportsSupplierDues,
            const SupplierDuesScreen(),
          ),
        (AppLineIcons.stock, l10n.reportsStock, const StockValueScreen()),
      ],
      (
        AppLineIcons.expiring,
        l10n.reportsExpiring,
        const ExpiringStockScreen(),
      ),
      if (showCosts && showPurchases)
        (
          AppLineIcons.purchases,
          l10n.storePurchases,
          const PurchaseRegisterScreen(),
        ),
      (AppLineIcons.expenses, l10n.expenses, const ExpensesScreen()),
      (AppLineIcons.tax, l10n.reportsTax, const TaxSummaryScreen()),
      (AppLineIcons.gstr, 'GSTR-1', const Gstr1Screen()),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = AppText.isLarge(context) ? 2 : 3;
        final width =
            (constraints.maxWidth - AppSpacing.md * (perRow - 1)) / perRow;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final (icon, label, screen) in items)
              SizedBox(
                width: width.floorToDouble(),
                child: _ShortcutTile(
                  icon: icon,
                  label: label,
                  onTap: () => onOpen(screen),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final AppLineIcons icon;
  final String label;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    key: ValueKey('report-${icon.name}'),
    onTap: onTap,
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.xs,
      vertical: AppSpacing.md,
    ),
    child: Column(
      children: [
        AppLineIcon(icon, size: 40),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.footnote.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.labelOf(context),
          ),
        ),
      ],
    ),
  );
}

String _day(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// Label/value row used across the reports.
class _Line extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? color;

  const _Line(this.label, this.value, {this.bold = false, this.color});

  @override
  Widget build(BuildContext context) {
    final style = (bold ? AppText.subtitle : AppText.body).copyWith(
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(label, style: style)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(value, style: style),
            ),
          ),
        ],
      ),
    );
  }
}

/// Loads [load] and rebuilds on [reloadKey] changes, with waiting/error
/// states handled once for every report.
class _ReportLoader<T> extends StatefulWidget {
  final Object reloadKey;
  final Future<T> Function() load;
  final Widget Function(T data) builder;

  const _ReportLoader({
    required this.reloadKey,
    required this.load,
    required this.builder,
  });

  @override
  State<_ReportLoader<T>> createState() => _ReportLoaderState<T>();
}

class _ReportLoaderState<T> extends State<_ReportLoader<T>> {
  late Future<T> _future = widget.load();

  @override
  void didUpdateWidget(covariant _ReportLoader<T> old) {
    super.didUpdateWidget(old);
    if (old.reloadKey != widget.reloadKey) _future = widget.load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const AppSkeletonList(rows: 4);
        }
        if (snap.hasError) {
          return AppErrorState(
            title: context.l10n.reportsLoadFailed,
            error: snap.error,
            onRetry: () => setState(() {
              _future = widget.load();
            }),
          );
        }
        return widget.builder(snap.data as T);
      },
    );
  }
}

// ── Day book ────────────────────────────────────────────────────────────────

class DayBookScreen extends StatefulWidget {
  const DayBookScreen({super.key});

  @override
  State<DayBookScreen> createState() => _DayBookScreenState();
}

class _DayBookScreenState extends State<DayBookScreen> {
  DateTime _date = DateTime.now();

  bool get _isToday => _day(_date) == _day(DateTime.now());

  void _shift(int days) =>
      setState(() => _date = _date.add(Duration(days: days)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!canDo(ShopJob.reports)) return AskOwnerPage(title: l10n.moreDayBook);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: l10n.moreDayBook),
      body: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: l10n.dayBookPrevious,
                onPressed: () => _shift(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  _isToday
                      ? '${l10n.today}, ${DateFormat('dd MMM', context.dateLocale).format(_date)}'
                      : DateFormat(
                          'EEE, dd MMM yyyy',
                          context.dateLocale,
                        ).format(_date),
                  textAlign: TextAlign.center,
                  style: AppText.subtitle,
                ),
              ),
              IconButton(
                tooltip: l10n.dayBookNext,
                onPressed: _isToday ? null : () => _shift(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Expanded(
            child: _ReportLoader<DayBook>(
              reloadKey: _day(_date),
              load: () => DatabaseHelper.instance.dayBook(_day(_date)),
              builder: (book) => _DayBookBody(book: book),
            ),
          ),
        ],
      ),
    );
  }
}

/// One line of the day: a bill, a credit note, an expense or supplier money.
typedef _DayEntry = ({
  DateTime at,

  /// False when only the day is known.
  bool timed,
  AppLineIcons icon,
  String title,
  String sub,
  double amount,

  /// Unpaid part of a bill; null for credit notes and expenses.
  double? due,
});

class _DayBookBody extends StatelessWidget {
  final DayBook book;

  const _DayBookBody({required this.book});

  List<_DayEntry> _entries(BuildContext context, AppLocalizations l10n) {
    return <_DayEntry>[
      for (final b in book.bills)
        () {
          final credit = b['document_type'] == 'credit_note';
          final number = '${b['bill_number']}';
          final customer = (b['customer_name'] as String? ?? '').trim();
          final document = credit
              ? l10n.dayBookCreditNote(number)
              : l10n.dayBookBill(number);
          return (
            at: DateTime.parse(b['created_at'] as String),
            timed: true,
            icon: AppLineIcons.bills,
            title: customer.isEmpty ? document : customer,
            sub: customer.isEmpty ? '' : document,
            amount: (b['total_amount'] as num).toDouble(),
            due: credit ? null : (b['balance_due'] as num?)?.toDouble() ?? 0,
          );
        }(),
      for (final e in book.expenses)
        (
          at: e.date,
          timed: true,
          icon: AppLineIcons.expenses,
          title: expenseCategoryLabel(context, e.category),
          sub: [
            l10n.dayBookExpense,
            expenseMethodLabel(context, e.paymentMethod),
            ?e.notes,
          ].join(' · '),
          amount: -e.amount,
          due: null,
        ),
      for (final e in book.supplierMoney)
        (
          at: e.date,
          timed: false,
          icon: AppLineIcons.purchases,
          title: e.party.isEmpty ? l10n.itemsSectionSupplier : e.party,
          sub: [
            e.amount < 0
                ? l10n.dayBookSupplierPaid
                : l10n.dayBookSupplierRefund,
            supplierMethodLabel(context, e.method),
            if (e.reference.isNotEmpty) e.reference,
          ].join(' · '),
          amount: e.amount,
          due: null,
        ),
    ]..sort((a, b) => a.at.compareTo(b.at));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final entries = _entries(context, l10n);
    final methods = [
      for (final m in book.paymentsByMethod.entries)
        '${paymentMethodLabel(m.key)} ${rupees(m.value)}',
      if (book.supplierRefunds > 0)
        '${l10n.dayBookSupplierRefund} ${rupees(book.supplierRefunds)}',
    ].join(' · ');
    final large = AppText.isLarge(context);
    final cameIn = _FlowCard(
      key: const ValueKey('day-book-in'),
      label: l10n.dayBookCameIn,
      amount: book.cameIn,
      detail: methods,
      color: AppColors.successOf(context),
      background: AppColors.successSoftOf(context),
    );
    final wentOut = _FlowCard(
      key: const ValueKey('day-book-out'),
      label: l10n.dayBookWentOut,
      amount: book.wentOut,
      detail: book.paidToSuppliers > 0
          ? '${l10n.expenses} ${rupees(book.totalExpenses)} · '
                '${l10n.dayBookSuppliers} ${rupees(book.paidToSuppliers)}'
          : l10n.expenses,
      color: AppColors.dangerOf(context),
      background: AppColors.dangerSoftOf(context),
    );

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          sliver: SliverList.list(
            children: [
              if (large) ...[
                cameIn,
                const SizedBox(height: AppSpacing.md),
                wentOut,
              ] else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cameIn),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: wentOut),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Line(l10n.dayBookSales, rupees(book.sales)),
                    _Line(
                      l10n.dayBookCash,
                      book.netCash < 0
                          ? signedRupees(book.netCash)
                          : rupees(book.netCash),
                      bold: true,
                      color: book.netCash < 0
                          ? AppColors.dangerOf(context)
                          : null,
                    ),
                    Text(l10n.dayBookCashHint, style: AppText.caption),
                  ],
                ),
              ),
              if (book.suppliersHidden) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.dayBookNoSuppliers,
                  key: const ValueKey('day-book-no-suppliers'),
                  style: AppText.footnote.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
        if (entries.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: AppEmptyState(art: AppArts.bills, title: l10n.dayBookEmpty),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            sliver: SliverList.separated(
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, i) => _DayEntryRow(entry: entries[i]),
            ),
          ),
      ],
    );
  }
}

/// Money that came in or went out, in its own colour.
class _FlowCard extends StatelessWidget {
  final String label;
  final double amount;
  final String detail;
  final Color color;
  final Color background;

  const _FlowCard({
    super.key,
    required this.label,
    required this.amount,
    required this.detail,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.lgRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.footnote.copyWith(color: muted)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                rupees(amount),
                style: AppText.title2.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppText.tabular,
                ),
              ),
            ),
            if (detail.isNotEmpty)
              Text(detail, style: AppText.footnote.copyWith(color: muted)),
          ],
        ),
      ),
    );
  }
}

class _DayEntryRow extends StatelessWidget {
  final _DayEntry entry;

  const _DayEntryRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final due = entry.due;
    // A bill is money owed until paid, so it shows no plus sign.
    final (status, statusColor) = switch (due) {
      null => (null, null),
      <= 0.009 => (l10n.paid, AppColors.successOf(context)),
      _ when due >= entry.amount - 0.009 => (
        l10n.unpaid,
        AppColors.dangerOf(context),
      ),
      _ => (l10n.dayBookPartPaid(rupees(due)), AppColors.warningOf(context)),
    };
    final muted = AppColors.secondaryLabelOf(context);
    final time = DateFormat('h:mm a').format(entry.at);
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          AppLineIcon(entry.icon),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.title, style: AppText.subtitle),
                Text(
                  [
                    if (entry.sub.isNotEmpty) entry.sub,
                    if (entry.timed) time,
                  ].join(' · '),
                  style: AppText.footnote.copyWith(color: muted),
                ),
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
                    entry.amount < 0
                        ? signedRupees(entry.amount)
                        : rupees(entry.amount),
                    style: AppText.subtitle.copyWith(
                      fontFeatures: AppText.tabular,
                    ),
                  ),
                ),
                if (status != null)
                  Text(
                    status,
                    textAlign: TextAlign.end,
                    style: AppText.footnote.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Profit & loss ───────────────────────────────────────────────────────────

class ProfitLossScreen extends StatefulWidget {
  /// Opens on these dates; the arrows then move month by month.
  final ReportPeriod? period;

  const ProfitLossScreen({super.key, this.period});

  @override
  State<ProfitLossScreen> createState() => _ProfitLossScreenState();
}

class _ProfitLossScreenState extends State<ProfitLossScreen> {
  late ReportPeriod? _period = widget.period;
  late DateTime _month = switch (_period) {
    null => DateTime(DateTime.now().year, DateTime.now().month),
    final p => DateTime(
      DateTime.parse(p.from).year,
      DateTime.parse(p.from).month,
    ),
  };

  void _show(DateTime month) => setState(() {
    _period = null;
    _month = month;
  });

  @override
  Widget build(BuildContext context) {
    final period = _period;
    final from = period?.from ?? _day(_month);
    final to = period?.to ?? _lastDay(_month);
    final isCurrent =
        _month.year == DateTime.now().year &&
        _month.month == DateTime.now().month;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: 'Profit & loss'),
      body: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => _show(DateTime(_month.year, _month.month - 1)),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  period == null
                      ? DateFormat(
                          'MMMM yyyy',
                          context.dateLocale,
                        ).format(_month)
                      : _periodText(period, context.dateLocale),
                  textAlign: TextAlign.center,
                  style: AppText.subtitle,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: isCurrent
                    ? null
                    : () => _show(DateTime(_month.year, _month.month + 1)),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Expanded(
            child: _ReportLoader<ProfitAndLoss>(
              reloadKey: (from, to),
              load: () =>
                  DatabaseHelper.instance.profitAndLoss(from: from, to: to),
              builder: (pl) => ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.xxxl,
                ),
                children: [
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Line(
                          'Sales (excl. GST, net of returns)',
                          rupees(pl.sales),
                        ),
                        _Line(
                          'Cost of goods sold',
                          '-${rupees(pl.costOfGoods)}',
                        ),
                        if (pl.salesWithoutCost > 0)
                          _Line(
                            'Sales with no cost price (left out of profit)',
                            '-${rupees(pl.salesWithoutCost)}',
                          ),
                        const Divider(),
                        _Line(
                          'Gross profit',
                          signedRupees(pl.grossProfit),
                          bold: true,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (final e in pl.expensesByCategory.entries)
                          _Line(e.key, '-${rupees(e.value)}'),
                        if (pl.expensesByCategory.isEmpty)
                          Text('No expenses recorded', style: AppText.caption),
                        const Divider(),
                        _Line(
                          'Net profit',
                          signedRupees(pl.netProfit),
                          bold: true,
                          color: pl.netProfit < 0
                              ? AppColors.dangerOf(context)
                              : AppColors.successOf(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    [
                      if (pl.gstCollected > 0.005)
                        'GST collected ${rupees(pl.gstCollected)} is owed to '
                            'the government, so it is left out above.',
                      'Cost uses the cost price saved on each bill.',
                    ].join(' '),
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Receivables ageing ──────────────────────────────────────────────────────

class ReceivablesScreen extends StatelessWidget {
  final bool overdueOnly;
  final NeedsActionWorkspace? workspace;
  const ReceivablesScreen({
    super.key,
    this.overdueOnly = false,
    this.workspace,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: overdueOnly ? 'Overdue dues' : 'Dues ageing'),
      body: _ReportLoader<List<AgeingRow>>(
        reloadKey: 0,
        load: () async {
          final rows = workspace == null
              ? await DatabaseHelper.instance.receivablesAgeing()
              : await workspace!.read(
                  DatabaseHelper.instance.receivablesAgeing,
                );
          return overdueOnly ? overdueAgeingRows(rows) : rows;
        },
        builder: (rows) {
          final totals = List<double>.generate(
            4,
            (i) => rows.fold(0.0, (s, r) => s + r.buckets[i]),
          );
          final grand = totals.fold(0.0, (s, v) => s + v);
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            itemCount: rows.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Line('Customers owe you', rupees(grand), bold: true),
                        for (var b = overdueOnly ? 2 : 0; b < 4; b++)
                          _Line(
                            DatabaseReports.ageingBuckets[b],
                            rupees(totals[b]),
                            color: b >= 2 && totals[b] > 0
                                ? AppColors.dangerOf(context)
                                : null,
                          ),
                        if (rows.isEmpty)
                          Text('Nothing is due. 🎉', style: AppText.caption),
                      ],
                    ),
                  ),
                );
              }
              final row = rows[i - 1];
              final oldest = row.buckets.lastIndexWhere((v) => v > 0.005);
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(row.customerName),
                subtitle: Text(
                  [
                    if (row.customerPhone != null &&
                        row.customerPhone!.isNotEmpty)
                      row.customerPhone!,
                    'oldest ${DatabaseReports.ageingBuckets[oldest]}',
                  ].join(' · '),
                ),
                trailing: Text(
                  rupees(row.total),
                  style: AppText.subtitle.copyWith(
                    color: oldest >= 2 ? AppColors.dangerOf(context) : null,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ── Stock valuation ─────────────────────────────────────────────────────────

class StockValueScreen extends StatelessWidget {
  const StockValueScreen({super.key});

  static String _qty(double q) =>
      q.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: 'Stock value'),
      body: _ReportLoader<List<StockValueRow>>(
        reloadKey: 0,
        load: DatabaseHelper.instance.stockValuation,
        builder: (rows) {
          final cost = rows.fold(0.0, (s, r) => s + r.costValue);
          final sale = rows.fold(0.0, (s, r) => s + r.saleValue);
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            itemCount: rows.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Line('Stock at cost', rupees(cost), bold: true),
                        _Line('At selling price', rupees(sale)),
                        _Line(
                          'Expected margin',
                          signedRupees(roundMoney(sale - cost)),
                        ),
                        Text(
                          '${rows.length} products with nonzero stock. Cost '
                          'includes any nonrecoverable purchase GST.',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                );
              }
              final row = rows[i - 1];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(row.name),
                subtitle: Text(
                  [
                    '${_qty(row.quantity)} ${row.unit ?? ''}'.trim(),
                    ?row.category,
                  ].join(' · '),
                ),
                trailing: Text(rupees(row.costValue), style: AppText.subtitle),
              );
            },
          );
        },
      ),
    );
  }
}

// ── GSTR-1 ──────────────────────────────────────────────────────────────────

class Gstr1Screen extends StatefulWidget {
  const Gstr1Screen({super.key});

  @override
  State<Gstr1Screen> createState() => _Gstr1ScreenState();
}

class _Gstr1ScreenState extends State<Gstr1Screen> {
  // GSTR-1 is filed for the previous month, so start there.
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month - 1);
  bool _sharing = false;

  Future<(ShopProfile?, Gstr1Export?)> _load() async {
    final db = DatabaseHelper.instance;
    final shop = await db.getShopProfile();
    if (shop == null || !shop.gstRegistered) return (shop, null);
    final last = DateTime(_month.year, _month.month + 1, 0);
    final bills = await db.getBillsBetween(
      _day(_month),
      _day(last),
      includeCancelled: true,
    );
    return (
      shop,
      Gstr1Export(shop: shop, bills: bills, itemHsn: await db.itemHsnCodes()),
    );
  }

  Future<void> _share(Gstr1Export export) async {
    setState(() => _sharing = true);
    try {
      await export.share(_month);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export: ${friendlyError(error)}')),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: 'GSTR-1'),
      body: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy').format(_month),
                  textAlign: TextAlign.center,
                  style: AppText.subtitle,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: isCurrent
                    ? null
                    : () => setState(
                        () => _month = DateTime(_month.year, _month.month + 1),
                      ),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Expanded(
            child: _ReportLoader<(ShopProfile?, Gstr1Export?)>(
              reloadKey: _day(_month),
              load: _load,
              builder: (data) {
                final export = data.$2;
                if (export == null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: Text(
                        'GSTR-1 is for shops on the regular GST scheme. Set '
                        'your GSTIN and scheme in More → Store Profile.',
                        textAlign: TextAlign.center,
                        style: AppText.caption,
                      ),
                    ),
                  );
                }
                final t = export.totals();
                final sheets = export.sheets();
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xxxl,
                  ),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Line('Taxable value', rupees(t.taxable), bold: true),
                          _Line('IGST', rupees(t.igst)),
                          _Line('CGST', rupees(t.cgst)),
                          _Line('SGST', rupees(t.sgst)),
                          const Divider(),
                          _Line(
                            'Total tax',
                            rupees(roundMoney(t.igst + t.cgst + t.sgst)),
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Workbook sheets', style: AppText.label),
                          for (final e in sheets.entries)
                            _Line(e.key, '${e.value.length - 1} rows'),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.icon(
                      key: const ValueKey('gstr1-export'),
                      onPressed: _sharing || export.bills.isEmpty
                          ? null
                          : () => _share(export),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: Text(
                        export.bills.isEmpty
                            ? 'No bills this month'
                            : 'Export Excel for your CA',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Laid out like the GST offline tool (b2b, b2cl, b2cs, '
                      'cdnr, hsn, docs). Have your CA review it before '
                      'filing. Cess, exports and e-commerce sales are not '
                      'included.',
                      style: AppText.caption,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Expiring stock ──────────────────────────────────────────────────────────

class ExpiringStockScreen extends StatefulWidget {
  final int initialDays;
  final NeedsActionWorkspace? workspace;
  const ExpiringStockScreen({super.key, this.initialDays = 30, this.workspace});

  @override
  State<ExpiringStockScreen> createState() => _ExpiringStockScreenState();
}

class _ExpiringStockScreenState extends State<ExpiringStockScreen> {
  late int _days = widget.initialDays;
  int _reload = 0;

  static String _qty(double q) =>
      q == q.roundToDouble() ? q.toStringAsFixed(0) : q.toStringAsFixed(2);

  Future<void> _writeOff(ExpiringBatch batch) async {
    try {
      await widget.workspace?.verify();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
      return;
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Write off expired stock?'),
        content: Text(
          'Removes ${_qty(batch.quantity)} ${batch.unit ?? ''} of '
          '${batch.productName} from stock, recorded as "Expired".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Write off'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await widget.workspace?.verify();
      await DatabaseHelper.instance.adjustStock(
        batch.productId,
        expectedScope: widget.workspace?.scope,
        delta: -batch.quantity,
        note: [
          'Expired',
          if (batch.batchNo != null) 'batch ${batch.batchNo}',
          DateFormat('dd MMM yyyy').format(batch.expiry),
        ].join(' · '),
      );
      if (!mounted) return;
      setState(() => _reload++);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: 'Expiring stock'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 days')),
                ButtonSegment(value: 30, label: Text('30 days')),
                ButtonSegment(value: 90, label: Text('90 days')),
              ],
              selected: {_days},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _days = v.first),
            ),
          ),
          Expanded(
            child: _ReportLoader<List<ExpiringBatch>>(
              reloadKey: '$_days-$_reload',
              load: () => widget.workspace == null
                  ? DatabaseHelper.instance.expiringStock(days: _days)
                  : widget.workspace!.read(
                      () => expiringAlertBatches(days: _days),
                    ),
              builder: (batches) => batches.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.event_available_outlined,
                      title: 'Nothing expiring',
                      message:
                          'Add an expiry date when you enter a purchase to '
                          'see stock here before it expires.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: batches.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final b = batches[i];
                        final expired = b.isExpired(today);
                        final daysLeft = b.expiry
                            .difference(
                              DateTime(today.year, today.month, today.day),
                            )
                            .inDays;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(b.productName),
                          subtitle: Text(
                            [
                              '${_qty(b.quantity)} ${b.unit ?? ''}'.trim(),
                              if (b.batchNo != null) 'Batch ${b.batchNo}',
                              expired
                                  ? 'Expired ${DateFormat('d MMM yyyy', context.dateLocale).format(b.expiry)}'
                                  : daysLeft == 0
                                  ? 'Expires today'
                                  : 'Expires in $daysLeft days',
                            ].join(' · '),
                            style: AppText.caption.copyWith(
                              color: expired || daysLeft <= 7
                                  ? AppColors.dangerOf(context)
                                  : null,
                            ),
                          ),
                          trailing: expired
                              ? TextButton(
                                  onPressed: () => _writeOff(b),
                                  child: const Text('Write off'),
                                )
                              : null,
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Month picker shared by monthly reports ─────────────────────────────────

class _MonthBar extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChanged;

  const _MonthBar({required this.month, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
    return Row(
      children: [
        IconButton(
          tooltip: 'Previous month',
          onPressed: () => onChanged(DateTime(month.year, month.month - 1)),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            DateFormat('MMMM yyyy').format(month),
            textAlign: TextAlign.center,
            style: AppText.subtitle,
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          onPressed: isCurrent
              ? null
              : () => onChanged(DateTime(month.year, month.month + 1)),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

String _lastDay(DateTime month) =>
    _day(DateTime(month.year, month.month + 1, 0));

Future<void> _shareSheet(
  String fileName,
  String sheetName,
  List<List<Object?>> rows,
) async {
  final book = xl.Excel.createExcel();
  final defaultSheet = book.getDefaultSheet();
  final sheet = book[sheetName];
  for (final row in rows) {
    sheet.appendRow([
      for (final cell in row)
        cell is num
            ? xl.DoubleCellValue(cell.toDouble())
            : xl.TextCellValue('${cell ?? ''}'),
    ]);
  }
  if (defaultSheet != null && defaultSheet != sheetName) {
    book.delete(defaultSheet);
  }
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(book.encode()!);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], subject: fileName),
  );
}

// ── Purchase register ───────────────────────────────────────────────────────

class PurchaseRegisterScreen extends StatefulWidget {
  const PurchaseRegisterScreen({super.key});

  @override
  State<PurchaseRegisterScreen> createState() => _PurchaseRegisterScreenState();
}

class _PurchaseRegisterScreenState extends State<PurchaseRegisterScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<PurchaseRow> _rows = const [];

  static String _qty(double q) =>
      q == q.roundToDouble() ? q.toStringAsFixed(0) : q.toStringAsFixed(2);

  Future<void> _export() async {
    try {
      await _shareSheet(
        'Purchases_${DateFormat('MMM-yyyy').format(_month)}.xlsx',
        'Purchases',
        [
          [
            'Date',
            'Product',
            'Supplier',
            'Quantity',
            'Unit',
            'Unit cost',
            'Amount',
            'Batch',
            'Expiry',
          ],
          for (final r in _rows.reversed)
            [
              DateFormat('dd-MM-yyyy').format(r.date),
              r.productName,
              r.supplier ?? '',
              r.quantity,
              r.unit ?? '',
              r.unitCost,
              r.amount,
              r.batchNo ?? '',
              r.expiry == null
                  ? ''
                  : DateFormat('dd-MM-yyyy').format(r.expiry!),
            ],
        ],
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(
        title: 'Purchases',
        actions: [
          IconButton(
            tooltip: 'Export to Excel',
            onPressed: _rows.isEmpty ? null : _export,
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          _MonthBar(
            month: _month,
            onChanged: (m) => setState(() => _month = m),
          ),
          Expanded(
            child: _ReportLoader<List<PurchaseRow>>(
              reloadKey: _day(_month),
              load: () async {
                final rows = await DatabaseHelper.instance.purchaseRegister(
                  from: _day(_month),
                  to: _lastDay(_month),
                );
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() => _rows = rows);
                });
                return rows;
              },
              builder: (rows) {
                if (rows.isEmpty) {
                  return const AppEmptyState(
                    icon: Icons.shopping_cart_outlined,
                    title: 'No purchases this month',
                    message: 'Stock added through purchases shows up here.',
                  );
                }
                final billed = rows.where((r) => r.fromBill);
                final total = billed.fold(0.0, (s, r) => s + r.amount);
                final added = roundMoney(
                  rows.fold(0.0, (s, r) => s + r.amount) - total,
                );
                final suppliers = <String, double>{};
                for (final r in billed) {
                  final key = r.supplier ?? 'No supplier';
                  suppliers[key] = (suppliers[key] ?? 0) + r.amount;
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xxxl,
                  ),
                  itemCount: rows.length + 1,
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: AppCard(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Line(
                                'Bought this month',
                                rupees(roundMoney(total)),
                                bold: true,
                              ),
                              for (final e in suppliers.entries)
                                _Line(e.key, rupees(roundMoney(e.value))),
                              if (added > 0.005)
                                _Line(
                                  '${context.l10n.reportsStockAdded} · ${context.l10n.reportsNoBill}',
                                  rupees(added),
                                ),
                              Text(
                                'At purchase cost, without GST.',
                                style: AppText.caption,
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final r = rows[i - 1];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(r.productName),
                      subtitle: Text(
                        [
                          DateFormat(
                            'd MMM yyyy',
                            context.dateLocale,
                          ).format(r.date),
                          '${_qty(r.quantity)} ${r.unit ?? ''} × '
                              '${rupees(r.unitCost)}',
                          ?r.supplier,
                          if (!r.fromBill) context.l10n.reportsNoBill,
                          if (r.batchNo != null) 'Batch ${r.batchNo}',
                          if (r.expiry != null)
                            'Exp ${DateFormat('MMM yy').format(r.expiry!)}',
                        ].join(' · '),
                        style: AppText.caption,
                      ),
                      trailing: Text(rupees(r.amount), style: AppText.subtitle),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Monthly tax summary ─────────────────────────────────────────────────────

class TaxSummaryScreen extends StatefulWidget {
  const TaxSummaryScreen({super.key});

  @override
  State<TaxSummaryScreen> createState() => _TaxSummaryScreenState();
}

class _TaxSummaryScreenState extends State<TaxSummaryScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  static String _rate(double r) =>
      r == r.roundToDouble() ? '${r.toStringAsFixed(0)}%' : '$r%';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: 'Tax summary'),
      body: Column(
        children: [
          _MonthBar(
            month: _month,
            onChanged: (m) => setState(() => _month = m),
          ),
          Expanded(
            child: _ReportLoader<List<TaxRateRow>>(
              reloadKey: _day(_month),
              load: () => DatabaseHelper.instance.taxSummary(
                from: _day(_month),
                to: _lastDay(_month),
              ),
              builder: (rows) {
                if (rows.isEmpty) {
                  return const AppEmptyState(
                    icon: Icons.percent_rounded,
                    title: 'No sales this month',
                  );
                }
                double sum(double Function(TaxRateRow r) f) =>
                    roundMoney(rows.fold(0.0, (s, r) => s + f(r)));
                final taxable = sum((r) => r.taxable);
                final cgst = sum((r) => r.cgst);
                final sgst = sum((r) => r.sgst);
                final igst = sum((r) => r.igst);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xxxl,
                  ),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Line('Taxable sales', rupees(taxable), bold: true),
                          _Line('CGST', rupees(cgst)),
                          _Line('SGST', rupees(sgst)),
                          _Line('IGST', rupees(igst)),
                          const Divider(),
                          _Line(
                            'Output tax',
                            rupees(roundMoney(cgst + sgst + igst)),
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('By GST rate', style: AppText.label),
                    for (final r in rows)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          r.rate == 0 ? 'Nil / exempt' : 'GST ${_rate(r.rate)}',
                        ),
                        subtitle: Text(
                          [
                            'Taxable ${rupees(r.taxable)}',
                            if (r.cgst != 0) 'CGST ${rupees(r.cgst)}',
                            if (r.sgst != 0) 'SGST ${rupees(r.sgst)}',
                            if (r.igst != 0) 'IGST ${rupees(r.igst)}',
                          ].join(' · '),
                          style: AppText.caption,
                        ),
                        trailing: Text(rupees(r.tax), style: AppText.subtitle),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Sales net of credit notes. This is the tax you '
                      'collected (output tax); purchase GST (input credit) '
                      'is not tracked in Storely, so check it with your CA.',
                      style: AppText.caption,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
