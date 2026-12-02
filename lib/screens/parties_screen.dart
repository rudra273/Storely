import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  bool _searchOpen = false;

  /// Null shows both customers and suppliers.
  String? _type;
  String? _category;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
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
      if (!mounted) return;
      setState(() {
        _parties = parties;
        _settings = settings;
        if (!settings.categories.contains(_category)) _category = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load parties: ${friendlyError(error)}'),
        ),
      );
    }
  }

  List<PartySummary> get _visible {
    final query = _searchController.text.trim().toLowerCase();
    final digits = query.replaceAll(RegExp(r'[^0-9]'), '');
    return [
      for (final summary in _parties)
        if ((_type == null || summary.party.type == _type) &&
            (_category == null || summary.party.category == _category) &&
            (query.isEmpty ||
                summary.party.name.toLowerCase().contains(query) ||
                (digits.isNotEmpty &&
                    (summary.party.phone ?? '').contains(digits))))
          summary,
    ];
  }

  Future<void> _create() async {
    final saved = await Navigator.of(context).push<Party>(
      MaterialPageRoute(builder: (_) => PartyFormScreen(initialType: _type)),
    );
    if (saved != null) await _load();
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
    final visible = _visible;
    return Scaffold(
      backgroundColor: AppColors.surfaceOf(context),
      appBar: AppBar(
        title: _searchOpen
            ? TextField(
                key: const ValueKey('parties-search'),
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search name or phone',
                  border: InputBorder.none,
                ),
                onChanged: (_) => setState(() {}),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Parties'),
                  if (_parties.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.sm),
                    HeaderCount(_parties.length),
                  ],
                ],
              ),
        actions: [
          IconButton(
            key: const ValueKey('parties-search-toggle'),
            tooltip: _searchOpen ? 'Close search' : 'Search parties',
            icon: Icon(
              _searchOpen ? Icons.close_rounded : Icons.search_rounded,
            ),
            onPressed: () => setState(() {
              _searchOpen = !_searchOpen;
              if (!_searchOpen) _searchController.clear();
            }),
          ),
          if (_canEdit)
            IconButton(
              key: const ValueKey('parties-settings'),
              tooltip: 'Party settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: _openSettings,
            ),
        ],
      ),
      body: _loading
          ? const AppSkeletonList()
          : Stack(
              children: [
                Positioned.fill(
                  child: _parties.isEmpty
                      ? AppEmptyState(
                          icon: Icons.people_outline_rounded,
                          title: 'No parties yet',
                          message:
                              'Add the customers you sell to and the suppliers '
                              'you buy from.',
                        )
                      : Column(
                          children: [
                            _PartyTotals(parties: _parties),
                            _PartyTypeFilter(
                              value: _type,
                              onChanged: (type) => setState(() => _type = type),
                              categories: _settings.categories,
                              category: _category,
                              onCategoryChanged: (category) =>
                                  setState(() => _category = category),
                            ),
                            const Divider(height: 1),
                            Expanded(
                              child: visible.isEmpty
                                  ? AppEmptyState(
                                      icon: Icons.search_off_rounded,
                                      title: 'No parties found',
                                      message:
                                          'Search for a different name or number.',
                                    )
                                  : ListView.separated(
                                      padding: const EdgeInsets.only(
                                        bottom: 96,
                                      ),
                                      itemCount: visible.length,
                                      separatorBuilder: (_, _) =>
                                          const Divider(height: 1),
                                      itemBuilder: (_, index) => _PartyRow(
                                        summary: visible[index],
                                        onTap: () => _open(visible[index]),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                ),
                if (_canEdit)
                  Positioned(
                    left: AppSpacing.lg,
                    right: AppSpacing.lg,
                    bottom: AppSpacing.lg,
                    child: FilledButton.icon(
                      key: const ValueKey('parties-create'),
                      onPressed: _create,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.amber,
                        foregroundColor: AppColors.navy,
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                        textStyle: AppText.label.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Create Party'),
                    ),
                  ),
              ],
            ),
    );
  }
}
