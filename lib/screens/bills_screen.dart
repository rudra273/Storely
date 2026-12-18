import 'dart:async';

import '../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../utils/test_keys.dart';
import '../db/database_helper.dart';
import '../models/bill.dart';
import '../models/bill_filters.dart';
import '../models/bill_totals.dart';
import '../models/checkout_settlement.dart';
import '../models/sale_quantity.dart';
import '../services/cloud_service.dart';
import '../services/bill_share.dart';
import '../services/home_search.dart';
import '../services/thermal/thermal_printer_service.dart';
import 'scan_screen.dart';
import 'shared/record_payment_dialog.dart';
import 'store/bill_settings_screen.dart';
import '../utils/money.dart';

part 'billing/bill_history_sheet.dart';
part 'billing/bill_list_widgets.dart';
part 'billing/bill_card.dart';
part 'billing/bill_detail_page.dart';
part 'billing/bill_profit_sheet.dart';
part 'billing/bill_action_widgets.dart';
part 'billing/bill_formatters.dart';
part 'billing/bill_dialogs.dart';
part 'billing/bill_filters_sheet.dart';
part 'billing/return_sheet.dart';

class BillsScreen extends StatefulWidget {
  final int refreshToken;
  final bool initialUnpaidOnly;

  /// Whether the Bills tab is the one currently shown in the [AppShell].
  /// The shell keeps every tab mounted in an `IndexedStack`, so without this
  /// the "New Bill" FAB would briefly animate in over other screens (e.g. when
  /// returning from a pushed page) even though Bills isn't visible.
  final bool isActiveMainTab;

  const BillsScreen({
    super.key,
    this.refreshToken = 0,
    this.initialUnpaidOnly = false,
    this.isActiveMainTab = true,
  });
  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  static const _pageSize = 50;
  static const _loadMoreDistance = 480.0;

