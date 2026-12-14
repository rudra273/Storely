import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'premium_request_screen.dart';
import '../db/database_helper.dart';
import '../theme/app_theme.dart';
import '../models/bill_settings.dart';
import '../invoice/templates/template_registry.dart';
import '../models/low_stock_threshold.dart';
import '../models/settings_search.dart';
import '../services/home_search.dart';
import '../models/pricing.dart';
import '../models/shop_profile.dart';
import '../services/app_lock_service.dart';
import '../services/cloud_service.dart';
import '../services/app_settings_service.dart';
import '../services/thermal/thermal_printer_service.dart';
import 'store/printer_setup_screen.dart';
import 'store/backup_sheet.dart';
import '../services/problem_report.dart';
import '../l10n/l10n.dart';
import 'shared/sync_status_widgets.dart';
import '../services/sync_status.dart';
import '../main.dart' show AppGate;
import 'about_app_screen.dart';
import 'privacy_policy_screen.dart';
import 'purchase_history_screen.dart';
import 'products_screen.dart';
import 'store/audit_log_screen.dart';
import 'store/bill_settings_screen.dart';
import 'store/store_profile_screen.dart';
import 'store/reminders_screen.dart';
import '../services/reminder_service.dart';

part 'store/store_panels.dart';
part 'store/cloud_setup_sheet.dart';
part 'store/members_sheet.dart';
part 'store/store_action_widgets.dart';
part 'store/store_dialogs.dart';
part 'store/app_settings_sheet.dart';
part 'store/businesses_screen.dart';

class StoreScreen extends StatefulWidget {
  final int refreshToken;

  const StoreScreen({super.key, this.refreshToken = 0});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  final _settingsSearch = TextEditingController();
  String _settingsQuery = '';
  int _loadGeneration = 0;
  CheckoutScope? _loadedScope;
  late (String?, CloudMembership, String?, String?) _cloudIdentity;
  SettingsEditBaseline? _settingsBaseline;
  String? _shopName;
  ShopProfile? _shopProfile;
  Uint8List? _logo;
  List<String> _categories = [];
  GlobalPricingSettings _pricingSettings = const GlobalPricingSettings();
  BillSettings _billSettings = BillSettings();
  String _nextBillNumber = '';
  double _lowStockThreshold = 5;
  int _remindersOn = 0;
  bool _isLoading = true;
  String? _appVersion;

  @override
  void initState() {
    super.initState();
    _settingsSearch.addListener(_onSettingsSearch);
    _cloudIdentity = _identity(CloudService.instance.state.value);
    CloudService.instance.state.addListener(_onCloudScope);
    _loadStoreData();
    _loadAppVersion();
  }

  (String?, CloudMembership, String?, String?) _identity(CloudState state) =>
      (state.user?.id, state.membership, state.shopRole, state.config?.url);

  void _onSettingsSearch() {
    if (mounted) setState(() => _settingsQuery = _settingsSearch.text.trim());
  }

  void _onCloudScope() {
    final next = _identity(CloudService.instance.state.value);
    if (next == _cloudIdentity || !mounted) return;
    _cloudIdentity = next;
    _settingsSearch.clear();
    _loadStoreData();
  }

  @override
  void dispose() {
    CloudService.instance.state.removeListener(_onCloudScope);
    _settingsSearch.removeListener(_onSettingsSearch);
    _settingsSearch.dispose();
    super.dispose();
  }

