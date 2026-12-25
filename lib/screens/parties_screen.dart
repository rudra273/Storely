import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/bill.dart';
import '../models/party.dart';
import '../models/party_settings.dart';
import '../models/product.dart';
import '../services/dues_reminder.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../utils/statement_pdf_generator.dart';
import 'shared/record_payment_dialog.dart';
import 'supplier_payments_screen.dart';
import 'job_gate.dart';
import '../models/shop_job.dart';

part 'parties/party_detail_screen.dart';
part 'parties/party_form_screen.dart';
part 'parties/party_item_prices.dart';
part 'parties/party_settings_screen.dart';
part 'parties/party_widgets.dart';

/// The Parties tab: every customer and supplier with what is still due.
class PartiesScreen extends StatefulWidget {
  final int refreshToken;

  const PartiesScreen({super.key, this.refreshToken = 0});

  @override
  State<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends State<PartiesScreen> {
  final _searchController = TextEditingController();
  List<PartySummary> _parties = const [];
  PartySettings _settings = const PartySettings();
  bool _loading = true;
  Object? _loadError;

  /// The open tab: [PartyType.customer] or [PartyType.supplier].
  String _type = PartyType.customer;
  String? _category;

  /// Unpaid amount on bills with no saved customer.
  double _walkInDues = 0;

  /// Balance chip: everyone, those with money due, or settled.
  _PartyBalanceFilter _balance = _PartyBalanceFilter.all;

  /// The add button shows its label until the list scrolls down.
  bool _fabExtended = true;

  bool get _canEditSettings =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  /// Suppliers belong to Purchases; customers to the owner and admins.
  bool get _canEdit =>
      _type == PartyType.supplier ? canDo(ShopJob.purchases) : _canEditSettings;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_searchChanged);
    _load();
  }

  void _searchChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant PartiesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final db = DatabaseHelper.instance;
      final parties = await db.getPartySummaries();
      final settings = await db.getPartySettings();
      final walkInDues = await db.walkInDues();
      if (!mounted) return;
      setState(() {
        _parties = parties;
        _walkInDues = walkInDues;
        _settings = settings;
        if (!settings.categories.contains(_category)) _category = null;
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
      if (_parties.isEmpty) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load parties: ${friendlyError(error)}'),
        ),
      );
    }
  }

  Future<void> _retry() {
    setState(() => _loading = true);
    return _load();
  }

  /// Money due in the open tab's direction: what a customer owes you, or
  /// what you owe a supplier.
  double _owed(PartySummary p) =>
      _type == PartyType.supplier ? p.toPay : p.toCollect;

  static bool _isSettled(PartySummary p) => p.balance.abs() <= 0.005;

  List<PartySummary> get _visible {
    final query = _searchController.text.trim().toLowerCase();
    final digits = query.replaceAll(RegExp(r'[^0-9]'), '');
    final list = [
      for (final summary in _parties)
        if (summary.party.type == _type &&
            (_category == null || summary.party.category == _category) &&
            switch (_balance) {
              _PartyBalanceFilter.all => true,
              _PartyBalanceFilter.due => _owed(summary) > 0,
              _PartyBalanceFilter.settled => _isSettled(summary),
            } &&
            (query.isEmpty ||
                summary.party.name.toLowerCase().contains(query) ||
                (digits.isNotEmpty &&
                    (summary.party.phone ?? '').contains(digits))))
          summary,
    ];
    // Biggest amount owed first; everyone else by name.
    list.sort((a, b) {
      final byOwed = _owed(b).compareTo(_owed(a));
      if (byOwed != 0) return byOwed;
      return a.party.name.toLowerCase().compareTo(b.party.name.toLowerCase());
    });
    return list;
  }

  Future<void> _pickCategory() async {
    final l10n = context.l10n;
    final picked = await showAppOptionSheet<String>(
      context,
      title: l10n.partiesCategory,
      builder: (sheet) {
        Widget row(String value, String label, bool on) => AppSheetOption(
          key: ValueKey('parties-category-$value'),
          leading: AppOptionIcon(
            on ? Icons.check_rounded : Icons.sell_outlined,
          ),
          title: label,
          onTap: () => Navigator.of(sheet).pop(value),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // '' is "all": a null pop means the sheet was dismissed.
            row('', l10n.partiesAllCategories, _category == null),
            for (final name in _settings.categories)
              row(name, name, _category == name),
          ],
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _category = picked.isEmpty ? null : picked);
  }

  Future<void> _create() async {
    final saved = await Navigator.of(context).push<Party>(
      MaterialPageRoute(builder: (_) => PartyFormScreen(initialType: _type)),
    );
    if (saved == null || !mounted) return;
    // Show the new party's tab, so it is in the list.
    setState(() => _type = saved.type);
    await _load();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const PartySettingsScreen()),
    );
    if (mounted) await _load();
  }

  Future<void> _open(PartySummary summary) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PartyDetailScreen(partyId: summary.party.id!),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final customers = _type == PartyType.customer;
    final ofType = _parties.where((p) => p.party.type == _type).toList();
    final owing = ofType.where((p) => _owed(p) > 0).toList();
    final owedTotal = owing.fold<double>(0, (sum, p) => sum + _owed(p));
    final customerCount = _parties
        .where((p) => p.party.type == PartyType.customer)
        .length;
    final visible = _visible;
    final query = _searchController.text.trim();
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(l10n.partiesTitle, overflow: TextOverflow.ellipsis),
            ),
            if (_parties.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              HeaderCount(_parties.length),
            ],
          ],
        ),
        actions: [
          if (_canEditSettings)
            IconButton(
              key: const ValueKey('parties-settings'),
              tooltip: l10n.partiesSettings,
              icon: const Icon(Icons.tune_rounded),
              onPressed: _openSettings,
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      // No default scale-and-turn when the button appears.
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      floatingActionButton: _canEdit && !_loading && _parties.isNotEmpty
          ? AppExtendedFab(
              label: customers
                  ? l10n.partiesAddCustomer
                  : l10n.partiesAddSupplier,
              icon: Icons.person_add_alt_1_rounded,
              extended: _fabExtended,
              onPressed: _create,
              buttonKey: const ValueKey('parties-create'),
            )
          : null,
      body: _loading
          ? const AppSkeletonList()
          : _parties.isEmpty && _loadError != null
          ? AppErrorState(error: _loadError, onRetry: _retry)
          : _parties.isEmpty
          ? AppEmptyState(
              art: AppArts.parties,
              title: l10n.partiesEmptyTitle,
              message: l10n.partiesEmptyMessage,
              actionKey: const ValueKey('parties-create'),
              actionLabel: customers
                  ? l10n.partiesAddCustomer
                  : l10n.partiesAddSupplier,
              actionIcon: Icons.person_add_alt_1_rounded,
              onAction: _canEdit ? _create : null,
            )
          : NotificationListener<UserScrollNotification>(
              onNotification: (n) {
                final extend = n.direction != ScrollDirection.reverse;
                if (n.direction != ScrollDirection.idle &&
                    extend != _fabExtended) {
                  setState(() => _fabExtended = extend);
                }
                return false;
              },
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      0,
                    ),
                    sliver: SliverList.list(
                      children: [
                        AppSearchBar(
                          controller: _searchController,
                          hint: l10n.partiesSearchHint,
                          clearTooltip: l10n.clearSearch,
                          fieldKey: const ValueKey('parties-search'),
                          clearKey: const ValueKey('parties-search-clear'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _PartySegment(
                          type: _type,
                          customers: customerCount,
                          suppliers: _parties.length - customerCount,
                          onChanged: (type) => setState(() => _type = type),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _PartySummaryCard(
                          key: ValueKey(
                            customers ? 'parties-to-collect' : 'parties-to-pay',
                          ),
                          customers: customers,
                          amount: owedTotal,
                          count: owing.length,
                          walkIn: customers ? _walkInDues : 0,
                        ),
                      ],
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      key: const ValueKey('parties-chips'),
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          for (final (filter, label) in [
                            (_PartyBalanceFilter.all, l10n.partiesChipAll),
                            (
                              _PartyBalanceFilter.due,
                              customers
                                  ? l10n.partiesToCollect
                                  : l10n.partiesToPay,
                            ),
                            (_PartyBalanceFilter.settled, l10n.partiesSettled),
                          ]) ...[
                            AppFilterChip(
                              key: ValueKey('parties-balance-${filter.name}'),
                              label: label,
                              selected: _balance == filter,
                              onTap: () => setState(() => _balance = filter),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                          ],
                          if (_settings.categories.isNotEmpty) ...[
                            const AppChipDivider(),
                            const SizedBox(width: AppSpacing.xs),
                            AppFilterChip(
                              key: const ValueKey('parties-filter-category'),
                              label: _category ?? l10n.partiesCategory,
                              selected: _category != null,
                              trailingIcon: Icons.keyboard_arrow_down_rounded,
                              onTap: _pickCategory,
                              clearTooltip: l10n.partiesAllCategories,
                              onClear: _category == null
                                  ? null
                                  : () => setState(() => _category = null),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (visible.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: AppEmptyState(
                        art: AppArts.search,
                        title: l10n.partiesNoneHere,
                        message: query.isNotEmpty
                            ? l10n.partiesNoMatch(query)
                            : l10n.partiesNoneInFilter,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        96,
                      ),
                      sliver: SliverList.separated(
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 0.75,
                          thickness: 0.75,
                          color: AppColors.separatorOf(context),
                        ),
                        itemBuilder: (_, index) => _PartyRow(
                          summary: visible[index],
                          onTap: () => _open(visible[index]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// The Parties balance chips.
enum _PartyBalanceFilter { all, due, settled }
