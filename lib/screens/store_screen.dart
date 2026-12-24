import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'premium_request_screen.dart';
import '../config/app_links.dart';
import '../config/features.dart';
import '../db/database_helper.dart';
import '../theme/app_theme.dart';
import '../models/bill_settings.dart';
import '../invoice/templates/template_registry.dart';
import '../models/settings_search.dart';
import '../services/home_search.dart';
import '../services/home_section_prefs.dart';
import '../models/pricing.dart';
import '../models/shop_profile.dart';
import '../services/app_lock_service.dart';
import '../services/app_log.dart';
import '../services/cloud_service.dart';
import '../services/cloud/cloud_backend.dart' show CloudPlan;
import '../services/app_settings_service.dart';
import '../services/thermal/thermal_printer_service.dart';
import 'store/printer_setup_screen.dart';
import 'store/backup_sheet.dart';
import '../services/backup_service.dart';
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
import 'premium/premium_promo_sheet.dart';
import 'ai/storely_ai.dart';
import 'more/business_card.dart';
import 'more/business_card_screen.dart';
import 'more/calculator_screen.dart';
import 'more/whatsapp_marketing_screen.dart';
import 'onboarding/language_screen.dart';
import '../services/reminder_service.dart';

part 'store/store_panels.dart';
part 'store/account_flows.dart';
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
  GlobalPricingSettings _pricingSettings = const GlobalPricingSettings();
  BillSettings _billSettings = BillSettings();
  String _nextBillNumber = '';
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

  /// Loads More's data. If the account's data file closes mid-load (logging
  /// in or out swaps it), the load is dropped when this screen is gone, or
  /// retried once the new file is open (the database waits for it).
  Future<void> _loadStoreData({bool retried = false}) async {
    try {
      await _loadStoreDataOnce();
    } on DatabaseException catch (error) {
      if (!error.isDatabaseClosedError()) rethrow;
      if (!mounted || retried) return;
      await _loadStoreData(retried: true);
    }
  }

  Future<void> _loadStoreDataOnce() async {
    final generation = ++_loadGeneration;
    final db = DatabaseHelper.instance;
    final scope = await db.captureCheckoutScope();
    if (!mounted || generation != _loadGeneration) return;
    final (
      baseline,
      shopProfile,
      pricingSettings,
      billSettings,
      nextBillNumber,
      reminders,
    ) = await (
      db.captureSettingsEditBaseline(),
      db.getShopProfile(),
      db.getGlobalPricingSettings(),
      db.getBillSettings(),
      _previewBillNumber(db),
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
      _pricingSettings = pricingSettings;
      _billSettings = billSettings;
      _logo = _decodeLogo(billSettings.shopLogoBase64);
      _nextBillNumber = nextBillNumber;
      _remindersOn = reminders.enabledCount;
      _isLoading = false;
    });
  }

  /// A shop that has not synced yet has no bill-number letter, so the preview
  /// throws; More still loads and shows no number until it syncs.
  static Future<String> _previewBillNumber(DatabaseHelper db) async {
    try {
      return await db.previewNextBillNumber();
    } on StateError catch (error, stack) {
      AppLog.error('Preview bill number', error, stack);
      return '';
    }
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

  void _openPrivacyPolicy() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PrivacyPolicyScreen(
          userId: CloudService.instance.accountApi?.user?.id,
        ),
      ),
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

  /// The Storely Premium pop-up; "Get Premium" opens the request page.
  Future<void> _openPremium({
    PremiumPromoContext promo = PremiumPromoContext.general,
  }) async {
    final went = await showPremiumPromo(context, promo: promo);
    if (went && mounted) await _loadStoreData();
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
      await _openPremium(promo: PremiumPromoContext.staff);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _MembersSheet(),
    );
  }

  void _hideStaffBanner() {
    final prefs = HomeSectionPrefs.instance;
    void hide(bool hidden) {
      unawaited(prefs.setStaffBannerHidden(hidden));
      if (mounted) setState(() {});
    }

    hide(true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.bannerHidden),
          persist: false,
          action: SnackBarAction(
            label: context.l10n.undo,
            onPressed: () => hide(false),
          ),
        ),
      );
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

  Future<void> _push(Widget screen) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _loadStoreData();
  }

  Future<void> _openLanguage() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) =>
            LanguageScreen(onContinue: () => Navigator.of(routeContext).pop()),
      ),
    );
  }

  /// Opens a public page, or says it is coming while it has no address.
  Future<void> _openLink(
    String url, {
    required String title,
    required String soon,
  }) async {
    if (url.isNotEmpty) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(soon),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(MaterialLocalizations.of(dialog).okButtonLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _refer() => SharePlus.instance.share(
    ShareParams(text: context.l10n.moreReferText(AppLinks.playStore)),
  );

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
            targets: const [
              SettingsSearchTarget.shopProfile,
              SettingsSearchTarget.premium,
            ],
            child: ValueListenableBuilder<CloudState>(
              valueListenable: CloudService.instance.state,
              builder: (context, state, _) => _MoreHero(
                profile: _shopProfile,
                logo: _logo,
                gstRegistered: _pricingSettings.gstRegistered,
                email: state.isSignedIn ? state.user?.email : null,
                roleLabel: state.isConfigured && state.isSignedIn
                    ? state.shopRole
                    : null,
                onEdit: state.isAdmin
                    ? () => _openSetting(_editShopProfile)
                    : null,
                plan: state.plan,
                onPremium: () => _openSetting(_openPremium),
              ),
            ),
          ),
        ],
      ),
      _SettingsGroup(
        title: l10n.moreMyBusiness,
        card: false,
        entries: [
          _SettingsSearchEntry(
            targets: const [],
            child: _BusinessGrid(
              tiles: [
                (
                  key: 'more-whatsapp',
                  picture: AppPictures.whatsapp,
                  label: l10n.waTitle,
                  onTap: () => _push(
                    WhatsAppMarketingScreen(shopName: _shopProfile?.name ?? ''),
                  ),
                ),
                (
                  key: 'more-website',
                  picture: AppPictures.website,
                  label: l10n.moreGetWebsite,
                  onTap: () => _openLink(
                    AppLinks.shopWebsite,
                    title: l10n.moreGetWebsite,
                    soon: l10n.moreGetWebsiteSoon,
                  ),
                ),
                (
                  key: 'more-staff',
                  picture: AppPictures.staff,
                  label: l10n.moreStaff,
                  onTap: _openMembers,
                ),
                (
                  key: 'more-web',
                  picture: AppPictures.web,
                  label: l10n.moreWeb,
                  onTap: () => _openLink(
                    AppLinks.webApp,
                    title: l10n.moreWeb,
                    soon: l10n.moreWebSoon,
                  ),
                ),
                (
                  key: 'more-refer',
                  picture: AppPictures.referral,
                  label: l10n.moreRefer,
                  onTap: _refer,
                ),
                (
                  key: 'more-calculator',
                  picture: AppPictures.calculator,
                  label: l10n.calcTitle,
                  onTap: () => _push(const CalculatorScreen()),
                ),
              ],
            ),
          ),
        ],
      ),
      // Past purchases open only from here; Home has the other shop screens.
      if (canMutate)
        _SettingsGroup(
          entries: [
            _settingsRow(
              SettingsSearchTarget.purchases,
              key: const ValueKey('store-purchases'),
              icon: Icons.local_shipping_outlined,
              onTap: _openPurchases,
            ),
          ],
        ),
      if (_shopProfile case final shop? when shop.name.trim().isNotEmpty)
        _SettingsGroup(
          card: false,
          entries: [
            _SettingsSearchEntry(
              targets: const [],
              child: _BusinessCardBanner(
                shop: shop,
                onOpen: (design) =>
                    _push(BusinessCardScreen(shop: shop, initial: design)),
              ),
            ),
          ],
        ),
      if (cloudState.isSignedIn &&
          cloudState.shopRole == 'owner' &&
          !HomeSectionPrefs.instance.staffBannerHidden)
        _SettingsGroup(
          card: false,
          entries: [
            _SettingsSearchEntry(
              targets: const [],
              child: ValueListenableBuilder<CloudState>(
                valueListenable: CloudService.instance.state,
                builder: (context, state, _) {
                  final free = state.plan?.premium == false;
                  return PromoBanners(
                    onDismiss: _hideStaffBanner,
                    dismissTooltip: l10n.homeHideBanner,
                    dismissKey: const ValueKey('more-staff-banner-dismiss'),
                    banners: [
                      PromoBanner(
                        key: const ValueKey('more-staff-banner'),
                        picture: PromoPicture.staff,
                        closable: true,
                        label: free ? l10n.storePremium : l10n.bannerStaffLabel,
                        title: l10n.bannerStaffTitle,
                        action: free
                            ? l10n.moreSeePremium
                            : l10n.bannerStaffAction,
                        onTap: () => _openSetting(
                          free
                              ? () => _openPremium(
                                  promo: PremiumPromoContext.staff,
                                )
                              : _openMembers,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      if (storelyAiEnabled)
        _SettingsGroup(
          title: l10n.homeStorelyAi,
          entries: [
            _SettingsSearchEntry(
              targets: const [],
              child: _SettingsRow(
                title: 'Ask about your shop',
                icon: Icons.auto_awesome_outlined,
                onTap: () => openStorelyAi(context),
              ),
            ),
            if (canMutate)
              _SettingsSearchEntry(
                targets: const [],
                child: _SettingsRow(
                  title: 'Bill from a paper slip',
                  icon: Icons.document_scanner_outlined,
                  onTap: () => openStorelyAi(context, start: AiStart.photo),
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
          _SettingsSearchEntry(
            targets: const [
              SettingsSearchTarget.taxPricing,
              SettingsSearchTarget.lowStock,
            ],
            child: _SettingsRow(
              title: SettingsSearchTarget.taxPricing.title(l10n),
              icon: Icons.percent_rounded,
              onTap: () => _openSetting(_openTaxPricing),
            ),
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
          _SettingsSearchEntry(
            targets: const [SettingsSearchTarget.appSettings],
            child: ListenableBuilder(
              listenable: appSettings,
              builder: (context, _) => _SettingsRow(
                key: const ValueKey('store-language'),
                title: l10n.language,
                value: Localizations.localeOf(context).languageCode == 'hi'
                    ? 'हिन्दी'
                    : 'English',
                icon: Icons.language_rounded,
                onTap: () => _openSetting(_openLanguage),
              ),
            ),
          ),
          if (_showsMembers(cloudState))
            _settingsRow(
              SettingsSearchTarget.members,
              icon: Icons.group_outlined,
              onTap: _openMembers,
            ),
          if (!cloudState.isSignedIn ||
              cloudState.shopRole == 'owner' ||
              cloudState.needsShopRegistration)
            _settingsRow(
              SettingsSearchTarget.backup,
              icon: Icons.backup_outlined,
              onTap: _showBackup,
            ),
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
            SettingsSearchTarget.reminders,
            key: const ValueKey('store-reminders'),
            value: _remindersOn == 0 ? null : l10n.remOnCount(_remindersOn),
            icon: Icons.notifications_active_outlined,
            onTap: _openReminders,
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
        title: l10n.accSection,
        card: false,
        entries: [
          _SettingsSearchEntry(
            targets: [
              cloudState.isSignedIn
                  ? SettingsSearchTarget.account
                  : SettingsSearchTarget.signIn,
              SettingsSearchTarget.cloudSync,
            ],
            child: _AccountSection(
              onOpenSync: () => _openSetting(_openCloudSetup),
              onPremium: () => _openSetting(
                () => _openPremium(promo: PremiumPromoContext.held),
              ),
            ),
          ),
        ],
      ),
      _SettingsGroup(
        entries: [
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
      _SettingsGroup(
        card: false,
        entries: [
          _SettingsSearchEntry(
            targets: const [],
            child: _MoreFooter(version: _appVersion),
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
      appBar: AppBar(title: Text(l10n.more)),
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
                  AppSearchBar(
                    controller: _settingsSearch,
                    hint: l10n.storeSearch,
                    clearTooltip: l10n.storeClearSearch,
                    fieldKey: const ValueKey('store-settings-search'),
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
