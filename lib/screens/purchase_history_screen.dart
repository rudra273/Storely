import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/purchase_bill.dart';
import '../models/purchase_document.dart';
import '../models/party.dart';
import '../services/api/api_client.dart';
import '../services/cloud_service.dart';
import '../theme/app_theme.dart';
import '../utils/decimal_text.dart';
import '../utils/money.dart';
import 'parties_screen.dart' show PartyDetailScreen;
import 'products_screen.dart' show openNewPurchaseFlow;
import 'purchases/purchase_widgets.dart';
import 'supplier_payments_screen.dart';

class PurchaseHistoryScreen extends StatefulWidget {
  final bool? isCloudLinkedOverride;

  const PurchaseHistoryScreen({super.key, this.isCloudLinkedOverride});

  @override
  State<PurchaseHistoryScreen> createState() => _PurchaseHistoryScreenState();
}

enum _PurchaseFilter {
  all,
  toPay,
  overdue,
  returned;

  String label(AppLocalizations l10n) => switch (this) {
    all => l10n.purFilterAll,
    toPay => l10n.purFilterToPay,
    overdue => l10n.purFilterOverdue,
    returned => l10n.purReturned,
  };
}

/// Every purchase, newest first, and the suppliers the shop owes.
typedef _Purchases = ({
  List<PurchaseDocument> documents,
  List<_SupplierToPay> suppliers,
});