  Future<bool> _canOpenSettingsResult() async {
    if (_settingsQuery.isEmpty) return mounted;
    final scope = _loadedScope;
    if (scope == null || !await isCurrentHomeSearchScope(scope)) {
      if (mounted) {
        _settingsSearch.clear();
        _loadStoreData();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.storeScopeChanged)));
      }
      return false;
    }
    return mounted;
  }

  /// Lays out the groups as one card each; a search keeps only matching rows
  /// and hides groups left empty.
  List<Widget> _layoutGroups(List<_SettingsGroup> groups) {
    final result = <Widget>[];
    for (final group in groups) {
      final rows = _settingsQuery.isEmpty
          ? group.entries
          : group.entries
                .where(
                  (entry) => entry.targets.any(
                    (target) => matchesSettingsSearch(_settingsQuery, target),
                  ),
                )
                .toList();
      if (rows.isEmpty) continue;
      if (result.isNotEmpty) result.add(const SizedBox(height: AppSpacing.lg));
      if (group.title != null) {
        result
          ..add(_SectionLabel(title: group.title!))
          ..add(const SizedBox(height: AppSpacing.sm));
      }
      result.add(
        group.card ? CompactListCard(rows: rows) : Column(children: rows),
      );
    }
    return result.isEmpty
        ? [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(context.l10n.storeNoMatches),
            ),
          ]
        : result;
  }

  Future<void> _loadAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _appVersion = info.version);
    } catch (_) {
      // Without a version the About row just leaves the number out.
    }
  }

  @override
  void didUpdateWidget(covariant StoreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _loadStoreData();
    }
  }

  Future<void> _loadStoreData() async {
    final generation = ++_loadGeneration;
    final db = DatabaseHelper.instance;
    final scope = await db.captureCheckoutScope();
    if (!mounted || generation != _loadGeneration) return;
    final (
      baseline,
      shopProfile,
      categories,
      pricingSettings,
      billSettings,
      nextBillNumber,
      lowStockThreshold,
      reminders,
    ) = await (
      db.captureSettingsEditBaseline(),
      db.getShopProfile(),
      db.getCategories(),
      db.getGlobalPricingSettings(),
      db.getBillSettings(),
      db.previewNextBillNumber(),
      db.getLowStockThreshold(),
      ReminderSettings.load(),
    ).wait;
    if (!mounted || generation != _loadGeneration) return;
    if (!await isCurrentHomeSearchScope(scope)) return;
    if (!mounted || generation != _loadGeneration) return;
    final oldScope = _loadedScope;
    if (oldScope != null &&
        (oldScope.shopId != scope.shopId || oldScope.owner != scope.owner)) {
      _settingsSearch.clear();
    }
    setState(() {
      _loadedScope = scope;
      _settingsBaseline = baseline;
      _shopName = shopProfile?.name;
      _shopProfile = shopProfile;
      _categories = categories;
      _pricingSettings = pricingSettings;
      _billSettings = billSettings;
      _logo = _decodeLogo(billSettings.shopLogoBase64);
      _nextBillNumber = nextBillNumber;
      _lowStockThreshold = lowStockThreshold;
      _remindersOn = reminders.enabledCount;
      _isLoading = false;
    });
  }

  static Uint8List? _decodeLogo(String? base64) {
    if (base64 == null || base64.isEmpty) return null;
    try {
      return base64Decode(base64);
    } on FormatException {
      return null;
    }
  }

  Future<void> _editShopProfile() async {
    final baseline = _settingsBaseline;
    if (baseline == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StoreProfileScreen(
          baseline: baseline,
          profile:
              _shopProfile ??
              ShopProfile(
                name: _shopName ?? '',
                gstRegistered: _pricingSettings.gstRegistered,
              ),
        ),
      ),
    );
    if (!mounted || saved != true) return;
    await _loadStoreData();
  }

  Future<void> _addCategory() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(
        title: context.l10n.storeAddCategory,
        label: context.l10n.storeCategoryName,
      ),
    );
    if (!mounted || value == null) return;
    await _runStoreAction(
      () => DatabaseHelper.instance.addCategoryOption(value),
    );
  }

  Future<void> _editCategory(String currentName) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(
        title: context.l10n.storeUpdateCategory,
        label: context.l10n.storeCategoryName,
        initialValue: currentName,
      ),
    );
    if (!mounted || value == null) return;
    await _runStoreAction(
      () => DatabaseHelper.instance.updateCategoryOption(currentName, value),
    );
  }

  Future<void> _deleteCategory(String name) async {
    final confirmed = await _confirmDeleteCategory(name);
    if (!mounted || !confirmed) return;
    await _runStoreAction(
      () => DatabaseHelper.instance.deleteCategoryOption(name),
    );
  }

  Future<void> _editLowStockThreshold() async {
    final db = DatabaseHelper.instance;
    final baseline = await db.captureSettingsEditBaseline();
    if (!mounted) return;
    final current = await db.getLowStockThreshold();
    if (!mounted) return;
    final value = await showDialog<double>(
      context: context,
      builder: (_) => _NumberDialog(
        title: context.l10n.needsAttention,
        label: context.l10n.storeMinimumStock,
        initialValue: current,
        onSave: (value) => db.saveLowStockThreshold(value, baseline: baseline),
      ),
    );
    if (!mounted || value == null) return;
    await _loadStoreData();
  }

  void _openPrivacyPolicy() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
    );
  }

  void _openAboutApp() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AboutAppScreen()),
    );
  }

  Future<void> _showBackup() async {
    final restored = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const BackupSheet(),
    );
    if (!mounted || restored != true) return;
    // Every screen holds data from the old database: start over.
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AppGate()),
      (_) => false,
    );
  }

  Future<void> _openPremium() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const PremiumRequestScreen()),
    );
    if (mounted) await _loadStoreData();
  }

  List<AppInfoSection> _helpSections(AppLocalizations l10n) => [
    AppInfoSection(
      title: l10n.storeHelpSetup,
      points: [
        l10n.storeHelpProfile,
        l10n.storeHelpSuppliers,
        l10n.storeHelpPricing,
      ],
    ),
    AppInfoSection(
      title: l10n.storeHelpSettings,
      points: [l10n.storeHelpInvoice, l10n.storeHelpStock, l10n.storeHelpSync],
    ),
  ];

  Future<void> _openHelp() async {
    final l10n = context.l10n;
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => _SettingsSheetFrame(
        title: l10n.storeHelpSupport,
        child: CompactListCard(
          rows: [
            _SettingsRow(
              key: const ValueKey('store-help-guide'),
              title: l10n.storeHelpGuide,
              icon: Icons.menu_book_outlined,
              onTap: () => Navigator.pop(sheet, 'guide'),
            ),
            _SettingsRow(
              key: const ValueKey('store-report-problem'),
              title: l10n.storeReportProblem,
              subtitle: l10n.storeReportProblemHint,
              icon: Icons.bug_report_outlined,
              onTap: () => Navigator.pop(sheet, 'report'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'guide':
        await showAppInfoDialog(
          context,
          title: l10n.storeHelp,
          intro: l10n.storeHelpIntro,
          sections: _helpSections(l10n),
        );
      case 'report':
        await _reportProblem();
    }
  }

  Future<void> _reportProblem() async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _ReportProblemDialog(),
    );
    if (note == null || !mounted) return;
    try {
      await ProblemReport.share(userNote: note);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  Future<void> _showAppSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AppSettingsSheet(),
    );
  }

  Future<void> _showCategoryManager() {
    return _showOptionManager(
      title: context.l10n.storeCategories,
      emptyText: context.l10n.storeNoCategories,
      icon: Icons.category_outlined,
      loadOptions: DatabaseHelper.instance.getCategories,
      onAdd: _addCategory,
      onEdit: _editCategory,
      onDelete: _deleteCategory,
    );
  }

  Future<void> _showBillSettings() async {
    // The full-page editor loads and saves its own data; it pops `true` when
    // changes were persisted so we just reload to reflect them here.
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const BillSettingsScreen()),
    );
    if (saved == true && mounted) await _loadStoreData();
  }

  Future<void> _openAuditLog() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const AuditLogScreen()),
    );
  }

  Future<void> _showOptionManager({
    required String title,
    required String emptyText,
    required IconData icon,
    required Future<List<String>> Function() loadOptions,
    required Future<void> Function() onAdd,
    required Future<void> Function(String value) onEdit,
    required Future<void> Function(String value) onDelete,
  }) async {
    var options = await loadOptions();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Future<void> refreshSheet() async {
            options = await loadOptions();
            if (ctx.mounted) setSheet(() {});
          }

          Future<void> runAndRefresh(Future<void> Function() action) async {
            await action();
            if (!ctx.mounted) return;
            await refreshSheet();
          }

          final isDark = AppColors.isDark(ctx);
          return SafeArea(
            top: false,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
              ),
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevatedOf(ctx),
                borderRadius: AppRadius.xlRadius,
                border: isDark
                    ? Border.all(color: AppColors.cardBorderOf(ctx))
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.separatorOf(ctx),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _PanelIcon(icon: icon),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: AppText.title3.copyWith(
                            color: AppColors.labelOf(ctx),
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: () => runAndRefresh(onAdd),
                        icon: const Icon(Icons.add_rounded),
                        tooltip: ctx.l10n.storeAddCategory,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: options.isEmpty
                        ? Center(
                            child: Text(
                              emptyText,
                              style: TextStyle(
                                color: AppColors.secondaryLabelOf(ctx),
                              ),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (_, index) {
                              final name = options[index];
                              return _OptionRow(
                                name: name,
                                onEdit: () => runAndRefresh(() => onEdit(name)),
                                onDelete: () =>
                                    runAndRefresh(() => onDelete(name)),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<bool> _confirmDeleteCategory(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: AppColors.error),
        title: Text(ctx.l10n.storeDeleteCategory),
        content: Text(ctx.l10n.storeDeleteCategoryQuestion(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: StorelyTheme.destructiveButton(context),
            child: Text(ctx.l10n.delete),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _runStoreAction(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) await _loadStoreData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Invalid argument: ', '')),
        ),
      );
    }
  }

  Future<void> _openCloudSetup() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CloudSetupSheet(),
    );
    if (mounted) await _loadStoreData();
  }

  Future<void> _openMembers() async {
    if (!_membersOnCloud(CloudService.instance.state.value)) {
      final request = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => const _TeamNeedsPremiumSheet(),
      );
      if (request == true && mounted) await _openPremium();
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _MembersSheet(),
    );
  }

  Future<void> _openBusinesses({bool add = false}) async {
    await openBusinesses(context, add: add);
    if (mounted) await _loadStoreData();
  }

  Future<void> _openReceiptPrinter() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const PrinterSetupScreen()),
    );
    if (mounted) await _loadStoreData();
  }

  Future<void> _openReminders() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const RemindersScreen()),
    );
    if (mounted) await _loadStoreData();
  }

  Future<void> _openTaxPricing() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ItemSettingsScreen()),
    );
    if (mounted) await _loadStoreData();
  }

  Future<void> _openPurchases() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const PurchaseHistoryScreen()),
    );
    if (mounted) await _loadStoreData();
  }

  Future<void> _openSetting(VoidCallback action) async {
    final canOpen = await _canOpenSettingsResult();
    if (!mounted || !canOpen) return;
    action();
  }

  _SettingsSearchEntry _settingsRow(
    SettingsSearchTarget target, {
    Key? key,
    String? subtitle,
    String? value,
    required IconData icon,
    required VoidCallback onTap,
  }) => _SettingsSearchEntry(
    targets: [target],
    child: _SettingsRow(
      key: key,
      title: target.title(context.l10n),
      subtitle: subtitle,
      value: value,
      icon: icon,
      onTap: () => _openSetting(onTap),
    ),
  );

  String _billDesignLabel(AppLocalizations l10n) {
    final paper = _billSettings.paperSize;
    final thermal =
        paper == BillSettings.paper58mm || paper == BillSettings.paper80mm;
    final id = thermal
        ? InvoiceTemplates.thermal(_billSettings.thermalTemplate).id
        : InvoiceTemplates.page(_billSettings.invoiceTemplate).id;
    return switch (id) {
      'advanced_gst' => l10n.storeDesignAdvancedGst,
      'tally' => l10n.storeDesignTally,
      'modern' => l10n.storeDesignModern,
      'simple' => l10n.storeDesignSimple,
      'compact' => l10n.storeDesignCompact,
      'advanced' => l10n.storeDesignAdvanced,
      _ => l10n.storeDesignClassic,
    };
  }

  List<_SettingsGroup> _settingsGroups() {
    final l10n = context.l10n;
    final printer = ThermalPrinterService.instance;
    final appSettings = AppSettingsService.instance;
    final cloudState = CloudService.instance.state.value;
    final canMutate =
        DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;
    return [
      _SettingsGroup(
        card: false,
        entries: [
          _SettingsSearchEntry(
            targets: const [SettingsSearchTarget.shopProfile],
            child: _StoreHeader(
              profile: _shopProfile,
              logo: _logo,
              gstRegistered: _pricingSettings.gstRegistered,
              onEdit: cloudState.isAdmin
                  ? () => _openSetting(_editShopProfile)
                  : null,
              roleLabel: cloudState.isConfigured && cloudState.isSignedIn
                  ? cloudState.shopRole
                  : null,
            ),
          ),
          _SettingsSearchEntry(
            targets: const [SettingsSearchTarget.businesses],
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: MyBusinessSection(
                name: _shopProfile?.name ?? '',
                onOpen: () => _openSetting(_openBusinesses),
                onAdd: () => _openSetting(() => _openBusinesses(add: true)),
              ),
            ),
          ),
          _SettingsSearchEntry(
            targets: const [SettingsSearchTarget.premium],
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              // Free accounts see what Premium unlocks; Premium ones the row.
              child: ValueListenableBuilder<CloudState>(
                valueListenable: CloudService.instance.state,
                builder: (context, state, _) => state.plan?.isFree == true
                    ? PremiumUpgradeCard(
                        onUpgrade: () => _openSetting(_openPremium),
                      )
                    : _PremiumRow(onTap: () => _openSetting(_openPremium)),
              ),
            ),
          ),
        ],
      ),
      _SettingsGroup(
        title: l10n.storeGroupSettings,
        entries: [
          _settingsRow(
            SettingsSearchTarget.billSettings,
            subtitle: _nextBillNumber,
            value: _billDesignLabel(l10n),
            icon: Icons.receipt_long_outlined,
            onTap: _showBillSettings,
          ),
          _settingsRow(
            SettingsSearchTarget.taxPricing,
            icon: Icons.percent_rounded,
            onTap: _openTaxPricing,
          ),
          _SettingsSearchEntry(
            targets: const [SettingsSearchTarget.printer],
            child: ListenableBuilder(
              listenable: printer,
              builder: (context, _) => _SettingsRow(
                title: l10n.prTitle,
                value: printerLabel(
                  printer,
                  notConfigured: l10n.prNotChosen,
                  fallbackName: l10n.storePrinterFallback,
                ),
                icon: Icons.print_outlined,
                onTap: () => _openSetting(_openReceiptPrinter),
              ),
            ),
          ),
          _settingsRow(
            SettingsSearchTarget.reminders,
            key: const ValueKey('store-reminders'),
            value: _remindersOn == 0 ? null : l10n.remOnCount(_remindersOn),
            icon: Icons.notifications_active_outlined,
            onTap: _openReminders,
          ),
        ],
      ),
      _SettingsGroup(
        title: l10n.storeGroupInventory,
        entries: [
          _settingsRow(
            SettingsSearchTarget.categories,
            value: '${_categories.length}',
            icon: Icons.category_outlined,
            onTap: _showCategoryManager,
          ),
          if (canMutate)
            _settingsRow(
              SettingsSearchTarget.purchases,
              key: const ValueKey('store-purchases'),
              icon: Icons.add_shopping_cart_outlined,
              onTap: _openPurchases,
            ),
          _settingsRow(
            SettingsSearchTarget.lowStock,
            value: lowStockThresholdText(_lowStockThreshold),
            icon: Icons.inventory_rounded,
            onTap: _editLowStockThreshold,
          ),
        ],
      ),
      _SettingsGroup(
        title: l10n.storeGroupAccountData,
        entries: [
          _SettingsSearchEntry(
            targets: [
              cloudState.isSignedIn
                  ? SettingsSearchTarget.account
                  : SettingsSearchTarget.signIn,
              SettingsSearchTarget.cloudSync,
            ],
            child: _AccountRow(onTap: () => _openSetting(_openCloudSetup)),
          ),
          if (_showsMembers(cloudState))
            _settingsRow(
              SettingsSearchTarget.members,
              icon: Icons.group_outlined,
              onTap: _openMembers,
            ),
          _settingsRow(
            SettingsSearchTarget.backup,
            icon: Icons.backup_outlined,
            onTap: _showBackup,
          ),
          if (cloudState.isAdmin && canMutate)
            _settingsRow(
              SettingsSearchTarget.audit,
              key: const ValueKey('store-audit-log'),
              icon: Icons.history_rounded,
              onTap: _openAuditLog,
            ),
        ],
      ),
      _SettingsGroup(
        title: l10n.storeGroupAppHelp,
        entries: [
          _SettingsSearchEntry(
            targets: const [SettingsSearchTarget.appSettings],
            child: ListenableBuilder(
              listenable: appSettings,
              builder: (context, _) => _SettingsRow(
                title: l10n.storeAppSettings,
                value: appSettings.language == AppLanguage.system
                    ? _themeLabel(l10n, appSettings.themePreference)
                    : appSettings.language.label,
                icon: Icons.settings_outlined,
                onTap: () => _openSetting(_showAppSettings),
              ),
            ),
          ),
          _settingsRow(
            SettingsSearchTarget.help,
            icon: Icons.support_agent_rounded,
            onTap: _openHelp,
          ),
          _settingsRow(
            SettingsSearchTarget.privacy,
            icon: Icons.privacy_tip_outlined,
            onTap: _openPrivacyPolicy,
          ),
          _settingsRow(
            SettingsSearchTarget.about,
            value: _appVersion == null ? null : 'v$_appVersion',
            icon: Icons.info_outline_rounded,
            onTap: _openAboutApp,
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(l10n.navStore)),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              color: AppColors.tintOf(context),
              onRefresh: _loadStoreData,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                children: [
                  TextField(
                    key: const ValueKey('store-settings-search'),
                    controller: _settingsSearch,
                    maxLength: 60,
                    textInputAction: TextInputAction.search,
                    style: AppText.body.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                    decoration: InputDecoration(
                      hintText: l10n.storeSearch,
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.surfaceOf(context),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.mdRadius,
                        borderSide: BorderSide(
                          color: AppColors.cardBorderOf(context),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppRadius.mdRadius,
                        borderSide: BorderSide(
                          color: AppColors.cardBorderOf(context),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppRadius.mdRadius,
                        borderSide: BorderSide(
                          color: AppColors.accentOf(context),
                          width: 1.5,
                        ),
                      ),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _settingsQuery.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.storeClearSearch,
                              onPressed: _settingsSearch.clear,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ..._layoutGroups(_settingsGroups()),
                ],
              ),
            ),
    );
  }
}

class _SettingsGroup {
  final String? title;
  final bool card;
  final List<_SettingsSearchEntry> entries;
  const _SettingsGroup({this.title, this.card = true, required this.entries});
}

class _SettingsSearchEntry extends StatelessWidget {
  final List<SettingsSearchTarget> targets;
  final Widget child;
  const _SettingsSearchEntry({required this.targets, required this.child});
  @override
  Widget build(BuildContext context) => child;
}

/// Asks what went wrong (optional) before sharing a problem report.
class _ReportProblemDialog extends StatefulWidget {
  const _ReportProblemDialog();

  @override
  State<_ReportProblemDialog> createState() => _ReportProblemDialogState();
}

class _ReportProblemDialogState extends State<_ReportProblemDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.storeReportProblem),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('problem-note'),
            controller: _note,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: l10n.storeReportNote),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.storeReportPrivacy, style: AppText.caption),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _note.text),
          child: Text(l10n.storeShareReport),
        ),
      ],
    );
  }
}
