import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/purchase_bill.dart';
import '../models/purchase_document.dart';
import '../models/party.dart';
import '../services/api/api_client.dart';
import '../services/cloud_service.dart';
import '../theme/app_theme.dart';
import '../utils/decimal_text.dart';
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
  all('All'),
  toPay('To pay'),
  overdue('Overdue'),
  returned('Returned');

  final String label;
  const _PurchaseFilter(this.label);
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  late Future<List<PurchaseDocument>> _documents;
  final _search = TextEditingController();
  _PurchaseFilter _filter = _PurchaseFilter.all;

  @override
  void initState() {
    super.initState();
    _documents = _load();
    CloudService.instance.state.addListener(_cloudChanged);
    _search.addListener(_searchChanged);
  }

  bool get _allowed =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  /// Every purchase, newest first: the totals and the search need them all.
  Future<List<PurchaseDocument>> _load() => _allowed
      ? DatabaseHelper.instance.getPurchaseDocuments(limit: -1)
      : Future.value(const []);

  void _searchChanged() => setState(() {});

  void _cloudChanged() {
    if (mounted) {
      setState(() {
        _documents = _load();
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
      _documents = next;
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
        (purchase.supplier ?? 'No supplier').toLowerCase().contains(query) ||
        (purchase.invoiceNumber?.toLowerCase().contains(query) ?? false) ||
        purchase.items.any(
          (item) =>
              (item['product_name'] as String).toLowerCase().contains(query),
        );
  }

  Future<void> _open(PurchaseDocument document) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PurchaseDetails(
          document: document,
          isCloudLinkedOverride: widget.isCloudLinkedOverride,
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  Future<void> _newPurchase() async {
    await openNewPurchaseFlow(context);
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Purchases')),
    floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
    // An empty list has its own button in the middle.
    floatingActionButton: _allowed
        ? FutureBuilder<List<PurchaseDocument>>(
            future: _documents,
            builder: (context, snapshot) => snapshot.data?.isEmpty ?? true
                ? const SizedBox.shrink()
                : AppExtendedFab(
                    label: 'New purchase',
                    extended: true,
                    onPressed: _newPurchase,
                  ),
          )
        : null,
    body: !_allowed
        ? const Center(
            child: Text('Purchase history is available to owners and admins.'),
          )
        : FutureBuilder<List<PurchaseDocument>>(
            future: _documents,
            builder: (context, snapshot) {
              final documents = snapshot.data;
              if (snapshot.hasError) {
                return AppErrorState(
                  title: 'Purchases could not be loaded',
                  error: snapshot.error,
                  onRetry: _refresh,
                );
              }
              if (documents == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (documents.isEmpty) {
                return AppEmptyState(
                  art: AppArts.purchases,
                  title: 'No purchases yet',
                  message:
                      'Enter a supplier bill to add its stock and keep track of what you owe.',
                  actionLabel: 'New purchase',
                  onAction: _newPurchase,
                );
              }
              return _list(documents);
            },
          ),
  );

  Widget _list(List<PurchaseDocument> documents) {
    // A month heading before the first purchase of each month.
    final rows = <Object>[];
    final months = <String, BigInt>{};
    for (final purchase in documents.where(_matches)) {
      final month = purchase.date.length < 7
          ? purchase.date
          : purchase.date.substring(0, 7);
      if (!months.containsKey(month)) rows.add(month);
      months[month] =
          (months[month] ?? BigInt.zero) +
          (purchase.isReversed ? BigInt.zero : purchaseTotalPaise(purchase));
      rows.add(purchase);
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            sliver: SliverToBoxAdapter(child: _PurchaseSums(documents)),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: AppSearchBar(
                controller: _search,
                hint: 'Supplier, bill number or item',
                clearTooltip: 'Clear search',
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  for (final filter in _PurchaseFilter.values) ...[
                    AppFilterChip(
                      label: filter.label,
                      selected: _filter == filter,
                      onTap: () => setState(() => _filter = filter),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          ),
          if (rows.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: AppEmptyState(
                art: AppArts.search,
                title: 'Nothing here',
                message: 'Try another search or filter.',
              ),
            ),
          SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (_, index) => switch (rows[index]) {
              final PurchaseDocument purchase => _PurchaseRow(
                purchase: purchase,
                onTap: () => _open(purchase),
              ),
              final month => _MonthHeading(
                month: '$month',
                total: months[month]!,
              ),
            },
          ),
          // Room to scroll the last row clear of the button.
          const SliverToBoxAdapter(
            child: SizedBox(height: AppSpacing.minTouch * 2),
          ),
        ],
      ),
    );
  }
}

/// What the shop bought this month and still owes on its purchase bills.
class _PurchaseSums extends StatelessWidget {
  final List<PurchaseDocument> documents;
  const _PurchaseSums(this.documents);

  @override
  Widget build(BuildContext context) {
    final thisMonth = DateFormat('yyyy-MM').format(DateTime.now());
    var bought = BigInt.zero;
    var owed = BigInt.zero;
    var overdue = BigInt.zero;
    for (final purchase in documents) {
      if (purchase.isReversed) continue;
      if (purchase.date.startsWith(thisMonth)) {
        bought += purchaseTotalPaise(purchase);
      }
      final due = purchaseOwedPaise(purchase);
      owed += due;
      if (purchaseDaysLate(purchase) > 0) overdue += due;
    }
    Widget sum(String label, BigInt value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.subheadline.copyWith(color: AppColors.onHeroMuted),
        ),
        Text(
          purchasePaiseMoney(value),
          style: AppText.title2.copyWith(
            color: AppColors.onHero,
            fontFeatures: AppText.tabular,
          ),
        ),
      ],
    );
    return AppCard(
      color: AppColors.brandGoldOf(context),
      showBorder: false,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.xxxl,
              runSpacing: AppSpacing.sm,
              children: [
                sum('You owe', owed),
                sum('Bought this month', bought),
              ],
            ),
            if (overdue > BigInt.zero) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${purchasePaiseMoney(overdue)} is past its due date',
                style: AppText.callout.copyWith(color: AppColors.onHero),
              ),
            ],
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
              date == null ? month : DateFormat('MMMM yyyy').format(date),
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
  final VoidCallback onTap;
  const _PurchaseRow({required this.purchase, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final muted = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    final status = purchasePaymentStatus(purchase);
    final owed = purchaseOwedPaise(purchase);
    final total = purchaseTotalPaise(purchase);
    final sync = _syncNote(purchase.syncState);
    final amount = Text(
      purchasePaiseMoney(total),
      style: AppText.headline.copyWith(
        color: AppColors.labelOf(context),
        fontFeatures: AppText.tabular,
        decoration: purchase.isReversed ? TextDecoration.lineThrough : null,
      ),
    );
    final large = AppText.isLarge(context);
    return Material(
      color: AppColors.surfaceOf(context),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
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
                            purchase.supplier ?? 'No supplier',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.headline.copyWith(
                              color: AppColors.labelOf(context),
                            ),
                          ),
                        ),
                        if (!large) ...[
                          const SizedBox(width: AppSpacing.sm),
                          amount,
                        ],
                      ],
                    ),
                    if (large) amount,
                    Text(
                      [
                        purchaseDayText(purchase.date),
                        if (purchase.invoiceNumber != null)
                          'Bill ${purchase.invoiceNumber}',
                      ].join(' · '),
                      style: muted,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusPill(
                          label: status.label,
                          variant: status.variant,
                        ),
                        if (purchase.returns.isNotEmpty && !purchase.isReversed)
                          const StatusPill(
                            label: 'Returned',
                            variant: PillVariant.info,
                          ),
                        if (owed > BigInt.zero && owed != total)
                          Text(
                            '${purchasePaiseMoney(owed)} left',
                            style: muted,
                          ),
                        if (sync != null)
                          Text(
                            sync,
                            style: purchase.syncState == 'error'
                                ? muted.copyWith(
                                    color: AppColors.dangerOf(context),
                                  )
                                : muted,
                          ),
                      ],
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

