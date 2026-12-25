import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/purchase_document.dart';
import '../models/party.dart';
import '../services/cloud_service.dart';
import '../theme/app_theme.dart';
import 'purchases/purchase_widgets.dart';
import 'job_gate.dart';
import '../models/shop_job.dart';

class SupplierPaymentsScreen extends StatefulWidget {
  final Party supplier;
  final String? initialPurchaseUuid;
  final bool? isCloudLinkedOverride;

  const SupplierPaymentsScreen({
    super.key,
    required this.supplier,
    this.initialPurchaseUuid,
    this.isCloudLinkedOverride,
  });

  @override
  State<SupplierPaymentsScreen> createState() => _SupplierPaymentsScreenState();
}

class _SupplierPaymentsScreenState extends State<SupplierPaymentsScreen> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _notes = TextEditingController();
  late Future<Map<String, dynamic>> _statement;
  String? _selectedPurchaseUuid;
  String _method = 'cash';
  DateTime _date = DateTime.now();
  bool _busy = false;
  String? _error;

  String _day(DateTime value) => value.toIso8601String().substring(0, 10);

  bool get _isCloudLinked =>
      widget.isCloudLinkedOverride ??
      CloudService.instance.state.value.isCloudLinkedBuyer;

  @override
  void initState() {
    super.initState();
    _selectedPurchaseUuid = widget.initialPurchaseUuid;
    _reload();
  }

  void _reload() {
    _statement = DatabaseHelper.instance.supplierAccounting(
      widget.supplier.uuid,
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await DatabaseHelper.instance.queueSupplierPayment(
        widget.supplier.uuid,
        _amount.text.trim(),
        _method,
        _day(_date),
        purchaseUuid: _selectedPurchaseUuid,
        reference: _reference.text.trim().isEmpty
            ? null
            : _reference.text.trim(),
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );
      if (!mounted) return;
      _amount.clear();
      _reference.clear();
      _notes.clear();
      setState(_reload);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.spaySaved)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sync() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await CloudService.instance.syncNow(reason: 'Supplier payment');
      if (!mounted) return;
      setState(_reload);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reverseConfirmedPayment(String paymentUuid) async {
    final reasonController = TextEditingController();
    String? dialogError;
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(context.l10n.spayReverseTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.l10n.spayReverseBody),
              const SizedBox(height: 12),
              if (dialogError != null) ...[
                Text(
                  dialogError!,
                  style: TextStyle(color: AppColors.dangerOf(context)),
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
              child: Text(context.l10n.spayReverseAction),
            ),
          ],
        ),
      ),
    );
    reasonController.dispose();

    if (reason == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await CloudService.instance.reverseSupplierPayment(
        widget.supplier.uuid,
        paymentUuid,
        reason: reason,
      );
      if (!mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.spayReversed)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Map<String, dynamic>> _confirmedPaymentsFromReceipts(
    List<PurchaseDocument> receipts,
  ) {
    final byUuid = <String, Map<String, dynamic>>{};
    for (final receipt in receipts) {
      for (final payment in receipt.payments) {
        final uuid = payment['uuid']?.toString();
        if (uuid == null || uuid.isEmpty) continue;
        byUuid.putIfAbsent(uuid, () => Map<String, dynamic>.from(payment));
      }
    }
    final list = byUuid.values.toList()
      ..sort(
        (a, b) => (b['payment_date']?.toString() ?? '').compareTo(
          a['payment_date']?.toString() ?? '',
        ),
      );
    return list;
  }

  String _formatSyncFreshness(DateTime? lastSyncedAt) {
    if (lastSyncedAt == null) return context.l10n.spayNotSynced;
    final local = lastSyncedAt.toLocal();
    return context.l10n.spayLastSynced(
      DateFormat('d MMM yyyy, h:mm a', context.dateLocale).format(local),
    );
  }

  Widget _queueStatusBadge(BuildContext context, Map<String, Object?> row) {
    final syncState = row['sync_state']?.toString();
    final commandState = row['command_state']?.toString();
    final scheme = Theme.of(context).colorScheme;
    final bool isFailed =
        syncState == 'error' ||
        commandState == 'rejected' ||
        commandState == 'conflict';
    final (String label, Color bg, Color fg) = isFailed
        ? (
            context.l10n.spayFailed,
            scheme.errorContainer,
            scheme.onErrorContainer,
          )
        : syncState == 'synced'
        ? (
            context.l10n.spayConfirmed,
            scheme.primaryContainer,
            scheme.onPrimaryContainer,
          )
        : syncState == 'local'
        ? (
            context.l10n.spayLocal,
            scheme.surfaceContainerHighest,
            scheme.onSurfaceVariant,
          )
        : (
            context.l10n.spayPending,
            scheme.tertiaryContainer,
            scheme.onTertiaryContainer,
          );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: CloudService.instance.state,
    builder: (context, _, _) => Scaffold(
      appBar: navyAppBar(title: widget.supplier.name),
      body: !canDo(ShopJob.purchases)
          ? Center(child: Text(context.l10n.spayNoAccess))
          : FutureBuilder<Map<String, dynamic>>(
              future: _statement,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return AppErrorState(
                    title: context.l10n.spayLoadFailed,
                    error: snapshot.error,
                    onRetry: () => setState(_reload),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final data = snapshot.data!;
                final receipts = data['receipts'] as List<PurchaseDocument>;
                final queue = data['queue'] as List<Map<String, Object?>>;
                final summary = data['summary'] as SupplierBalanceSummary;
                final openReceipts = receipts
                    .where((r) => !r.isReversed && r.hasBalanceDue)
                    .toList();
                final effectiveSelection =
                    _selectedPurchaseUuid != null &&
                        openReceipts.any((r) => r.uuid == _selectedPurchaseUuid)
                    ? _selectedPurchaseUuid
                    : null;
                final confirmedPayments = _confirmedPaymentsFromReceipts(
                  receipts,
                );

                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            context.l10n.spayYouOwe,
                            style: AppText.subheadline.copyWith(
                              color: AppColors.secondaryLabelOf(context),
                            ),
                          ),
                          Text(
                            purchaseMoney(summary.projectedBalance),
                            style: AppText.title1.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppText.tabular,
                            ),
                          ),
                          if (summary.hasPendingPayments) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: StatusPill(
                                label: context.l10n.spayWaiting(
                                  purchaseMoney(summary.pendingPaymentsTotal),
                                ),
                                variant: PillVariant.warning,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _formatSyncFreshness(summary.lastSyncedAt),
                            style: AppText.footnote.copyWith(
                              color: AppColors.secondaryLabelOf(context),
                            ),
                          ),
                          if (summary.unrecordedReceiptsCount > 0) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              context.l10n.spayUnrecorded(
                                summary.unrecordedReceiptsCount,
                              ),
                              style: AppText.footnote.copyWith(
                                color: AppColors.secondaryLabelOf(context),
                              ),
                            ),
                          ],
                          if (summary.failedPaymentsCount > 0) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              context.l10n.spayFailedCount(
                                summary.failedPaymentsCount,
                              ),
                              style: AppText.footnote.copyWith(
                                color: AppColors.dangerOf(context),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (receipts.isNotEmpty) ...[
                      Text(
                        context.l10n.spayReceipts,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Column(
                          children: [
                            for (final receipt in receipts)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${purchaseDayText(context, receipt.date)} · ${receipt.invoiceNumber ?? context.l10n.purOne}',
                                ),
                                subtitle: Text(
                                  receipt.isReversed
                                      ? context.l10n.purReversed
                                      : purchasePaymentStatus(
                                          context,
                                          receipt,
                                        ).label,
                                ),
                                trailing: Text(
                                  receipt.isReversed
                                      ? context.l10n.purReversed
                                      : receipt.balanceDue == null
                                      ? context.l10n.spayNotRecorded
                                      : purchaseMoney(receipt.balanceDue!),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      context.l10n.recordPayment,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _error!,
                        style: TextStyle(color: AppColors.dangerOf(context)),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _amount,
                            enabled: !_busy,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: context.l10n.spayAmount,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          DropdownButtonFormField<String?>(
                            initialValue: effectiveSelection,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: context.l10n.spayAllocation,
                            ),
                            items: [
                              DropdownMenuItem<String?>(
                                value: null,
                                child: Text(context.l10n.spayFifo),
                              ),
                              for (final receipt in openReceipts)
                                DropdownMenuItem<String?>(
                                  value: receipt.uuid,
                                  child: Text(
                                    '${purchaseDayText(context, receipt.date)} · ${receipt.invoiceNumber ?? context.l10n.purOne} (${purchaseMoney(receipt.balanceDue!)})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: _busy
                                ? null
                                : (value) => setState(
                                    () => _selectedPurchaseUuid = value,
                                  ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          DropdownButtonFormField<String>(
                            initialValue: _method,
                            isExpanded: true,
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
                            onChanged: _busy
                                ? null
                                : (value) => setState(() => _method = value!),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      final date = await showDatePicker(
                                        context: context,
                                        initialDate: _date,
                                        firstDate: DateTime(2000),
                                        lastDate: DateTime.now(),
                                      );
                                      if (!mounted || date == null) return;
                                      setState(() => _date = date);
                                    },
                              icon: const Icon(Icons.event_outlined, size: 20),
                              label: Text(purchaseDay(context, _date)),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextField(
                            controller: _reference,
                            enabled: !_busy,
                            decoration: InputDecoration(
                              labelText: context.l10n.spayReference,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextField(
                            controller: _notes,
                            enabled: !_busy,
                            decoration: InputDecoration(
                              labelText: context.l10n.billNotesOptional,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          FilledButton(
                            onPressed: _busy ? null : _save,
                            child: Text(context.l10n.spaySave),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (queue.isNotEmpty)
                      OutlinedButton(
                        onPressed: _busy ? null : _sync,
                        child: Text(context.l10n.spaySync),
                      ),
                    if (confirmedPayments.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        context.l10n.spayConfirmedList,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (final payment in confirmedPayments)
                        Card(
                          child: ListTile(
                            title: Text(
                              '${purchaseMoney(payment['amount'].toString())} · ${supplierMethodLabel(context, payment['payment_method'] as String?)}',
                            ),
                            subtitle: Text(
                              [
                                purchaseDayText(
                                  context,
                                  payment['payment_date']?.toString() ?? '',
                                ),
                                if (payment['reference'] != null &&
                                    payment['reference'].toString().isNotEmpty)
                                  context.l10n.spayRef(
                                    '${payment['reference']}',
                                  ),
                                if (payment['notes'] != null &&
                                    payment['notes'].toString().isNotEmpty)
                                  payment['notes'].toString(),
                              ].where((s) => s.isNotEmpty).join(' · '),
                            ),
                            trailing:
                                _isCloudLinked && payment['reversed_at'] == null
                                ? TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _reverseConfirmedPayment(
                                            payment['uuid'].toString(),
                                          ),
                                    child: Text(context.l10n.spayReverse),
                                  )
                                : payment['reversed_at'] != null
                                ? Text(context.l10n.purReversed)
                                : null,
                          ),
                        ),
                    ],
                    if (queue.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        context.l10n.spayQueue,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (final row in queue)
                        () {
                          final payload = Map<String, dynamic>.from(
                            jsonDecode(row['payload'] as String) as Map,
                          );
                          final amountStr = payload['amount']?.toString();
                          final ref = payload['reference']?.toString();
                          final notes = payload['notes']?.toString();
                          return Card(
                            margin: const EdgeInsets.only(top: AppSpacing.sm),
                            child: ListTile(
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      amountStr != null
                                          ? '${purchaseMoney(amountStr)} · ${purchaseDayText(context, '${payload['payment_date'] ?? ''}')}'
                                          : row['created_at'].toString(),
                                    ),
                                  ),
                                  _queueStatusBadge(context, row),
                                ],
                              ),
                              subtitle: Text(
                                row['last_error']?.toString() ??
                                    [
                                      supplierMethodLabel(
                                        context,
                                        payload['payment_method'] as String?,
                                      ),
                                      if (payload['purchase_uuid'] != null)
                                        context.l10n.spayOneInvoice,
                                      if (ref != null && ref.isNotEmpty)
                                        context.l10n.spayRef(ref),
                                      if (notes != null && notes.isNotEmpty)
                                        notes,
                                    ].where((s) => s.isNotEmpty).join(' · '),
                              ),
                            ),
                          );
                        }(),
                    ],
                  ],
                );
              },
            ),
    ),
  );
}