  final _entries = <BillPageEntry>[];
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  int _loadGeneration = 0;
  CheckoutScope? _scope;
  ({int active, int cancelled, int unpaid, double balance})? _summary;
  bool _showCancelled = false;
  late _BillFilters _filters = (
    preset: null,
    custom: null,
    status: widget.initialUnpaidOnly ? BillStatusFilter.outstanding : null,
    method: null,
  );
  BillDateRange? _pageDateRange;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  bool _loadFailed = false;
  bool _loadMoreFailed = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_maybeLoadMore);
    _searchCtrl.addListener(_onSearchChanged);
    _loadBills();
  }

  @override
  void didUpdateWidget(covariant BillsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _loadBills();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.removeListener(_onSearchChanged);
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBills() async {
    if (!mounted) return;
    _searchDebounce?.cancel();
    final generation = ++_loadGeneration;
    _pageDateRange = _billDateRange(_filters, DateTime.now());
    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _loadFailed = false;
      _loadMoreFailed = false;
    });
    try {
      final db = DatabaseHelper.instance;
      final scope = await db.captureCheckoutScope();
      if (!mounted || generation != _loadGeneration) return;
      final (summary, page) = await (
        db.getBillListSummary(scope.shopId),
        _readPage(scope.shopId),
      ).wait;
      if (!mounted || generation != _loadGeneration) return;
      if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
      setState(() {
        _scope = scope;
        _summary = summary;
        _entries
          ..clear()
          ..addAll(page.take(_pageSize));
        _hasMore = page.length > _pageSize;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Bills failed to load: $error');
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  Future<List<BillPageEntry>> _readPage(
    String shopId, {
    BillPageCursor? after,
  }) => DatabaseHelper.instance.getBillPage(
    shopId: shopId,
    cancelled: _showCancelled,
    dateRange: _pageDateRange,
    status: _filters.status,
    method: _filters.method,
    search: _searchQuery,
    limit: _pageSize + 1,
    after: after,
  );

  void _maybeLoadMore() {
    if (!_scrollCtrl.hasClients ||
        _scrollCtrl.position.extentAfter > _loadMoreDistance ||
        _loadMoreFailed) {
      return;
    }
    _loadMore();
  }

  Future<void> _loadMore() async {
    final scope = _scope;
    if (scope == null ||
        _isLoading ||
        _loadFailed ||
        _isLoadingMore ||
        !_hasMore) {
      return;
    }
    final generation = _loadGeneration;
    setState(() {
      _isLoadingMore = true;
      _loadMoreFailed = false;
    });
    try {
      final page = await _readPage(scope.shopId, after: _entries.last.cursor);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _entries.addAll(page.take(_pageSize));
        _hasMore = page.length > _pageSize;
        _isLoadingMore = false;
      });
    } catch (error) {
      debugPrint('Could not load more bills: $error');
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _isLoadingMore = false;
        _loadMoreFailed = true;
      });
    }
  }

  void _onSearchChanged() => _changeSearch(_searchCtrl.text);

  void _changeSearch(String value) {
    final query = value.trim();
    if (query == _searchQuery) return;
    _searchQuery = query;
    _loadGeneration++;
    _searchDebounce?.cancel();
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    _searchDebounce = Timer(const Duration(milliseconds: 250), _loadBills);
  }

  void _toggleCancelled() {
    final nextCancelled = !_showCancelled;
    setState(() {
      _showCancelled = nextCancelled;
      if (nextCancelled && _filters.status == BillStatusFilter.outstanding) {
        _filters = (
          preset: _filters.preset,
          custom: _filters.custom,
          status: null,
          method: _filters.method,
        );
      }
    });
    _loadBills();
  }

  void _setFilters(_BillFilters filters) {
    if (_filters == filters) return;
    setState(() => _filters = filters);
    _loadBills();
  }

  void _removeFilter(_BillFilterField field) => _setFilters((
    preset: field == _BillFilterField.date ? null : _filters.preset,
    custom: field == _BillFilterField.date ? null : _filters.custom,
    status: field == _BillFilterField.status ? null : _filters.status,
    method: field == _BillFilterField.method ? null : _filters.method,
  ));

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final filters = await showModalBottomSheet<_BillFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BillFiltersSheet(initial: _filters),
    );
    if (!mounted || filters == null) return;
    _setFilters(filters);
  }

  void _toggleUnpaid() {
    final nextUnpaid =
        _showCancelled || _filters.status != BillStatusFilter.outstanding;
    setState(() {
      _showCancelled = false;
      _filters = (
        preset: _filters.preset,
        custom: _filters.custom,
        status: nextUnpaid ? BillStatusFilter.outstanding : null,
        method: _filters.method,
      );
    });
    _loadBills();
  }

  Future<void> _openBillDetail(BillPageEntry entry) async {
    final scope = _scope;
    if (scope == null) return;
    var changed = false;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _BillDetailPage(
          initial: entry,
          scope: scope,
          onChanged: () => changed = true,
          onCancel: _cancelBill,
          onEdit: _editBillDetails,
          onReturn: _returnItems,
          onRecordPayment: _recordPayment,
          onStatusChanged: (bill, paid, method, reference) => _updateBillStatus(
            bill,
            paid,
            paymentMethod: method,
            paymentReference: reference,
          ),
          onSendWhatsApp: _sendBillOnWhatsApp,
          onShare: _shareBillPdf,
        ),
      ),
    );
    if (mounted && changed) await _loadBills();
  }

  Future<bool> _cancelBill(Bill bill) async {
    if (bill.id == null) return false;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _CancelBillDialog(billLabel: _billDisplayId(bill)),
    );
    if (!mounted || reason == null) return false;
    try {
      await DatabaseHelper.instance.cancelBill(
        bill.id!,
        reason: reason.trim().isEmpty
            ? context.l10n.correctionRequired
            : reason,
      );
      return true;
    } catch (e) {
      _showActionError(e);
      return false;
    }
  }

  Future<bool> _updateBillStatus(
    Bill bill,
    bool isPaid, {
    String? paymentMethod,
    String? paymentReference,
  }) async {
    if (bill.id == null) return false;
    try {
      await DatabaseHelper.instance.updateBillPaidStatus(
        bill.id!,
        isPaid,
        paymentMethod: paymentMethod,
        paymentReference: paymentReference,
      );
      return true;
    } catch (e) {
      _showActionError(e);
      return false;
    }
  }

  Future<bool> _returnItems(Bill bill) async {
    if (bill.id == null) return false;
    final db = DatabaseHelper.instance;
    final returnable = await db.returnableQuantities(bill.id!);
    if (!mounted) return false;
    final settings = await db.getBillSettings();
    if (!mounted) return false;
    final request = await showModalBottomSheet<_ReturnRequest>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceElevatedOf(context),
      builder: (_) => _ReturnSheet(
        bill: bill,
        returnable: returnable,
        roundOff: settings.roundOffTotal,
      ),
    );
    if (!mounted || request == null) return false;
    try {
      final creditNoteId = await db.createCreditNote(
        billId: bill.id!,
        quantities: request.quantities,
        settlement: request.settlement,
        refundMethod: request.refundMethod,
        reason: request.reason,
      );
      if (!mounted) return true;
      final creditNote = await db.getBillById(creditNoteId);
      if (!mounted || creditNote == null) return true;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.creditNoteIssued(creditNote.billNumber)),
            action: SnackBarAction(
              label: context.l10n.share,
              onPressed: () => BillShare.sharePdf(creditNote),
            ),
          ),
        );
      return true;
    } catch (e) {
      _showActionError(e);
      return false;
    }
  }

  void _showActionError(Object error) {
    debugPrint('Bill action failed: $error');
    if (!mounted) return;
    final message = switch (error) {
      ArgumentError(:final message) => '$message',
      StateError(:final message) => message,
      _ => context.l10n.actionFailed,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _recordPayment(Bill bill) async {
    if (bill.id == null || bill.balanceDue <= 0) return false;
    final entry = await showDialog<PaymentEntry>(
      context: context,
      builder: (_) => RecordPaymentDialog(balanceDue: bill.balanceDue),
    );
    if (!mounted || entry == null) return false;
    try {
      await DatabaseHelper.instance.recordBillPayment(
        bill.id!,
        amount: entry.amount,
        paymentMethod: entry.method,
        paymentReference: entry.reference,
      );
      return true;
    } catch (e) {
      _showActionError(e);
      return false;
    }
  }

  Future<void> _openBillSettings() async {
    // Bill settings drive how invoices are rendered/shared; reload after in case
    // anything visible here (e.g. shared PDF output) depends on them.
    await Navigator.push(
      context,
      MaterialPageRoute<bool>(builder: (_) => const BillSettingsScreen()),
    );
    if (mounted) await _loadBills();
  }

  Future<void> _openBillCreator(BillingEntryMode mode) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ScanScreen(initialMode: mode)),
    );
    if (mounted) await _loadBills();
  }

  Future<void> _duplicateBill(Bill bill) async {
    try {
      final fresh = await DatabaseHelper.instance.getBillById(bill.id!);
      if (!mounted ||
          fresh == null ||
          fresh.uuid != bill.uuid ||
          fresh.shopId != bill.shopId ||
          !fresh.isCancelled) {
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ScanScreen(
            initialMode: BillingEntryMode.manual,
            duplicateFromBill: fresh,
          ),
        ),
      );
      if (mounted) await _loadBills();
    } catch (error) {
      _showActionError(error);
    }
  }

  Future<bool> _editBillDetails(Bill bill) async {
    if (bill.id == null) return false;
    final isB2b = bill.billType == Bill.typeB2b;
    try {
      final changes = await showModalBottomSheet<_BillBuyerDetails>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _EditBuyerDetailsSheet(bill: bill),
      );
      if (!mounted || changes == null) return false;
      await DatabaseHelper.instance.updateBillCustomerDetails(
        bill.id!,
        customerName: changes.customerName,
        customerPhone: changes.customerPhone,
        customerGstin: changes.customerGstin,
        customerGstLegalName: changes.customerGstLegalName,
        customerGstTradeName: changes.customerGstTradeName,
        customerAddressSnapshot: changes.customerAddressSnapshot,
        placeOfSupplyStateCode: changes.placeOfSupplyStateCode,
        notes: changes.notes,
        isB2b: isB2b,
      );
      if (!mounted) return true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.buyerDetailsUpdated),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      return false;
    }
  }

  Future<void> _sendBillOnWhatsApp(Bill bill) async {
    final phone = _whatsAppPhone(bill.customerPhone);
    if (phone == null) return;
    final shop = await DatabaseHelper.instance.getShopProfile();
    if (!mounted) return;
    final uri = Uri.https('wa.me', '/$phone', {
      'text': BillShare.buildWhatsAppMessage(bill, shop),
    });
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.whatsappOpenFailed)));
    }
  }

  Future<void> _shareBillPdf(BuildContext detailContext, Bill bill) =>
      BillShare.showShareSheet(
        detailContext,
        bill,
        onWhatsApp: _whatsAppPhone(bill.customerPhone) != null
            ? () => _sendBillOnWhatsApp(bill)
            : null,
      );

  String? _whatsAppPhone(String? value) {
    final phone = value?.replaceAll(RegExp(r'[^0-9]'), '');
    if (phone == null || phone.isEmpty || phone == '91') return null;
    if (phone.length == 10) return '91$phone';
    return phone;
  }

  Future<void> _showBillsHelp() {
    return showAppInfoDialog(
      context,
      title: context.l10n.billsHelp,
      intro: context.l10n.billsHelpIntro,
      sections: [
        AppInfoSection(
          title: context.l10n.billsHelpCreate,
          points: [
            context.l10n.billsHelpEntry,
            context.l10n.billsHelpDraft,
            context.l10n.billsHelpPrices,
            context.l10n.billsHelpSettings,
          ],
        ),
        AppInfoSection(
          title: context.l10n.billsHelpAfter,
          points: [
            context.l10n.billsHelpLocked,
            context.l10n.billsHelpCorrection,
            context.l10n.billsHelpPayment,
            context.l10n.billsHelpPdf,
            context.l10n.billsHelpWhatsApp,
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(context.l10n.billsTitle, overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton<_BillsMenuAction>(
            tooltip: context.l10n.more,
            onSelected: (action) => switch (action) {
              _BillsMenuAction.settings => _openBillSettings(),
              _BillsMenuAction.help => _showBillsHelp(),
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _BillsMenuAction.settings,
                child: Text(context.l10n.bsTitle),
              ),
              PopupMenuItem(
                value: _BillsMenuAction.help,
                child: Text(context.l10n.billsHelp),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      floatingActionButton:
          !widget.isActiveMainTab ||
              _summary == null ||
              _loadFailed ||
              (_summary!.active == 0 && _summary!.cancelled == 0)
          ? null
          : TestKeys.tag(
              TestKeys.createBillBtn,
              FloatingActionButton.extended(
                onPressed: () => _openBillCreator(BillingEntryMode.manual),
                icon: const Icon(Icons.receipt_long_rounded),
                label: Text(context.l10n.newBill),
              ),
              button: true,
            ),
    );
  }

  Widget _buildBody() {
    final summary = _summary;
    if (summary == null) {
      if (_loadFailed) {
        return AppErrorState(
          title: context.l10n.billsLoadFailed,
          onRetry: _loadBills,
        );
      }
      return const AppSkeletonList();
    }
    if (!_isLoading &&
        !_loadFailed &&
        summary.active == 0 &&
        summary.cancelled == 0 &&
        _filters.count == 0 &&
        _searchQuery.isEmpty) {
      return _buildEmpty();
    }
    final l10n = context.l10n;
    final hideOutstandingChip =
        !_showCancelled && _filters.status == BillStatusFilter.outstanding;
    final extraFilterCount =
        (_filters.preset != null ? 1 : 0) +
        (_filters.method != null ? 1 : 0) +
        (_filters.status != null && !hideOutstandingChip ? 1 : 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          child: AppSearchBar(
            controller: _searchCtrl,
            hint: l10n.searchBills,
            clearTooltip: l10n.clearSearch,
            fieldKey: const ValueKey('bills-search'),
            clearKey: const ValueKey('bills-search-clear'),
            semanticsId: TestKeys.billSearchField,
          ),
        ),
        SingleChildScrollView(
          key: const ValueKey('bills-chips'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 2,
          ),
          child: Row(
            children: [
              AppFilterChip(
                key: const ValueKey('bills-filter-button'),
                label: l10n.itemsChipFilter,
                icon: Icons.filter_list_rounded,
                badge: extraFilterCount > 0 ? extraFilterCount : null,
                selected: extraFilterCount > 0,
                onTap: _openFilters,
              ),
              const AppChipDivider(),
              AppFilterChip(
                key: const ValueKey('bills-filter-unpaid'),
                label: l10n.unpaid,
                count: summary.unpaid,
                selected:
                    !_showCancelled &&
                    _filters.status == BillStatusFilter.outstanding,
                onTap: _toggleUnpaid,
              ),
              const SizedBox(width: AppSpacing.sm),
              AppFilterChip(
                key: const ValueKey('bills-filter-cancelled'),
                label: l10n.cancelled,
                count: summary.cancelled,
                selected: _showCancelled,
                onTap: _toggleCancelled,
              ),
            ],
          ),
        ),
        if (extraFilterCount > 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _BillFilterChips(
              filters: _filters,
              hideOutstanding: hideOutstandingChip,
              onRemove: _removeFilter,
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.tintOf(context),
            onRefresh: _loadBills,
            child: CustomScrollView(
              controller: _scrollCtrl,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: _buildBillListSlivers(l10n),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildBillListSlivers(AppLocalizations l10n) {
    if (_isLoading) {
      return const [SliverFillRemaining(child: AppSkeletonList())];
    }
    if (_loadFailed) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppErrorState(
            title: l10n.billsLoadFailed,
            onRetry: _loadBills,
          ),
        ),
      ];
    }
    if (_entries.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: _searchQuery.isNotEmpty
                ? l10n.noMatchingBills
                : !_showCancelled &&
                      _filters.status == BillStatusFilter.outstanding &&
                      _filters.count == 1
                ? l10n.allBillsPaid
                : _filters.count > 0
                ? l10n.noBillsMatchFilters
                : _showCancelled
                ? l10n.noCancelledBills
                : l10n.noBillsYet,
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        sliver: SliverList.builder(
          itemCount: _entries.length,
          itemBuilder: (_, index) => _buildBillRow(index),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        sliver: SliverToBoxAdapter(
          child: _isLoadingMore
              ? const Center(child: CircularProgressIndicator())
              : _loadMoreFailed
              ? Center(
                  child: TextButton(
                    onPressed: _loadMore,
                    child: Text(l10n.retry),
                  ),
                )
              : null,
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: kToolbarHeight)),
    ];
  }

  Widget _buildBillRow(int index) {
    final entry = _entries[index];
    final bill = entry.bill;
    if (_showCancelled) {
      return Padding(
        key: ValueKey(bill.uuid),
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: _CancelledBillCard(
          bill: bill,
          onDuplicate: () => _duplicateBill(bill),
        ),
      );
    }
    final showDate =
        index == 0 ||
        !DateUtils.isSameDay(
          _entries[index - 1].bill.createdAt,
          bill.createdAt,
        );
    final cloud = CloudService.instance.state.value;
    return Padding(
      key: ValueKey(bill.uuid),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showDate)
            Padding(
              padding: EdgeInsets.only(
                top: index == 0 ? 0 : AppSpacing.md,
                bottom: AppSpacing.sm,
              ),
              child: _DateLabel(
                title: _dateGroupTitle(bill.createdAt),
                dayTotal: entry.dayTotal!,
              ),
            ),
          TestKeys.tag(
            TestKeys.billRow(bill.id ?? bill.billNumber),
            _BillListRow(
              bill: bill,
              waitingToSync:
                  entry.waitingToSync && cloud.isConfigured && cloud.isSignedIn,
              onTap: () => _openBillDetail(entry),
            ),
          ),
        ],
      ),
    );
  }

  String _dateGroupTitle(DateTime date) {
    final now = DateTime.now();
    if (DateUtils.isSameDay(now, date)) return context.l10n.today;
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    if (DateUtils.isSameDay(yesterday, date)) return context.l10n.yesterday;
    return DateFormat.yMMMd(context.l10n.localeName).format(date);
  }

  Widget _buildEmpty() {
    return AppEmptyState(
      icon: Icons.receipt_long_outlined,
      title: context.l10n.noBillsYet,
      message: context.l10n.createFirstBill,
      secondaryAction: TestKeys.tag(
        TestKeys.createBillBtn,
        FilledButton.icon(
          onPressed: () => _openBillCreator(BillingEntryMode.manual),
          icon: const Icon(Icons.receipt_long_rounded),
          label: Text(context.l10n.createBill),
        ),
        button: true,
      ),
    );
  }
}

enum _BillsMenuAction { settings, help }