/// Said only while a purchase is not safely on the server.
String? _syncNote(String state) => switch (state) {
  'synced' || 'local' => null,
  'error' => 'Sync needs review',
  _ => 'Waiting to sync',
};

String _methodLabel(String? method) =>
    const {
      'cash': 'Cash',
      'upi': 'UPI',
      'card': 'Card',
      'bank_transfer': 'Bank transfer',
      'online': 'Online',
    }[method] ??
    (method ?? '');

String _friendlyPurchaseError(Object error) {
  if (error is ApiException) {
    return switch (error.code) {
      'payments_recorded' =>
        'Cannot reverse this purchase while supplier payments are recorded against it. Reverse those payments first.',
      'stock_used' =>
        'Cannot complete this action because some of the received stock has already been sold or adjusted.',
      'returns_recorded' =>
        'Cannot reverse this purchase because purchase returns (debit notes) have already been recorded against it.',
      'purchase_reversed' => 'This purchase has already been reversed.',
      'refund_method_required' =>
        'Select a refund method because the return exceeds the remaining balance due.',
      _ => error.message,
    };
  }
  return error.toString();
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
    final supplier =
        suppliers.where((party) => party.uuid == supplierUuid).firstOrNull ??
        Party(
          uuid: supplierUuid,
          type: PartyType.supplier,
          name: _document.supplier ?? 'Supplier',
        );
    if (!mounted) return;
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
            title: const Text('Record payment terms'),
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
                    decoration: const InputDecoration(
                      labelText: 'GST / Tax (₹)',
                    ),
                  ),
                  TextField(
                    controller: chargesController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Other charges (₹)',
                    ),
                  ),
                  TextField(
                    controller: discountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Discount (₹)',
                    ),
                  ),
                  TextField(
                    controller: roundOffController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Round-off (₹)',
                      helperText:
                          'Use a minus sign when the bill was rounded down.',
                      helperMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(
                      labelText: 'Payment status',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'unpaid', child: Text('Unpaid')),
                      DropdownMenuItem(
                        value: 'partial',
                        child: Text('Part paid'),
                      ),
                      DropdownMenuItem(value: 'paid', child: Text('Paid')),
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
                      decoration: const InputDecoration(
                        labelText: 'Amount paid now (₹)',
                      ),
                    ),
                  if (status == 'partial' || status == 'paid')
                    DropdownButtonFormField<String>(
                      initialValue: method,
                      decoration: const InputDecoration(
                        labelText: 'Payment method',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'cash', child: Text('Cash')),
                        DropdownMenuItem(value: 'upi', child: Text('UPI')),
                        DropdownMenuItem(value: 'card', child: Text('Card')),
                        DropdownMenuItem(
                          value: 'bank_transfer',
                          child: Text('Bank transfer'),
                        ),
                        DropdownMenuItem(
                          value: 'online',
                          child: Text('Online'),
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
                          ? 'Set due date (optional)'
                          : 'Due date: ${day(dueDate!)}',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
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
                      () => dialogError =
                          'Enter valid amounts with up to two decimals.',
                    );
                    return;
                  }
                  if (status == 'partial') {
                    final paid = paidController.text.trim();
                    if (!decimalRe.hasMatch(paid) ||
                        decimalScaledInteger(paid, scale: 2) <= BigInt.zero) {
                      setDialogState(
                        () => dialogError =
                            'Enter a valid partial payment amount.',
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
                child: const Text('Save terms'),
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment terms recorded.')),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = _friendlyPurchaseError(error));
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
                    'Return items (Debit note)',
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
                                'Returnable: ${item.returnableQuantity} ${item.unitName ?? ''} · ${purchaseMoney(item.unitCost)}',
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
                            decoration: const InputDecoration(
                              labelText: 'Return qty',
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
                    decoration: const InputDecoration(
                      labelText: 'Reason (min 3 characters)',
                    ),
                  ),
                  TextField(
                    controller: taxController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Tax / GST credit (₹, optional)',
                    ),
                    onChanged: (_) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Return total: ${purchaseMoney(purchaseCentsText(totalCents))}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (needsRefundMethod) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Refund due from supplier: ${purchaseMoney(purchaseCentsText(refundCents))}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: refundMethod,
                      decoration: const InputDecoration(
                        labelText: 'Refund method',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'cash', child: Text('Cash')),
                        DropdownMenuItem(value: 'upi', child: Text('UPI')),
                        DropdownMenuItem(value: 'card', child: Text('Card')),
                        DropdownMenuItem(
                          value: 'bank_transfer',
                          child: Text('Bank transfer'),
                        ),
                        DropdownMenuItem(
                          value: 'online',
                          child: Text('Online'),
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
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final reason = reasonController.text.trim();
                          if (reason.length < 3) {
                            setSheetState(
                              () => sheetError =
                                  'Enter a reason of at least 3 characters.',
                            );
                            return;
                          }
                          final itemsPayload = <Map<String, Object?>>[];
                          for (final item in returnableItems) {
                            final raw = qtyControllers[item.uuid]!.text.trim();
                            if (raw.isEmpty) continue;
                            if (!RegExp(r'^\d+(\.\d{1,4})?$').hasMatch(raw)) {
                              setSheetState(
                                () => sheetError =
                                    'Invalid quantity for ${item.productName}.',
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
                                () => sheetError =
                                    'Return qty for ${item.productName} exceeds ${item.returnableQuantity}.',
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
                              () => sheetError =
                                  'Enter a return quantity for at least one item.',
                            );
                            return;
                          }
                          final taxRaw = taxController.text.trim().isEmpty
                              ? '0.00'
                              : taxController.text.trim();
                          if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(taxRaw)) {
                            setSheetState(
                              () => sheetError = 'Enter a valid tax amount.',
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
                        child: const Text('Record return'),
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Purchase return recorded.')),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = _friendlyPurchaseError(error));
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
          title: const Text('Reverse purchase'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Reversing removes the received stock and excludes this purchase from supplier dues.',
              ),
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
                decoration: const InputDecoration(
                  labelText: 'Reversal reason (min 3 characters)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final text = reasonController.text.trim();
                if (text.length < 3) {
                  setDialogState(
                    () => dialogError =
                        'Enter a reason of at least 3 characters.',
                  );
                  return;
                }
                Navigator.of(context).pop(text);
              },
              child: const Text('Reverse purchase'),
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
        ).showSnackBar(const SnackBar(content: Text('Purchase reversed.')));
      }
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = _friendlyPurchaseError(error));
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
                  ? 'Purchase'
                  : 'Bill ${_document.invoiceNumber}',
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
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'reverse',
                      child: Text('Reverse purchase'),
                    ),
                  ],
                ),
            ],
          ),
          body: !allowed
              ? const Center(
                  child: Text(
                    'Purchase history is available to owners and admins.',
                  ),
                )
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
    final sync = _syncNote(_document.syncState);
    return [
      if (_document.isReversed) ...[
        _Notice(
          title: 'Reversed purchase',
          text: [
            if (_document.reversalReason?.isNotEmpty ?? false)
              'Reason: ${_document.reversalReason}',
            'Reversed on ${purchaseDayText(_document.reversedAt!)}',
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
        label: const Text('Pay supplier'),
      ),
    Wrap(
      spacing: AppSpacing.sm,
      children: [
        if (isCloudLinked && _document.canRecordPaymentTerms)
          TextButton.icon(
            onPressed: _busy ? null : _openRecordPaymentTermsDialog,
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text('Record payment terms'),
          ),
        if (isCloudLinked && _document.hasReturnableItems)
          TextButton.icon(
            onPressed: _busy ? null : _openReturnItemsSheet,
            icon: const Icon(Icons.assignment_return_outlined),
            label: const Text('Return items'),
          ),
      ],
    ),
    if (_document.isNotRecorded)
      Text(
        'Payment is not noted, so this bill is left out of what you owe.',
        style: _muted,
      ),
    if (!isCloudLinked)
      Text(
        'Sign in to sync this shop to record payment terms, return items or reverse a purchase.',
        style: _muted,
      ),
  ];

  /// The bill itself: its lines, then the sums down to the total.
  Widget _itemsCard() {
    final purchase = _document;
    final items = purchase.lineItems;
    String? money(String value) => purchasePaise(value) == BigInt.zero
        ? null
        : purchasePaiseMoney(purchasePaise(value));
    final sums = [
      ('GST', money(purchase.taxAmount)),
      ('Freight', money(purchase.chargesAmount)),
      (
        'Discount',
        switch (money(purchase.discountAmount)) {
          final value? => '− $value',
          _ => null,
        },
      ),
      ('Round-off', money(purchase.roundOff)),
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
              label: '${items.length} ${items.length == 1 ? 'item' : 'items'}',
              value: purchaseMoney(purchase.subtotal),
            ),
          for (final (label, value) in sums)
            BillAmountRow(label: label, value: value!),
          BillAmountRow(
            label: 'Total',
            value: purchasePaiseMoney(purchaseTotalPaise(purchase)),
            strong: true,
          ),
          if (purchase.hasReturnedTotal)
            BillAmountRow(
              label: 'Returned',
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
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text('Payments', style: AppText.title3),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final payment in _document.payments)
          BillAmountRow(
            label:
                '${purchaseDayText('${payment['payment_date']}')} · ${_methodLabel(payment['payment_method'] as String?)}',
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
              ? 'Debit note'
              : 'Return ${ret.returnNumber}',
          value: purchaseMoney(ret.total),
          strong: true,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            [
              '${purchaseDayText(ret.returnDate)} · ${ret.reason}',
              for (final item in ret.items)
                '${item.quantity} ${item.unitName ?? ''} ${item.productName} · ${purchaseMoney(item.amount)}',
            ].join('\n'),
            style: _muted,
          ),
        ),
        if (purchasePaise(ret.payableCredit) > BigInt.zero)
          BillAmountRow(
            label: 'Taken off what you owe',
            value: purchaseMoney(ret.payableCredit),
          ),
        if (purchasePaise(ret.refundAmount) > BigInt.zero)
          BillAmountRow(
            label: 'Refund · ${_methodLabel(ret.refundMethod)}',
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
    final status = purchasePaymentStatus(purchase);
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
                      purchase.supplier ?? 'No supplier',
                      style: AppText.title3,
                    ),
                    Text(purchaseDayText(purchase.date), style: muted),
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
                Text('Paid ${purchasePaiseMoney(settled)}', style: muted),
                Text(
                  owed > BigInt.zero
                      ? 'You owe ${purchasePaiseMoney(owed)}'
                      : 'Nothing left to pay',
                  style: AppText.headline.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
              ],
            ),
            if (owed > BigInt.zero && purchase.dueDate != null)
              Text(
                'Pay by ${purchaseDayText(purchase.dueDate!)}',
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
      if (item.batchNo != null) 'Batch ${item.batchNo}',
      if (item.expiryDate != null)
        'Expires ${purchaseDayText(item.expiryDate!)}',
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
                    '${item.returnedQuantity} returned',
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