/// A supplier the shop owes. [purchases] are those not fully paid, and are
/// empty when only an opening balance is owed.
typedef _SupplierToPay = ({
  Party party,
  double amount,
  List<PurchaseDocument> purchases,
});

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  late Future<_Purchases> _purchases;
  final _search = TextEditingController();
  _PurchaseFilter _filter = _PurchaseFilter.all;

  @override
  void initState() {
    super.initState();
    _purchases = _load();
    CloudService.instance.state.addListener(_cloudChanged);
    _search.addListener(_searchChanged);
  }

  bool get _allowed =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  /// The totals and the search need every purchase.
  Future<_Purchases> _load() async {
    if (!_allowed) {
      return (
        documents: const <PurchaseDocument>[],
        suppliers: const <_SupplierToPay>[],
      );
    }
    final db = DatabaseHelper.instance;
    final documents = await db.getPurchaseDocuments(limit: -1);
    // Counts payments still waiting to sync, so nobody is paid twice.
    final dues = await db.supplierDues();
    final parties = {
      if (dues.rows.isNotEmpty)
        for (final party in await db.getParties(type: PartyType.supplier))
          party.id: party,
    };
    return (
      documents: documents,
      suppliers: [
        for (final due in dues.rows)
          if (parties[due.partyId] case final party?)
            (
              party: party,
              amount: due.amount,
              purchases: [
                for (final purchase in documents)
                  if (purchase.supplierUuid == party.uuid &&
                      purchaseOwedPaise(purchase) > BigInt.zero)
                    purchase,
              ],
            ),
      ],
    );
  }

  void _searchChanged() => setState(() {});

  void _cloudChanged() {
    if (mounted) {
      setState(() {
        _purchases = _load();
      });
    }
  }

  @override
  void dispose() {
    CloudService.instance.state.removeListener(_cloudChanged);
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _purchases = next;
    });
    try {
      await next;
    } catch (_) {
      // The list shows the failure with a way to try again.
    }
  }

  bool _matches(PurchaseDocument purchase) {
    final filtered = switch (_filter) {
      _PurchaseFilter.all => true,
      _PurchaseFilter.toPay => purchaseOwedPaise(purchase) > BigInt.zero,
      _PurchaseFilter.overdue => purchaseDaysLate(purchase) > 0,
      _PurchaseFilter.returned => purchase.returns.isNotEmpty,
    };
    if (!filtered) return false;
    final query = _search.text.trim().toLowerCase();
    return query.isEmpty ||
        (purchase.supplier ?? context.l10n.purNoSupplier)
            .toLowerCase()
            .contains(query) ||
        (purchase.invoiceNumber?.toLowerCase().contains(query) ?? false) ||
        purchase.items.any(
          (item) =>
              (item['product_name'] as String).toLowerCase().contains(query),
        );
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _refresh();
  }

  Future<void> _open(PurchaseDocument document) => _push(
    _PurchaseDetails(
      document: document,
      isCloudLinkedOverride: widget.isCloudLinkedOverride,
    ),
  );

  /// Payments go against purchases, so an opening balance alone opens the
  /// supplier's own page.
  Future<void> _pay(_SupplierToPay supplier) => _push(
    supplier.purchases.isEmpty
        ? PartyDetailScreen(partyId: supplier.party.id!)
        : SupplierPaymentsScreen(
            supplier: supplier.party,
            isCloudLinkedOverride: widget.isCloudLinkedOverride,
          ),
  );

  Future<void> _newPurchase() async {
    await openNewPurchaseFlow(context);
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: navyAppBar(title: l10n.storePurchases),
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      // An empty list has its own button in the middle.
      floatingActionButton: _allowed
          ? FutureBuilder<_Purchases>(
              future: _purchases,
              builder: (context, snapshot) =>
                  snapshot.data?.documents.isEmpty ?? true
                  ? const SizedBox.shrink()
                  : AppExtendedFab(
                      label: l10n.purNew,
                      extended: true,
                      onPressed: _newPurchase,
                    ),
            )
          : null,
      body: !_allowed
          ? AppEmptyState(
              icon: Icons.lock_outline_rounded,
              title: l10n.purOwnersOnly,
            )
          : FutureBuilder<_Purchases>(
              future: _purchases,
              builder: (context, snapshot) {
                final purchases = snapshot.data;
                if (snapshot.hasError) {
                  return AppErrorState(
                    title: l10n.purLoadFailed,
                    error: snapshot.error,
                    onRetry: _refresh,
                  );
                }
                if (purchases == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (purchases.documents.isEmpty &&
                    purchases.suppliers.isEmpty) {
                  return AppEmptyState(
                    art: AppArts.purchases,
                    title: l10n.purEmpty,
                    message: l10n.purEmptyHint,
                    actionLabel: l10n.purNew,
                    onAction: _newPurchase,
                  );
                }
                return _list(purchases);
              },
            ),
    );
  }

  Widget _list(_Purchases purchases) {
    final l10n = context.l10n;
    final months = <String, List<PurchaseDocument>>{};
    for (final purchase in purchases.documents.where(_matches)) {
      final month = purchase.date.length < 7
          ? purchase.date
          : purchase.date.substring(0, 7);
      (months[month] ??= []).add(purchase);
    }
    const side = EdgeInsets.symmetric(horizontal: AppSpacing.lg);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          if (purchases.suppliers.isNotEmpty)
            SliverToBoxAdapter(
              child: _SuppliersToPay(
                suppliers: purchases.suppliers,
                onPay: _pay,
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            sliver: SliverList.list(
              children: [
                _MonthBought(purchases.documents),
                const SizedBox(height: AppSpacing.md),
                AppSearchBar(
                  controller: _search,
                  hint: l10n.purSearch,
                  clearTooltip: l10n.purClearSearch,
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: side,
              child: Row(
                children: [
                  for (final filter in _PurchaseFilter.values) ...[
                    AppFilterChip(
                      label: filter.label(l10n),
                      selected: _filter == filter,
                      onTap: () => setState(() => _filter = filter),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          ),
          if (months.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: AppEmptyState(
                art: AppArts.search,
                title: l10n.purNothing,
                message: l10n.purNothingHint,
              ),
            ),
          for (final MapEntry(key: month, value: rows) in months.entries) ...[
            SliverToBoxAdapter(
              child: _MonthHeading(
                month: month,
                total: rows.fold(
                  BigInt.zero,
                  (sum, p) => p.isReversed ? sum : sum + purchaseTotalPaise(p),
                ),
              ),
            ),
            SliverPadding(
              padding: side,
              sliver: SliverListCard(
                itemCount: rows.length,
                itemBuilder: (_, i) => _PurchaseRow(rows[i]),
                onTap: (i) => _open(rows[i]),
              ),
            ),
          ],
          // Room to scroll the last row clear of the button.
          const SliverToBoxAdapter(
            child: SizedBox(height: AppSpacing.minTouch * 2),
          ),
        ],
      ),
    );
  }
}

/// A card for each supplier the shop owes, the most owed first.
class _SuppliersToPay extends StatelessWidget {
  final List<_SupplierToPay> suppliers;
  final ValueChanged<_SupplierToPay> onPay;
  const _SuppliersToPay({required this.suppliers, required this.onPay});

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.textScalerOf(context).scale(
      160,
    )).clamp(160.0, MediaQuery.sizeOf(context).width - AppSpacing.lg * 2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.md,
            children: [
              Text(
                context.l10n.purSuppliersToPay,
                style: AppText.headline.copyWith(
                  color: AppColors.labelOf(context),
                ),
              ),
              Text(
                rupees(suppliers.fold<double>(0, (sum, s) => sum + s.amount)),
                key: const ValueKey('suppliers-to-pay'),
                style: AppText.headline.copyWith(
                  color: AppColors.labelOf(context),
                  fontFeatures: AppText.tabular,
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          // Cards as tall as the tallest, so their buttons line up.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                for (final supplier in suppliers)
                  SizedBox(
                    width: width,
                    child: _SupplierCard(
                      supplier: supplier,
                      onPay: () => onPay(supplier),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SupplierCard extends StatelessWidget {
  final _SupplierToPay supplier;
  final VoidCallback onPay;
  const _SupplierCard({required this.supplier, required this.onPay});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final purchases = supplier.purchases;
    final late = purchases.fold(0, (most, p) {
      final days = purchaseDaysLate(p);
      return days > most ? days : most;
    });
    final due = [for (final p in purchases) ?DateTime.tryParse(p.dueDate ?? '')]
      ..sort();
    final name = supplier.party.name;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SupplierAvatar(name: name),
          const SizedBox(height: AppSpacing.sm),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.subheadline.copyWith(
              color: AppColors.labelOf(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              rupees(supplier.amount),
              style: AppText.title3.copyWith(fontFeatures: AppText.tabular),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          StatusPill(
            label: late > 0
                ? l10n.purDaysLate(late)
                : due.isEmpty
                ? l10n.purNoDueDate
                : l10n.purDueOn(
                    DateFormat('d MMM', context.dateLocale).format(due.first),
                  ),
            variant: late > 0
                ? PillVariant.unpaid
                : due.isEmpty
                ? PillVariant.neutral
                : PillVariant.warning,
          ),
          const Spacer(),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: Semantics(
              label: purchases.isEmpty
                  ? l10n.purViewWho(name)
                  : l10n.purPayTo(name),
              excludeSemantics: true,
              button: true,
              onTap: onPay,
              child: FilledButton(
                key: ValueKey('pay-${supplier.party.uuid}'),
                onPressed: onPay,
                child: Text(purchases.isEmpty ? l10n.purView : l10n.purPay),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What the shop bought this month, and in how many purchases.
class _MonthBought extends StatelessWidget {
  final List<PurchaseDocument> documents;
  const _MonthBought(this.documents);

  @override
  Widget build(BuildContext context) {
    final month = DateFormat('yyyy-MM').format(DateTime.now());
    final bought = [
      for (final p in documents)
        if (!p.isReversed && p.date.startsWith(month)) p,
    ];
    Widget figure(String label, String value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.subheadline.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
        Text(
          value,
          style: AppText.title3.copyWith(fontFeatures: AppText.tabular),
        ),
      ],
    );
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.xl,
          runSpacing: AppSpacing.sm,
          children: [
            figure(
              context.l10n.purBoughtMonth,
              purchasePaiseMoney(
                bought.fold(
                  BigInt.zero,
                  (sum, p) => sum + purchaseTotalPaise(p),
                ),
              ),
            ),
            figure(context.l10n.storePurchases, '${bought.length}'),
          ],
        ),
      ),
    );
  }
}

class _MonthHeading extends StatelessWidget {
  final String month;
  final BigInt total;
  const _MonthHeading({required this.month, required this.total});

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse('$month-01');
    final style = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              date == null
                  ? month
                  : DateFormat('MMMM yyyy', context.dateLocale).format(date),
              style: style,
            ),
          ),
          Text(
            purchasePaiseMoney(total),
            style: style.copyWith(fontFeatures: AppText.tabular),
          ),
        ],
      ),
    );
  }
}

class _PurchaseRow extends StatelessWidget {
  final PurchaseDocument purchase;
  const _PurchaseRow(this.purchase);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    final status = purchasePaymentStatus(context, purchase);
    final owed = purchaseOwedPaise(purchase);
    final total = purchaseTotalPaise(purchase);
    final sync = _syncNote(context, purchase.syncState);
    final amount = Text(
      purchasePaiseMoney(total),
      style: AppText.headline.copyWith(
        color: AppColors.labelOf(context),
        fontFeatures: AppText.tabular,
        decoration: purchase.isReversed ? TextDecoration.lineThrough : null,
      ),
    );
    final large = AppText.isLarge(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SupplierAvatar(name: purchase.supplier),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      purchase.supplier ?? l10n.purNoSupplier,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.headline.copyWith(
                        color: AppColors.labelOf(context),
                      ),
                    ),
                  ),
                  if (!large) ...[const SizedBox(width: AppSpacing.sm), amount],
                ],
              ),
              if (large) amount,
              Text(
                [
                  purchaseDayText(context, purchase.date),
                  if (purchase.invoiceNumber != null)
                    l10n.purBillNo(purchase.invoiceNumber!),
                ].join(' · '),
                style: muted,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusPill(label: status.label, variant: status.variant),
                  if (purchase.returns.isNotEmpty && !purchase.isReversed)
                    StatusPill(
                      label: l10n.purReturned,
                      variant: PillVariant.info,
                    ),
                  if (owed > BigInt.zero && owed != total)
                    Text(l10n.purLeft(purchasePaiseMoney(owed)), style: muted),
                  if (sync != null)
                    Text(
                      sync,
                      style: purchase.syncState == 'error'
                          ? muted.copyWith(color: AppColors.dangerOf(context))
                          : muted,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Said only while a purchase is not safely on the server.
String? _syncNote(BuildContext context, String state) => switch (state) {
  'synced' || 'local' => null,
  'error' => context.l10n.purSyncReview,
  _ => context.l10n.purSyncWaiting,
};

String _friendlyPurchaseError(BuildContext context, Object error) {
  if (error is ApiException) {
    return switch (error.code) {
      'payments_recorded' => context.l10n.purErrPayments,
      'stock_used' => context.l10n.purErrStockUsed,
      'returns_recorded' => context.l10n.purErrReturns,
      'purchase_reversed' => context.l10n.purErrReversed,
      'refund_method_required' => context.l10n.purErrRefund,
      _ => error.message,
    };
  }
  return friendlyError(error);
}

class _PurchaseDetails extends StatefulWidget {
  final PurchaseDocument document;
  final bool? isCloudLinkedOverride;

  const _PurchaseDetails({required this.document, this.isCloudLinkedOverride});

  @override
  State<_PurchaseDetails> createState() => _PurchaseDetailsState();
}

class _PurchaseDetailsState extends State<_PurchaseDetails> {
  late PurchaseDocument _document;
  bool _busy = false;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _document = widget.document;
  }

  bool get _isCloudLinked =>
      widget.isCloudLinkedOverride ??
      CloudService.instance.state.value.isCloudLinkedAdmin;

  Future<void> _reloadFromDb() async {
    final fresh = await DatabaseHelper.instance.getPurchaseDocumentByUuid(
      _document.uuid,
    );
    if (mounted && fresh != null) {
      setState(() => _document = fresh);
    }
  }

  Future<void> _openPaySupplier() async {
    final supplierUuid = _document.supplierUuid;
    if (supplierUuid == null || supplierUuid.isEmpty) return;
    final suppliers = await DatabaseHelper.instance.getParties(
      type: PartyType.supplier,
    );
    if (!mounted) return;
    final supplier =
        suppliers.where((party) => party.uuid == supplierUuid).firstOrNull ??
        Party(
          uuid: supplierUuid,
          type: PartyType.supplier,
          name: _document.supplier ?? context.l10n.itemsSectionSupplier,
        );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SupplierPaymentsScreen(
          supplier: supplier,
          initialPurchaseUuid: _document.uuid,
          isCloudLinkedOverride: widget.isCloudLinkedOverride,
        ),
      ),
    );
    await _reloadFromDb();
  }

  Future<void> _openRecordPaymentTermsDialog() async {
    final taxController = TextEditingController(text: _document.taxAmount);
    final chargesController = TextEditingController(
      text: _document.chargesAmount,
    );
    final discountController = TextEditingController(
      text: _document.discountAmount,
    );
    final hasRoundOff = purchasePaise(_document.roundOff) != BigInt.zero;
    final roundOffController = TextEditingController(
      text: hasRoundOff ? _document.roundOff : '',
    );
    final paidController = TextEditingController();
    String status = 'unpaid';
    String method = 'cash';
    DateTime? dueDate = _document.dueDate == null
        ? null
        : DateTime.tryParse(_document.dueDate!);
    String? dialogError;

    final payload = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          String day(DateTime d) => d.toIso8601String().substring(0, 10);
          return AlertDialog(
            title: Text(context.l10n.purTerms),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (dialogError != null) ...[
                    Text(
                      dialogError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: taxController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: context.l10n.purTaxField,
                    ),
                  ),
                  TextField(
                    controller: chargesController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: context.l10n.purOtherCharges,
                    ),
                  ),
                  TextField(
                    controller: discountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: context.l10n.purDiscountField,
                    ),
                  ),
                  TextField(
                    controller: roundOffController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: context.l10n.purRoundOffField,
                      helperText: context.l10n.purRoundOffHelp,
                      helperMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: InputDecoration(
                      labelText: context.l10n.purPayStatus,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'unpaid',
                        child: Text(context.l10n.unpaid),
                      ),
                      DropdownMenuItem(
                        value: 'partial',
                        child: Text(context.l10n.purPartPaid),
                      ),
                      DropdownMenuItem(
                        value: 'paid',
                        child: Text(context.l10n.paid),
                      ),
                    ],
                    onChanged: (v) =>
                        setDialogState(() => status = v ?? 'unpaid'),
                  ),
                  if (status == 'partial')
                    TextField(
                      controller: paidController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.l10n.purPaidNowAmount,
                      ),
                    ),
                  if (status == 'partial' || status == 'paid')
                    DropdownButtonFormField<String>(
                      initialValue: method,
                      decoration: InputDecoration(
                        labelText: context.l10n.purPayMethod,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'cash',
                          child: Text(context.l10n.cash),
                        ),
                        DropdownMenuItem(
                          value: 'upi',
                          child: Text(context.l10n.paymentUpi),
                        ),
                        DropdownMenuItem(
                          value: 'card',
                          child: Text(context.l10n.cardPayment),
                        ),
                        DropdownMenuItem(
                          value: 'bank_transfer',
                          child: Text(context.l10n.bankPayment),
                        ),
                        DropdownMenuItem(
                          value: 'online',
                          child: Text(context.l10n.purOnline),
                        ),
                      ],
                      onChanged: (v) =>
                          setDialogState(() => method = v ?? 'cash'),
                    ),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: dueDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() => dueDate = picked);
                      }
                    },
                    child: Text(
                      dueDate == null
                          ? context.l10n.purSetDue
                          : context.l10n.purDueDate(
                              purchaseDay(context, dueDate!),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.l10n.cancel),
              ),
              FilledButton(
                onPressed: () {
                  final tax = taxController.text.trim().isEmpty
                      ? '0'
                      : taxController.text.trim();
                  final charges = chargesController.text.trim().isEmpty
                      ? '0'
                      : chargesController.text.trim();
                  final discount = discountController.text.trim().isEmpty
                      ? '0'
                      : discountController.text.trim();
                  final roundOff = roundOffController.text.trim();
                  final decimalRe = RegExp(r'^\d+(\.\d{1,2})?$');
                  if (!RegExp(
                        r'^(-?\d{1,2}(\.\d{1,2})?)?$',
                      ).hasMatch(roundOff) ||
                      !decimalRe.hasMatch(tax) ||
                      !decimalRe.hasMatch(charges) ||
                      !decimalRe.hasMatch(discount)) {
                    setDialogState(
                      () => dialogError = context.l10n.purBadAmounts,
                    );
                    return;
                  }
                  if (status == 'partial') {
                    final paid = paidController.text.trim();
                    if (!decimalRe.hasMatch(paid) ||
                        decimalScaledInteger(paid, scale: 2) <= BigInt.zero) {
                      setDialogState(
                        () => dialogError = context.l10n.purBadPartial,
                      );
                      return;
                    }
                  }
                  Navigator.of(context).pop(<String, Object?>{
                    'tax_amount': tax,
                    'charges_amount': charges,
                    'discount_amount': discount,
                    // Only when there is one: an older server refuses it.
                    if (roundOff.isNotEmpty || hasRoundOff)
                      'round_off': roundOff.isEmpty ? '0' : roundOff,
                    'due_date': dueDate == null ? null : day(dueDate!),
                    'paid_in_full': status == 'paid',
                    if (status == 'partial')
                      'paid_now': paidController.text.trim(),
                    if (status == 'unpaid') 'paid_now': '0',
                    if (status == 'partial' || status == 'paid')
                      'payment_method': method,
                  });
                },
                child: Text(context.l10n.purSaveTerms),
              ),
            ],
          );
        },
      ),
    );
    taxController.dispose();
    chargesController.dispose();
    discountController.dispose();
    roundOffController.dispose();
    paidController.dispose();

    if (payload == null || !mounted) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await CloudService.instance.recordPurchasePaymentTerms(
        _document.uuid,
        payload,
      );
      await _reloadFromDb();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.purTermsSaved)));
      }
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = _friendlyPurchaseError(context, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openReturnItemsSheet() async {
    final returnableItems = _document.lineItems
        .where((i) => i.hasReturnableQuantity)
        .toList();
    if (returnableItems.isEmpty) return;

    final qtyControllers = {
      for (final item in returnableItems) item.uuid: TextEditingController(),
    };
    final reasonController = TextEditingController();
    final taxController = TextEditingController(text: '0.00');
    String refundMethod = 'cash';
    String? sheetError;

    BigInt balanceDueCents() {
      if (_document.isNotRecorded || _document.balanceDue == null) {
        return BigInt.zero;
      }
      return decimalScaledInteger(_document.balanceDue!, scale: 2);
    }

    BigInt computeReturnTotalCents() {
      var subtotal = BigInt.zero;
      for (final item in returnableItems) {
        final raw = qtyControllers[item.uuid]!.text.trim();
        if (raw.isEmpty) continue;
        if (!RegExp(r'^\d+(\.\d{1,4})?$').hasMatch(raw)) continue;
        subtotal += purchaseLineCents(raw, item.unitCost);
      }
      final taxRaw = taxController.text.trim();
      final taxCents = RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(taxRaw)
          ? decimalScaledInteger(taxRaw, scale: 2)
          : BigInt.zero;
      return subtotal + taxCents;
    }

    final payload = await showModalBottomSheet<Map<String, Object?>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final totalCents = computeReturnTotalCents();
          final dueCents = balanceDueCents();
          final needsRefundMethod =
              !_document.isNotRecorded &&
              totalCents > dueCents &&
              totalCents > BigInt.zero;
          final refundCents = needsRefundMethod
              ? totalCents - dueCents
              : BigInt.zero;
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l10n.purReturnTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (sheetError != null) ...[
                    Text(
                      sheetError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  for (final item in returnableItems) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productName,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                context.l10n.purReturnable(
                                  '${item.returnableQuantity} ${item.unitName ?? ''}'
                                      .trim(),
                                  purchaseMoney(item.unitCost),
                                ),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: qtyControllers[item.uuid],
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: context.l10n.purReturnQty,
                              isDense: true,
                            ),
                            onChanged: (_) => setSheetState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: reasonController,
                    decoration: InputDecoration(
                      labelText: context.l10n.purReason,
                    ),
                  ),
                  TextField(
                    controller: taxController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: context.l10n.purTaxCredit,
                    ),
                    onChanged: (_) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.purReturnTotal(
                      purchaseMoney(purchaseCentsText(totalCents)),
                    ),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (needsRefundMethod) ...[
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.purRefundDue(
                        purchaseMoney(purchaseCentsText(refundCents)),
                      ),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: refundMethod,
                      decoration: InputDecoration(
                        labelText: context.l10n.purRefundMethod,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'cash',
                          child: Text(context.l10n.cash),
                        ),
                        DropdownMenuItem(
                          value: 'upi',
                          child: Text(context.l10n.paymentUpi),
                        ),
                        DropdownMenuItem(
                          value: 'card',
                          child: Text(context.l10n.cardPayment),
                        ),
                        DropdownMenuItem(
                          value: 'bank_transfer',
                          child: Text(context.l10n.bankPayment),
                        ),
                        DropdownMenuItem(
                          value: 'online',
                          child: Text(context.l10n.purOnline),
                        ),
                      ],
                      onChanged: (v) =>
                          setSheetState(() => refundMethod = v ?? 'cash'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(context.l10n.cancel),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final reason = reasonController.text.trim();
                          if (reason.length < 3) {
                            setSheetState(
                              () => sheetError = context.l10n.purReasonShort,
                            );
                            return;
                          }
                          final itemsPayload = <Map<String, Object?>>[];
                          for (final item in returnableItems) {
                            final raw = qtyControllers[item.uuid]!.text.trim();
                            if (raw.isEmpty) continue;
                            if (!RegExp(r'^\d+(\.\d{1,4})?$').hasMatch(raw)) {
                              setSheetState(
                                () => sheetError = context.l10n.purBadQty(
                                  item.productName,
                                ),
                              );
                              return;
                            }
                            final scaled = decimalScaledInteger(raw, scale: 4);
                            if (scaled <= BigInt.zero) continue;
                            final maxScaled = decimalScaledInteger(
                              item.returnableQuantity,
                              scale: 4,
                            );
                            if (scaled > maxScaled) {
                              setSheetState(
                                () => sheetError = context.l10n.purQtyOver(
                                  item.productName,
                                  item.returnableQuantity,
                                ),
                              );
                              return;
                            }
                            itemsPayload.add({
                              'purchase_item_uuid': item.uuid,
                              'quantity': normalizePurchaseDecimal(raw),
                            });
                          }
                          if (itemsPayload.isEmpty) {
                            setSheetState(
                              () => sheetError = context.l10n.purReturnNone,
                            );
                            return;
                          }
                          final taxRaw = taxController.text.trim().isEmpty
                              ? '0.00'
                              : taxController.text.trim();
                          if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(taxRaw)) {
                            setSheetState(
                              () => sheetError = context.l10n.purBadTax,
                            );
                            return;
                          }
                          final today = DateTime.now()
                              .toIso8601String()
                              .substring(0, 10);
                          Navigator.of(context).pop(<String, Object?>{
                            'return_date': today,
                            'reason': reason,
                            'tax_amount': taxRaw,
                            'refund_method': needsRefundMethod
                                ? refundMethod
                                : null,
                            'items': itemsPayload,
                          });
                        },
                        child: Text(context.l10n.purRecordReturn),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    for (final c in qtyControllers.values) {
      c.dispose();
    }
    reasonController.dispose();
    taxController.dispose();

    if (payload == null || !mounted) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await CloudService.instance.createPurchaseReturn(_document.uuid, {
        'request_key': purchaseReturnRequestKey(_document, payload),
        ...payload,
      });
      await _reloadFromDb();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.purReturnSaved)));
      }
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = _friendlyPurchaseError(context, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openReversePurchaseDialog() async {
    final reasonController = TextEditingController();
    String? dialogError;
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(context.l10n.purReverse),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.l10n.purReverseBody),
              const SizedBox(height: 12),
              if (dialogError != null) ...[
                Text(
                  dialogError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: reasonController,
                decoration: InputDecoration(
                  labelText: context.l10n.purReverseReason,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                final text = reasonController.text.trim();
                if (text.length < 3) {
                  setDialogState(
                    () => dialogError = context.l10n.purReasonShort,
                  );
                  return;
                }
                Navigator.of(context).pop(text);
              },
              child: Text(context.l10n.purReverse),
            ),
          ],
        ),
      ),
    );
    reasonController.dispose();

    if (reason == null || !mounted) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await CloudService.instance.reversePurchase(
        _document.uuid,
        reason: reason,
      );
      await _reloadFromDb();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.purReverseDone)));
      }
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = _friendlyPurchaseError(context, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: CloudService.instance.state,
      builder: (context, _, _) {
        final allowed =
            DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;
        final isCloudLinked = _isCloudLinked;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              _document.invoiceNumber == null
                  ? context.l10n.purOne
                  : context.l10n.purBillNo(_document.invoiceNumber!),
            ),
            actions: [
              if (allowed && isCloudLinked && _document.canReverse)
                PopupMenuButton<String>(
                  enabled: !_busy,
                  onSelected: (value) {
                    if (value == 'reverse') {
                      _openReversePurchaseDialog();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'reverse',
                      child: Text(context.l10n.purReverse),
                    ),
                  ],
                ),
            ],
          ),
          body: !allowed
              ? Center(child: Text(context.l10n.purOwnersOnly))
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: _sections(isCloudLinked),
                ),
        );
      },
    );
  }

  List<Widget> _sections(bool isCloudLinked) {
    const gap = SizedBox(height: AppSpacing.md);
    final sync = _syncNote(context, _document.syncState);
    return [
      if (_document.isReversed) ...[
        _Notice(
          title: context.l10n.purReversedTitle,
          text: [
            if (_document.reversalReason?.isNotEmpty ?? false)
              context.l10n.purReasonIs(_document.reversalReason!),
            context.l10n.purReversedOn(
              purchaseDayText(context, _document.reversedAt!),
            ),
          ].join('\n'),
        ),
        gap,
      ],
      if (_actionError != null) ...[_Notice(text: _actionError!), gap],
      if (_document.syncError != null) ...[
        _Notice(title: sync, text: _document.syncError!),
        gap,
      ],
      _PurchaseSummaryCard(_document),
      if (!_document.isReversed) ...[gap, ..._actions(isCloudLinked)],
      gap,
      _itemsCard(),
      if (_document.payments.isNotEmpty) ...[gap, _paymentsCard()],
      for (final ret in _document.returns) ...[gap, _returnCard(ret)],
      if (_document.notes?.isNotEmpty ?? false) ...[
        gap,
        AppCard(child: Text(_document.notes!, style: AppText.body)),
      ],
      if (sync != null && _document.syncError == null) ...[
        gap,
        Text(sync, textAlign: TextAlign.center, style: _muted),
      ],
    ];
  }

  TextStyle get _muted =>
      AppText.subheadline.copyWith(color: AppColors.secondaryLabelOf(context));

  List<Widget> _actions(bool isCloudLinked) => [
    if (_document.canPaySupplier)
      FilledButton.icon(
        onPressed: _busy ? null : _openPaySupplier,
        icon: const Icon(Icons.payments_outlined),
        label: Text(context.l10n.purPaySupplier),
      ),
    Wrap(
      spacing: AppSpacing.sm,
      children: [
        if (isCloudLinked && _document.canRecordPaymentTerms)
          TextButton.icon(
            onPressed: _busy ? null : _openRecordPaymentTermsDialog,
            icon: const Icon(Icons.receipt_long_outlined),
            label: Text(context.l10n.purTerms),
          ),
        if (isCloudLinked && _document.hasReturnableItems)
          TextButton.icon(
            onPressed: _busy ? null : _openReturnItemsSheet,
            icon: const Icon(Icons.assignment_return_outlined),
            label: Text(context.l10n.purReturnItems),
          ),
      ],
    ),
    if (_document.isNotRecorded)
      Text(context.l10n.purNotNotedHint, style: _muted),
    if (!isCloudLinked) Text(context.l10n.purSignInHint, style: _muted),
  ];

  /// The bill itself: its lines, then the sums down to the total.
  Widget _itemsCard() {
    final purchase = _document;
    final items = purchase.lineItems;
    String? money(String value) => purchasePaise(value) == BigInt.zero
        ? null
        : purchasePaiseMoney(purchasePaise(value));
    final sums = [
      (context.l10n.isgGst, money(purchase.taxAmount)),
      (context.l10n.purFreight, money(purchase.chargesAmount)),
      (
        context.l10n.billFeeDiscount,
        switch (money(purchase.discountAmount)) {
          final value? => '− $value',
          _ => null,
        },
      ),
      (context.l10n.purRoundOff, money(purchase.roundOff)),
    ].where((row) => row.$2 != null).toList();
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, item) in items.indexed)
            _DocumentLine(number: index + 1, item: item),
          const SizedBox(height: AppSpacing.xs),
          const BillTearLine(),
          const SizedBox(height: AppSpacing.sm),
          if (sums.isNotEmpty)
            BillAmountRow(
              label: context.l10n.purItems(items.length),
              value: purchaseMoney(purchase.subtotal),
            ),
          for (final (label, value) in sums)
            BillAmountRow(label: label, value: value!),
          BillAmountRow(
            label: context.l10n.total,
            value: purchasePaiseMoney(purchaseTotalPaise(purchase)),
            strong: true,
          ),
          if (purchase.hasReturnedTotal)
            BillAmountRow(
              label: context.l10n.purReturned,
              value: '− ${purchaseMoney(purchase.returnedTotal)}',
            ),
        ],
      ),
    );
  }

  Widget _paymentsCard() => AppCard(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(context.l10n.purPayments, style: AppText.title3),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final payment in _document.payments)
          BillAmountRow(
            label:
                '${purchaseDayText(context, '${payment['payment_date']}')} · ${supplierMethodLabel(context, payment['payment_method'] as String?)}',
            value: purchaseMoney(payment['amount'] as String),
          ),
      ],
    ),
  );

  Widget _returnCard(PurchaseReturnRecord ret) => AppCard(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BillAmountRow(
          label: ret.returnNumber.isEmpty
              ? context.l10n.purDebitNote
              : context.l10n.purReturnNo(ret.returnNumber),
          value: purchaseMoney(ret.total),
          strong: true,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            [
              '${purchaseDayText(context, ret.returnDate)} · ${ret.reason}',
              for (final item in ret.items)
                '${item.quantity} ${item.unitName ?? ''} ${item.productName} · ${purchaseMoney(item.amount)}',
            ].join('\n'),
            style: _muted,
          ),
        ),
        if (purchasePaise(ret.payableCredit) > BigInt.zero)
          BillAmountRow(
            label: context.l10n.purTakenOff,
            value: purchaseMoney(ret.payableCredit),
          ),
        if (purchasePaise(ret.refundAmount) > BigInt.zero)
          BillAmountRow(
            label: context.l10n.purRefundBy(
              supplierMethodLabel(context, ret.refundMethod),
            ),
            value: purchaseMoney(ret.refundAmount),
          ),
      ],
    ),
  );
}

