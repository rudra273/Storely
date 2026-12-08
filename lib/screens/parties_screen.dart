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
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        title: _searchOpen
            ? TextField(
                key: const ValueKey('parties-search'),
                controller: _searchController,
                autofocus: true,
                style: AppText.body.copyWith(color: AppColors.labelOf(context)),
                cursorColor: AppColors.accentOf(context),
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  hintText: 'Search name or phone',
                  hintStyle: AppText.body.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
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
          : Column(
              children: [
                Expanded(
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
                            Divider(
                              height: 0.75,
                              thickness: 0.75,
                              color: AppColors.separatorOf(context),
                            ),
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
                                        bottom: AppSpacing.md,
                                      ),
                                      itemCount: visible.length,
                                      separatorBuilder: (_, _) => Divider(
                                        height: 0.75,
                                        thickness: 0.75,
                                        indent: AppSpacing.lg + 38 + AppSpacing.md,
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
                if (_canEdit)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevatedOf(context),
                      border: Border(
                        top: BorderSide(
                          color: AppColors.separatorOf(context),
                          width: 0.75,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        10,
                        AppSpacing.lg,
                        10,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const ValueKey('parties-create'),
                          onPressed: _create,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.mdRadius,
                            ),
                          ),
                          icon: const Icon(
                            Icons.person_add_alt_1_rounded,
                            size: 18,
                          ),
                          label: const Text('Create Party'),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
