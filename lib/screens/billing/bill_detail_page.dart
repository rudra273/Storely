part of '../bills_screen.dart';

enum _BillMenuAction {
  paymentStatus,
  edit,
  returnItems,
  whatsapp,
  profit,
  history,
  cancel,
}

class _BillDetailPage extends StatefulWidget {
  final BillPageEntry initial;
  final CheckoutScope scope;
  final VoidCallback onChanged;
  final Future<bool> Function(Bill) onCancel;
  final Future<bool> Function(Bill) onEdit;
  final Future<bool> Function(Bill) onReturn;
  final Future<bool> Function(Bill) onRecordPayment;
  final Future<bool> Function(Bill, bool, String?, String?) onStatusChanged;
  final Future<void> Function(Bill) onSendWhatsApp;
  final Future<void> Function(BuildContext, Bill) onShare;

  const _BillDetailPage({
    required this.initial,
    required this.scope,
    required this.onChanged,
    required this.onCancel,
    required this.onEdit,
    required this.onReturn,
    required this.onRecordPayment,
    required this.onStatusChanged,
    required this.onSendWhatsApp,
    required this.onShare,
  });

  @override
  State<_BillDetailPage> createState() => _BillDetailPageState();
}

class _BillDetailPageState extends State<_BillDetailPage> {
  late Bill _bill = widget.initial.bill;
  late bool _waitingToSync = widget.initial.waitingToSync;
  List<BillPayment> _payments = [];
  bool _loading = true;
  bool _loadFailed = false;
  bool _busy = false;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final details = await DatabaseHelper.instance.getActiveBillDetails(_bill);
      if (!mounted) return;
      final current = await isCurrentHomeSearchScope(widget.scope);
      if (!mounted) return;
      if (details == null || !current) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
        return;
      }
      setState(() {
        _bill = details.bill;
        _payments = details.payments;
        _waitingToSync = details.waitingToSync;
        _loading = false;
      });
    } catch (error) {
      debugPrint('Bill detail failed to load: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _mutate(
    Future<bool> Function(Bill) action, {
    bool closeOnSuccess = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final current = await isCurrentHomeSearchScope(widget.scope);
      if (!mounted) return;
      if (!current) {
        setState(() => _loadFailed = true);
        return;
      }
      final changed = await action(_bill);
      if (!changed || !mounted) return;
      widget.onChanged();
      if (closeOnSuccess) {
        Navigator.of(context).pop();
      } else {
        await _load();
      }
    } catch (error) {
      debugPrint('Bill detail action failed: $error');
      if (mounted) _showMessage(context.l10n.actionFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _togglePaidStatus(Bill bill) async {
    final l10n = context.l10n;
    if (bill.isPaid) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.markUnpaidQuestion),
          content: Text(l10n.markUnpaidWarning(rupees(bill.paidAmount))),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.keepPaid),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: StorelyTheme.destructiveButton(context),
              child: Text(l10n.markUnpaid),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return false;
      return widget.onStatusChanged(bill, false, null, null);
    }
    final method = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.paymentMethod),
        content: Text(l10n.howWasBillPaid),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, 'cash'),
            icon: const Icon(Icons.payments_outlined),
            label: Text(l10n.cash),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, 'online'),
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: Text(l10n.online),
          ),
        ],
      ),
    );
    if (!mounted || method == null) return false;
    final reference = method == 'online'
        ? await showDialog<String>(
            context: context,
            builder: (_) => const _TransactionIdDialog(),
          )
        : null;
    if (!mounted) return false;
    return widget.onStatusChanged(bill, true, method, reference);
  }

  void _showMessage(String message, {VoidCallback? onRetry}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        // An action keeps a snackbar up until tapped; let it time out.
        persist: false,
        action: onRetry == null
            ? null
            : SnackBarAction(label: context.l10n.retry, onPressed: onRetry),
      ),
    );
  }

  Future<void> _print() async {
    if (_printing || !mounted) return;
    setState(() => _printing = true);
    try {
      final printer = ThermalPrinterService.instance;
      if (printer.isConfigured) {
        await printer.printBill(_bill);
      } else {
        await BillShare.printPdf(_bill);
      }
    } on PrinterException catch (error) {
      if (mounted) _showMessage(error.message, onRetry: _print);
    } catch (error) {
      debugPrint('Could not print bill: $error');
      if (mounted) _showMessage(context.l10n.billPrintFailed, onRetry: _print);
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Future<void> _share() async {
    try {
      await widget.onShare(context, _bill);
    } catch (error) {
      debugPrint('Could not open bill sharing: $error');
      if (mounted) _showMessage(context.l10n.actionFailed);
    }
  }

  void _handleMenu(_BillMenuAction action) {
    switch (action) {
      case _BillMenuAction.paymentStatus:
        _mutate(_togglePaidStatus);
      case _BillMenuAction.edit:
        _mutate(widget.onEdit);
      case _BillMenuAction.returnItems:
        _mutate(widget.onReturn);
      case _BillMenuAction.whatsapp:
        widget.onSendWhatsApp(_bill);
      case _BillMenuAction.profit:
        showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _BillProfitSheet(bill: _bill),
        ).then((saved) {
          // The page holds the old commission until it is read again.
          if (saved == true && mounted) _load();
        });
      case _BillMenuAction.history:
        showBillHistory(context, _bill);
      case _BillMenuAction.cancel:
        _mutate(widget.onCancel, closeOnSuccess: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bill = _bill;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(billDisplayId(bill)),
          actions: [
            if (!_loading && !_loadFailed)
              ValueListenableBuilder<CloudState>(
                valueListenable: CloudService.instance.state,
                builder: (context, cloud, _) =>
                    PopupMenuButton<_BillMenuAction>(
                      enabled: !_busy,
                      tooltip: l10n.more,
                      onSelected: _handleMenu,
                      itemBuilder: (_) => [
                        if (!bill.isCreditNote &&
                            canDo(
                              bill.isPaid ? ShopJob.returns : ShopJob.billing,
                            ))
                          PopupMenuItem(
                            value: _BillMenuAction.paymentStatus,
                            child: Text(
                              bill.isPaid ? l10n.markUnpaid : l10n.markPaid,
                            ),
                          ),
                        if (cloud.isAdmin && !bill.isCreditNote)
                          PopupMenuItem(
                            value: _BillMenuAction.edit,
                            child: Text(l10n.edit),
                          ),
                        if (canDo(ShopJob.returns) && !bill.isCreditNote)
                          PopupMenuItem(
                            value: _BillMenuAction.returnItems,
                            child: Text(l10n.returnItems),
                          ),
                        if (!bill.isCreditNote)
                          PopupMenuItem(
                            value: _BillMenuAction.whatsapp,
                            child: Text(l10n.whatsapp),
                          ),
                        if (canSeeCost && !bill.isCreditNote)
                          PopupMenuItem(
                            value: _BillMenuAction.profit,
                            child: Text(l10n.viewProfit),
                          ),
                        PopupMenuItem(
                          value: _BillMenuAction.history,
                          child: Text(l10n.history),
                        ),
                        if (canDo(ShopJob.returns))
                          PopupMenuItem(
                            value: _BillMenuAction.cancel,
                            child: Text(
                              l10n.cancelBill,
                              style: TextStyle(
                                color: AppColors.dangerOf(context),
                              ),
                            ),
                          ),
                      ],
                    ),
              ),
          ],
        ),
        body: _loadFailed
            ? AppErrorState(title: l10n.billDetailLoadFailed, onRetry: _load)
            : _loading
            ? const AppSkeletonList()
            : SafeArea(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _BillDetailHeader(
                              bill: bill,
                              waitingToSync: _waitingToSync,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _busy ? null : _share,
                                  icon: const Icon(Icons.ios_share_rounded),
                                  label: Text(l10n.share),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _busy || _printing ? null : _print,
                                  icon: const Icon(Icons.print_outlined),
                                  label: Text(l10n.print),
                                ),
                                if (!bill.isCreditNote &&
                                    bill.balanceDue > 0.005)
                                  FilledButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _mutate(widget.onRecordPayment),
                                    icon: const Icon(Icons.payments_outlined),
                                    label: Text(l10n.recordPayment),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            SectionHeader(title: l10n.items),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      sliver: SliverList.builder(
                        itemCount: bill.items.length,
                        itemBuilder: (_, index) {
                          final item = bill.items[index];
                          return CompactListRow(
                            title: item.productName,
                            subtitle:
                                '${item.quantityLabel} × ${item.priceLabel}',
                            trailing: Text(
                              rupees(item.subtotal),
                              style: AppText.subtitle,
                            ),
                          );
                        },
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      sliver: SliverToBoxAdapter(
                        child: _BillDetailTotals(bill: bill),
                      ),
                    ),
                    if (_payments.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          0,
                          AppSpacing.lg,
                          AppSpacing.lg,
                        ),
                        sliver: SliverMainAxisGroup(
                          slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: SectionHeader(title: l10n.payments),
                              ),
                            ),
                            SliverList.builder(
                              itemCount: _payments.length,
                              itemBuilder: (_, index) {
                                final payment = _payments[index];
                                final date = DateFormat.yMMMd(
                                  context.dateLocale,
                                ).format(payment.receivedAt);
                                return CompactListRow(
                                  title: _localizedPaymentMethod(
                                    context,
                                    payment.paymentMethod,
                                  ),
                                  subtitle: [
                                    date,
                                    if (payment.paymentReference?.isNotEmpty ==
                                        true)
                                      payment.paymentReference!,
                                  ].join(' · '),
                                  trailing: Text(
                                    rupees(payment.amount),
                                    style: AppText.subtitle,
                                  ),
                                );
                              },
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

String _localizedPaymentMethod(BuildContext context, String method) =>
    switch (method) {
      'cash' || '' => context.l10n.cash,
      'online' => context.l10n.online,
      'card' => context.l10n.cardPayment,
      'bank' || 'bank_transfer' => context.l10n.bankPayment,
      'credit' => context.l10n.creditPayment,
      'mixed' => context.l10n.mixedPayment,
      'upi' => 'UPI',
      _ => _paymentMethodLabel(method),
    };

class _BillDetailHeader extends StatelessWidget {
  final Bill bill;
  final bool waitingToSync;
  const _BillDetailHeader({required this.bill, required this.waitingToSync});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = DateFormat.yMMMd(context.dateLocale).format(bill.createdAt);
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(bill.createdAt));
    final cloud = CloudService.instance.state.value;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  isWalkInName(bill.customerName)
                      ? l10n.walkIn
                      : bill.customerName,
                  style: AppText.title,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _BillStatus(bill: bill),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _BillMetaRow(icon: Icons.event_outlined, text: '$date · $time'),
          if (waitingToSync && cloud.isConfigured && cloud.isSignedIn)
            _BillMetaRow(
              icon: Icons.cloud_upload_outlined,
              text: l10n.waitingToSync,
            ),
          if (bill.isCreditNote && bill.originalBillNumber != null)
            _BillMetaRow(
              icon: Icons.undo_rounded,
              text: [
                l10n.againstInvoice(bill.originalBillNumber!),
                if (bill.cancelReason != null) bill.cancelReason!,
              ].join(' · '),
            ),
          if (bill.customerPhone != null)
            _BillMetaRow(icon: Icons.phone_outlined, text: bill.customerPhone!),
          if (bill.customerGstin != null)
            _BillMetaRow(
              icon: Icons.badge_outlined,
              text: 'GSTIN ${bill.customerGstin}',
            ),
          if (bill.customerGstLegalName != null)
            _BillMetaRow(
              icon: Icons.business_center_outlined,
              text: bill.customerGstLegalName!,
            ),
          if (bill.customerGstTradeName != null)
            _BillMetaRow(
              icon: Icons.storefront_outlined,
              text: bill.customerGstTradeName!,
            ),
          if (bill.customerAddressSnapshot != null)
            _BillMetaRow(
              icon: Icons.location_on_outlined,
              text: bill.customerAddressSnapshot!,
            ),
          if (bill.placeOfSupplyStateCode != null)
            _BillMetaRow(
              icon: Icons.map_outlined,
              text:
                  '${l10n.bsInvoicePlaceOfSupply} ${bill.placeOfSupplyStateCode}',
            ),
          if (bill.notes != null)
            _BillMetaRow(icon: Icons.notes_outlined, text: bill.notes!),
        ],
      ),
    );
  }
}