/// Something the owner should know before anything else on the page.
class _Notice extends StatelessWidget {
  final String? title;
  final String text;
  const _Notice({this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.dangerOf(context);
    return AppCard(
      color: AppColors.dangerSoftOf(context),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Text(title!, style: AppText.headline.copyWith(color: color)),
          Text(text, style: AppText.body.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// Who and when, and how much of the bill is paid.
class _PurchaseSummaryCard extends StatelessWidget {
  final PurchaseDocument purchase;
  const _PurchaseSummaryCard(this.purchase);

  @override
  Widget build(BuildContext context) {
    final muted = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    final status = purchasePaymentStatus(context, purchase);
    final owed = purchaseOwedPaise(purchase);
    final settled = purchasePaise(purchase.paidAmount);
    final tracked = !purchase.isNotRecorded && !purchase.isReversed;
    final whole = settled + owed;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SupplierAvatar(name: purchase.supplier),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      purchase.supplier ?? context.l10n.purNoSupplier,
                      style: AppText.title3,
                    ),
                    Text(purchaseDayText(context, purchase.date), style: muted),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                purchasePaiseMoney(purchaseTotalPaise(purchase)),
                style: AppText.title1.copyWith(fontFeatures: AppText.tabular),
              ),
              StatusPill(label: status.label, variant: status.variant),
            ],
          ),
          if (tracked) ...[
            const SizedBox(height: AppSpacing.md),
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: AppRadius.pillRadius,
                child: LinearProgressIndicator(
                  minHeight: AppSpacing.sm,
                  value: whole <= BigInt.zero
                      ? 1
                      : settled.toDouble() / whole.toDouble(),
                  color: AppColors.successOf(context),
                  backgroundColor: AppColors.fillOf(context),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.md,
              children: [
                Text(
                  context.l10n.purPaidAmount(purchasePaiseMoney(settled)),
                  style: muted,
                ),
                Text(
                  owed > BigInt.zero
                      ? context.l10n.purYouOwe(purchasePaiseMoney(owed))
                      : context.l10n.purAllPaid,
                  style: AppText.headline.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
              ],
            ),
            if (owed > BigInt.zero && purchase.dueDate != null)
              Text(
                context.l10n.purPayBy(
                  purchaseDayText(context, purchase.dueDate!),
                ),
                style: muted,
              ),
          ],
        ],
      ),
    );
  }
}

class _DocumentLine extends StatelessWidget {
  final int number;
  final PurchaseDocumentItem item;
  const _DocumentLine({required this.number, required this.item});

  @override
  Widget build(BuildContext context) {
    final muted = AppText.footnote.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    final lot = [
      if (item.batchNo != null) context.l10n.purBatch(item.batchNo!),
      if (item.expiryDate != null)
        context.l10n.purExpires(purchaseDayText(context, item.expiryDate!)),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$number', style: muted),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName, style: AppText.headline),
                Text(
                  '${[item.quantity, if (item.unitName?.isNotEmpty ?? false) item.unitName].join(' ')} × ${purchaseMoney(item.unitCost)}',
                  style: muted,
                ),
                if (item.billedLabel case final billed?)
                  Text(billed, style: muted),
                if (lot.isNotEmpty) Text(lot, style: muted),
                if (item.hasReturnedQuantity)
                  Text(
                    context.l10n.purCountReturned(item.returnedQuantity),
                    style: muted.copyWith(color: AppColors.warningOf(context)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            purchaseMoney(item.amount),
            style: AppText.headline.copyWith(fontFeatures: AppText.tabular),
          ),
        ],
      ),
    );
  }
}
