part of '../parties_screen.dart';

/// One party: details, balance, actions and its statement (ledger).
class PartyDetailScreen extends StatefulWidget {
  final int partyId;

  const PartyDetailScreen({super.key, required this.partyId});

  @override
  State<PartyDetailScreen> createState() => _PartyDetailScreenState();
}

class _PartyDetailScreenState extends State<PartyDetailScreen> {
  PartySummary? _summary;
  List<PartyStatementEntry> _statement = const [];

  /// The customer's bills (for payments, reminders and the PDF statement).
  List<Bill> _bills = const [];
  PartySettings _settings = const PartySettings();

  /// The customer's own item prices; null when party-wise prices are off.
  List<PartyItemPrice>? _itemPrices;
  bool _loading = true;
  Object? _loadError;
  bool _busy = false;

  bool get _canEdit => _summary?.party.isSupplier ?? false
      ? canDo(ShopJob.purchases)
      : DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = DatabaseHelper.instance;
    try {
      final summary = await db.getPartySummary(widget.partyId);
      if (summary == null) {
        if (mounted) Navigator.pop(context);
        return;
      }
      final statement = await db.getPartyStatement(summary.party);
      final bills = summary.party.isCustomer
          ? await db.getAllBills(partyId: widget.partyId)
          : const <Bill>[];
      final settings = await db.getPartySettings();
      final itemPrices =
          summary.party.isCustomer &&
              (await db.getItemSettings()).partyWisePrice
          ? await db.getPartyItemPrices(widget.partyId)
          : null;
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _statement = statement;
        _bills = bills;
        _settings = settings;
        _itemPrices = itemPrices;
        _loadError = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error;
      });
      // The page itself says so when it has nothing to show.
      if (_summary == null) return;
      _toast('Could not load party: ${friendlyError(error)}');
    }
  }

  Future<void> _retry() {
    setState(() => _loading = true);
    return _load();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs [action] once at a time; failures show as a snackbar.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        _toast(
          error is ArgumentError ? '${error.message}' : friendlyError(error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Bill> get _unpaidBills =>
      _bills.where((bill) => bill.balanceDue > 0.005).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<Party>(
      MaterialPageRoute(
        builder: (_) => PartyFormScreen(party: _summary!.party),
      ),
    );
    if (saved != null) await _load();
  }

  Future<void> _delete() async {
    final party = _summary!.party;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete party?'),
        content: Text(
          '"${party.name}" is removed from your parties. Bills and purchases '
          'already made keep their details.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('party-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            style: StorelyTheme.destructiveButton(context),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await DatabaseHelper.instance.deleteParty(party.id!);
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _recordPayment() async {
    final unpaid = _unpaidBills;
    if (unpaid.isEmpty) {
      _toast('No unpaid bills for this party');
      return;
    }
    final due = unpaid.fold<double>(0, (sum, bill) => sum + bill.balanceDue);
    final entry = await showDialog<PaymentEntry>(
      context: context,
      builder: (_) => RecordPaymentDialog(
        balanceDue: due,
        title: 'Payment from ${_summary!.party.name}',
      ),
    );
    if (entry == null || !mounted) return;
    await _run(() async {
      final settled = await DatabaseHelper.instance.recordCustomerPayment(
        billIds: [for (final bill in unpaid) bill.id!],
        amount: entry.amount,
        paymentMethod: entry.method,
        paymentReference: entry.reference,
      );
      await _load();
      if (mounted) {
        _toast(
          '${rupees(entry.amount)} received, settled against $settled '
          'bill${settled == 1 ? '' : 's'} (oldest first)',
        );
      }
    });
  }

  Future<void> _remind() async {
    final party = _summary!.party;
    await _run(() async {
      final db = DatabaseHelper.instance;
      final shop = await db.getShopProfile();
      final settings = await db.getBillSettings();
      final link = DuesReminder.whatsAppLink(
        party.phone,
        DuesReminder.message(
          customerName: party.name,
          shopName: shop?.name ?? 'our shop',
          unpaidBills: _unpaidBills,
          upiId: settings.upiId,
        ),
      );
      if (link == null) {
        _toast('Add a mobile number to send a reminder');
        return;
      }
      final opened = await launchUrl(
        link,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _toast('Unable to open WhatsApp');
    });
  }

  Future<void> _shareStatement() async {
    final party = _summary!.party;
    await _run(() async {
      final db = DatabaseHelper.instance;
      final bytes = await StatementPdfGenerator.generate(
        customerName: party.name,
        customerPhone: _displayPhone(party.phone),
        bills: _bills,
        shop: await db.getShopProfile(),
        settings: await db.getBillSettings(),
      );
      final safeName = party.name.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '-');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'Statement-$safeName.pdf',
      );
    });
  }

  Future<void> _openItemPrices() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PartyItemPricesScreen(party: _summary!.party),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _paySupplier() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SupplierPaymentsScreen(supplier: _summary!.party),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    return Scaffold(
      backgroundColor: AppColors.surfaceOf(context),
      appBar: AppBar(
        title: Text(summary?.party.name ?? 'Party'),
        actions: [
          if (summary != null && _canEdit) ...[
            IconButton(
              key: const ValueKey('party-edit'),
              tooltip: 'Edit party',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _edit,
            ),
            PopupMenuButton<VoidCallback>(
              tooltip: context.l10n.more,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  key: const ValueKey('party-delete'),
                  value: _delete,
                  child: Text(
                    context.l10n.delete,
                    style: TextStyle(color: AppColors.dangerOf(context)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: !_loading && summary == null && _loadError != null
          ? AppErrorState(error: _loadError, onRetry: _retry)
          : _loading || summary == null
          ? const AppSkeletonList()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
                children: [
                  _PartyHeader(summary: summary, settings: _settings),
                  _PartyActions(
                    party: summary.party,
                    busy: _busy,
                    canEdit: _canEdit,
                    onRecordPayment: _recordPayment,
                    onRemind: _remind,
                    onStatement: _shareStatement,
                    onPaySupplier: _paySupplier,
                  ),
                  if (_itemPrices case final prices?) ...[
                    const Divider(height: 1),
                    ListTile(
                      key: const ValueKey('party-item-prices'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      leading: Icon(
                        Icons.price_change_outlined,
                        color: AppColors.tintOf(context),
                      ),
                      title: const Text('Item prices', style: AppText.body),
                      subtitle: Text(
                        prices.isEmpty
                            ? 'Set this customer\'s own price for items'
                            : '${prices.length} item${prices.length == 1 ? '' : 's'} '
                                  'at a special price',
                        style: AppText.caption.copyWith(
                          color: AppColors.secondaryLabelOf(context),
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _openItemPrices,
                    ),
                  ],
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.xs,
                    ),
                    child: Text('Statement', style: AppText.title),
                  ),
                  if (_statement.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        summary.party.isSupplier && !_canEdit
                            ? 'Purchases are visible to the shop owner only.'
                            : 'No transactions yet',
                        style: AppText.caption.copyWith(
                          color: AppColors.secondaryLabelOf(context),
                        ),
                      ),
                    )
                  else
                    for (final entry in _statement.reversed)
                      _StatementRow(
                        entry: entry,
                        supplier: summary.party.isSupplier,
                      ),
                ],
              ),
            ),
    );
  }
}

class _PartyHeader extends StatelessWidget {
  final PartySummary summary;
  final PartySettings settings;

  const _PartyHeader({required this.summary, required this.settings});

  @override
  Widget build(BuildContext context) {
    final party = summary.party;
    final tone = _balanceTone(context, summary.balance);
    final muted = AppColors.secondaryLabelOf(context);
    final details = [
      ?_displayPhone(party.phone),
      if (party.gstin case final gstin?) 'GSTIN $gstin',
      ?party.billingAddress,
      if (party.creditPeriodDays case final days?) 'Credit $days days',
      if (party.creditLimit case final limit?) 'Limit ${rupees(limit)}',
      for (final field in settings.customFields)
        if (party.customFields[field.id] case final value?)
          '${field.name}: $value',
    ];
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _PartyInitials(name: party.name),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      party.name,
                      key: const ValueKey('party-detail-name'),
                      style: AppText.title,
                    ),
                    Text(
                      [
                        PartyType.label(party.type),
                        ?party.category,
                      ].join(' · '),
                      style: AppText.caption.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          for (final line in details) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(line, style: AppText.caption.copyWith(color: muted)),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tone.label,
                    style: AppText.subtitle.copyWith(color: tone.color),
                  ),
                ),
                Text(
                  rupees(summary.balance.abs()),
                  key: const ValueKey('party-detail-balance'),
                  style: AppText.title.copyWith(color: tone.color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PartyActions extends StatelessWidget {
  final Party party;
  final bool busy;
  final bool canEdit;
  final VoidCallback onRecordPayment;
  final VoidCallback onRemind;
  final VoidCallback onStatement;
  final VoidCallback onPaySupplier;

  const _PartyActions({
    required this.party,
    required this.busy,
    required this.canEdit,
    required this.onRecordPayment,
    required this.onRemind,
    required this.onStatement,
    required this.onPaySupplier,
  });

  @override
  Widget build(BuildContext context) {
    final actions = party.isSupplier
        ? [
            if (canEdit)
              (
                key: 'party-pay-supplier',
                icon: Icons.payments_outlined,
                label: 'Pay supplier',
                onTap: onPaySupplier,
              ),
          ]
        : [
            if (canDo(ShopJob.billing))
              (
                key: 'party-record-payment',
                icon: Icons.payments_outlined,
                label: 'Payment in',
                onTap: onRecordPayment,
              ),
            (
              key: 'party-remind',
              icon: Icons.chat_outlined,
              label: 'Remind',
              onTap: onRemind,
            ),
            (
              key: 'party-statement',
              icon: Icons.description_outlined,
              label: 'Statement',
              onTap: onStatement,
            ),
          ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Row(
        children: [
          for (final action in actions) ...[
            if (action != actions.first) const SizedBox(width: AppSpacing.sm),
            Expanded(
              // Icon over label, so labels fit three across a phone.
              child: OutlinedButton(
                key: ValueKey(action.key),
                onPressed: busy ? null : action.onTap,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.sm,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(action.icon, size: 20),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      action.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatementRow extends StatelessWidget {
  final PartyStatementEntry entry;
  final bool supplier;

  const _StatementRow({required this.entry, required this.supplier});

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    final date = DateFormat(
      'd MMM yyyy',
      context.dateLocale,
    ).format(entry.date);
    // A supplier's statement counts what the shop owes, so a purchase adds.
    final change = supplier ? -entry.amount : entry.amount;
    final balance = supplier ? -entry.balanceAfter : entry.balanceAfter;
    // Titles come from the database helper; only payments that settle are green.
    final isPayment = entry.title.startsWith('Payment') && change < 0;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      title: Text(entry.title, style: AppText.body),
      subtitle: Text(
        [date, ?entry.reference].join(' · '),
        style: AppText.caption.copyWith(color: muted),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${change >= 0 ? '+' : '−'}${rupees(entry.amount.abs())}',
            style: AppText.subtitle.copyWith(
              color: isPayment
                  ? AppColors.successOf(context)
                  : AppColors.labelOf(context),
            ),
          ),
          Text(
            context.l10n.partyBalanceAfter(rupees(balance)),
            style: AppText.caption.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}