class _BillDetailTotals extends StatelessWidget {
  final Bill bill;
  const _BillDetailTotals({required this.bill});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final gst = bill.cgstAmount + bill.sgstAmount + bill.igstAmount;
    return AppCard(
      child: Column(
        children: [
          _AmountRow(label: l10n.subtotal, value: rupees(bill.subtotalAmount)),
          if (bill.discountAmount.abs() > 0.005)
            _AmountRow(
              label: l10n.bsDiscount,
              value: signedRupees(-bill.discountAmount),
            ),
          if (gst.abs() > 0.005)
            _AmountRow(label: l10n.bsGstTotal, value: rupees(gst)),
          if (bill.cessAmount.abs() > 0.005)
            _AmountRow(label: l10n.cessAmount, value: rupees(bill.cessAmount)),
          const Divider(height: AppSpacing.lg),
          _AmountRow(label: l10n.total, value: rupees(bill.totalAmount)),
          if (!bill.isCreditNote) ...[
            _AmountRow(label: l10n.paid, value: rupees(bill.paidAmount)),
            _AmountRow(label: l10n.balance, value: rupees(bill.balanceDue)),
          ],
          if (bill.transactionReference != null)
            _AmountRow(
              label: l10n.transactionId,
              value: bill.transactionReference!,
            ),
        ],
      ),
    );
  }
}
