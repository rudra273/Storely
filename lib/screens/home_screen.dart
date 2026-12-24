import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../theme/app_theme.dart';
import '../utils/test_keys.dart';
import '../config/features.dart';
import '../db/database_helper.dart';
import '../models/bill.dart';
import '../models/home_dashboard_period.dart';
import '../models/shop_profile.dart';
import 'analytics_screen.dart';
import 'products_screen.dart' show openNewPurchaseFlow;
import 'qr_sheet_screen.dart';
import 'notifications_screen.dart';
import 'bills_screen.dart';
import 'expenses_screen.dart';
import 'reports_screens.dart' show DayBookScreen;
import 'store/store_profile_screen.dart';
import 'store_screen.dart' show openBusinesses;
import 'ai/storely_ai.dart';
import 'premium/premium_promo_sheet.dart';
import '../services/sync_status.dart';
import 'onboarding/language_screen.dart';
import 'shared/sync_status_widgets.dart';
import 'shared/bill_quick_sheet.dart';
import '../services/needs_action.dart';
import '../services/home_search.dart';
import '../services/cloud_service.dart';
import '../services/home_section_prefs.dart';
import '../utils/money.dart';

part 'home/home_dashboard_widgets.dart';
part 'home/home_header.dart';
part 'home/home_assist.dart';

class HomeScreen extends StatefulWidget {
  final int refreshToken;
  final ValueChanged<int> onNavigate;
  final VoidCallback onAddProduct;

  /// Opens a new bill; when set, Home guides a new shop to its first bill.
  final VoidCallback? onCreateBill;
  final VoidCallback? onVoiceBill;

  const HomeScreen({
    super.key,
    this.refreshToken = 0,
    required this.onNavigate,
    required this.onAddProduct,
    this.onCreateBill,
    this.onVoiceBill,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// False until the first load finishes, so zeros never flash as if the
  /// shop had no data.
  bool _loaded = false;
  bool _loadFailed = false;
  int _needsActionCount = 0;
  List<Bill> _latestBills = [];
  bool _hasFirstProduct = false;
  bool _needsShopName = false;
  bool _hasSavedOriginalInvoice = false;
  (String?, CloudMembership, String?, String?)? _cloudSearchIdentity;
  int _loadGeneration = 0;
  HomeFinancials? _financials;
  HomeDashboardPeriod? _loadedPeriod;
  bool _savingPeriod = false;
  String? _shopName;

  /// Shop logo for the header avatar; decoded only when the stored base64
  /// changes so reloads don't re-decode the image.
  String? _shopLogoBase64;
  Uint8List? _shopLogo;

  @override
  void initState() {
    super.initState();
    HomeSectionPrefs.instance.addListener(_onPrefsChanged);
    _cloudSearchIdentity = _searchIdentity(CloudService.instance.state.value);
    CloudService.instance.state.addListener(_onCloudSearchScopeChanged);
    _loadData();
  }

  (String?, CloudMembership, String?, String?) _searchIdentity(
    CloudState state,
  ) => (state.user?.id, state.membership, state.shopRole, state.config?.url);

  void _onCloudSearchScopeChanged() {
    final identity = _searchIdentity(CloudService.instance.state.value);
    if (identity == _cloudSearchIdentity || !mounted) return;
    _cloudSearchIdentity = identity;
    setState(() {
      _loaded = false;
      _shopName = null;
      _shopLogoBase64 = null;
      _shopLogo = null;
    });
    _loadData();
  }

  void _onPrefsChanged() {
    if (!mounted) return;
    setState(() {});
    _loadData();
  }

  Future<void> _setPeriod(HomeDashboardPeriod period) async {
    if (_savingPeriod) return;
    _savingPeriod = true;
    try {
      await HomeSectionPrefs.instance.setPeriod(period);
    } catch (error) {
      debugPrint('Could not save Home period: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.actionFailed)));
    } finally {
      _savingPeriod = false;
    }
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _loadData();
  }

  @override
  void dispose() {
    HomeSectionPrefs.instance.removeListener(_onPrefsChanged);
    CloudService.instance.state.removeListener(_onCloudSearchScopeChanged);
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final generation = ++_loadGeneration;
    if (_loadFailed) setState(() => _loadFailed = false);
    final db = DatabaseHelper.instance;
    final prefs = HomeSectionPrefs.instance;
    final period = prefs.period;
    final dates = period.ranges(DateTime.now());
    try {
      final scope = await db.captureCheckoutScope();
      if (!mounted || generation != _loadGeneration) return;
      final (
        progress,
        latest,
        shopName,
        financials,
        needsActionCount,
        billSettings,
      ) = await (
        db.getFirstInvoiceProgress(),
        db.getBillPage(shopId: scope.shopId, limit: 5),
        db.getShopName(),
        db.getHomeFinancials(
          shopId: scope.shopId,
          current: dates.current,
          previous: dates.previous,
          includeProfit:
              CloudService.instance.state.value.isAdmin &&
              (db.isAdminMutationAllowed?.call() ?? true),
        ),
        NeedsAction.loadCount(),
        db.getBillSettings(),
      ).wait;
      if (!mounted || generation != _loadGeneration) return;
      final needsShopName = !await db.hasCompletedShopSetup();
      if (!mounted || generation != _loadGeneration) return;
      final current = await isCurrentHomeSearchScope(scope);
      if (!mounted || generation != _loadGeneration || !current) return;
      final logoBase64 = billSettings.shopLogoBase64;
      final logo = logoBase64 == _shopLogoBase64
          ? _shopLogo
          : _decodeLogo(logoBase64);
      setState(() {
        _shopLogoBase64 = logoBase64;
        _shopLogo = logo;
        _loaded = true;
        _needsActionCount = needsActionCount;
        _hasFirstProduct = progress.hasProducts;
        _needsShopName = needsShopName;
        _hasSavedOriginalInvoice = progress.hasInvoice;
        _financials = financials;
        _loadedPeriod = period;
        _latestBills = [for (final entry in latest) entry.bill];
        _shopName = shopName;
      });
    } catch (error) {
      debugPrint('Home failed to load: $error');
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _loadFailed = true);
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

  /// Opens the store profile from the header's business name; same data and
  /// screen as Store → profile. Reloads Home after a save so the name updates.
  Future<void> _openStoreProfile() async {
    final db = DatabaseHelper.instance;
    try {
      final (baseline, profile, pricing) = await (
        db.captureSettingsEditBaseline(),
        db.getShopProfile(),
        db.getGlobalPricingSettings(),
      ).wait;
      if (!mounted) return;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => StoreProfileScreen(
            baseline: baseline,
            profile:
                profile ??
                ShopProfile(
                  name: _shopName ?? '',
                  gstRegistered: pricing.gstRegistered,
                ),
          ),
        ),
      );
      if (!mounted || saved != true) return;
      _loadData();
    } catch (error) {
      debugPrint('Home failed to open store profile: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.genericLoadFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final period = HomeSectionPrefs.instance.period;
    final showItemSetup =
        !_hasFirstProduct &&
        !_hasSavedOriginalInvoice &&
        (DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true);

    final shopTitle = (_shopName?.trim().isNotEmpty ?? false)
        ? _shopName!.trim()
        : context.l10n.homeBusinessNamePlaceholder;
    final isAdmin = CloudService.instance.state.value.isAdmin;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        color: AppColors.tintOf(context),
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: AppScreenHeaderDelegate(
                title: shopTitle,
                topPadding: MediaQuery.paddingOf(context).top,
                // Shop avatar, name and ▾: opens your businesses (switch
                // or see all).
                titleOverride: _HomeShopButton(
                  name: shopTitle,
                  shopName: _shopName ?? '',
                  logo: _shopLogo,
                  onTap: _openBusinessSheet,
                ),
                actions: [
                  TestKeys.tag(
                    TestKeys.homeNotificationsBtn,
                    IconButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        );
                        if (mounted) _loadData();
                      },
                      icon: Badge(
                        isLabelVisible: _needsActionCount > 0,
                        label: Text('$_needsActionCount'),
                        child: Icon(
                          Icons.notifications_outlined,
                          color: AppColors.labelOf(context),
                          size: 24,
                        ),
                      ),
                    ),
                    label: context.l10n.notifications,
                    button: true,
                  ),
                  if (storelyAiEnabled)
                    IconButton(
                      key: const ValueKey('home-ai-chat'),
                      tooltip: context.l10n.homeStorelyAi,
                      onPressed: _openAssistHelp,
                      icon: const StorelyAiMark(size: 28),
                    ),
                  _HomeMenuButton(
                    onSyncStatus: () => showSyncStatusSheet(context),
                    onLanguage: _openLanguage,
                    onShopSettings: isAdmin ? _openStoreProfile : null,
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _loadFailed
                      ? [
                          AppErrorState(
                            title: context.l10n.homeLoadFailed,
                            onRetry: _loadData,
                          ),
                        ]
                      : !_loaded
                      ? [
                          const SizedBox(
                            height: 480,
                            child: AppSkeletonList(rows: 5, rowHeight: 80),
                          ),
                        ]
                      : [
                          _SalesHero(
                            period: period,
                            dataPeriod: _loadedPeriod,
                            financials: _financials,
                            onPeriod: _setPeriod,
                            onBills: _openBills,
                            onUnpaid: _openUnpaidBills,
                          ),
                          if (_needsShopName &&
                              CloudService.instance.state.value.isAdmin) ...[
                            const SizedBox(height: AppSpacing.md),
                            _ShopNameGuide(onAddName: _openStoreProfile),
                          ],
                          if (showItemSetup) ...[
                            const SizedBox(height: AppSpacing.md),
                            _FirstItemGuide(onAddProduct: widget.onAddProduct),
                          ],
                          if (widget.onCreateBill != null &&
                              _loaded &&
                              _hasFirstProduct &&
                              !_hasSavedOriginalInvoice) ...[
                            const SizedBox(height: AppSpacing.md),
                            _FirstBillGuide(onCreateBill: widget.onCreateBill!),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          _AssistBar(
                            onTap: storelyAiEnabled ? _quickBill : _showAiPromo,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _QuickActionsSection(
                            onInvoices: _openBills,
                            onAddProduct: showItemSetup
                                ? null
                                : widget.onAddProduct,
                            onPurchase:
                                DatabaseHelper.instance.isAdminMutationAllowed
                                        ?.call() ??
                                    true
                                ? _newPurchase
                                : null,
                            onExpenses: _openExpenses,
                            onDayBook: _openDayBook,
                            onReports: _openReports,
                            onQrSheet: _openQrSheet,
                          ),
                          if (!HomeSectionPrefs.instance.aiBannerHidden) ...[
                            const SizedBox(height: AppSpacing.xl),
                            ValueListenableBuilder<CloudState>(
                              valueListenable: CloudService.instance.state,
                              builder: (context, cloud, _) => PromoBanners(
                                onDismiss: _hideAiBanner,
                                dismissTooltip: context.l10n.homeHideBanner,
                                dismissKey: const ValueKey(
                                  'home-ai-banner-dismiss',
                                ),
                                banners: _banners(cloud),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xxl),
                          SectionHeader(
                            title: context.l10n.homeLatestBills,
                            actionLabel: context.l10n.viewAll,
                            onAction: _openBills,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _LatestBillsSection(
                            bills: _latestBills,
                            onTap: (bill) async {
                              if (await showBillQuickSheet(context, bill) &&
                                  mounted) {
                                _loadData();
                              }
                            },
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                        ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Voice bill, supplier bill from a photo, questions to Storely AI, and
  /// Premium for the owner of a Free shop.
  List<Widget> _banners(CloudState cloud) {
    final l10n = context.l10n;
    PromoBanner ai({
      required String key,
      required PromoPicture picture,
      required String title,
      required String action,
      required VoidCallback onTap,
      String? semanticLabel,
    }) => PromoBanner(
      key: ValueKey(key),
      picture: picture,
      ai: true,
      mark: const StorelyAiMark(size: 18),
      label: l10n.homeStorelyAi,
      title: title,
      action: storelyAiEnabled ? action : l10n.homePreview,
      onTap: storelyAiEnabled ? onTap : _showAiPromo,
      semanticLabel: semanticLabel,
    );
    return [
      ai(
        key: 'home-ai-banner',
        picture: PromoPicture.voice,
        title: storelyAiEnabled ? l10n.assistVoiceStart : l10n.homeBillByVoice,
        action: l10n.homeAssistExample1,
        onTap: _quickBill,
        semanticLabel: storelyAiEnabled
            ? l10n.homeAiBannerLabel
            : l10n.homeAiBannerPreviewLabel,
      ),
      if (DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true)
        ai(
          key: 'home-photo-banner',
          picture: PromoPicture.photo,
          title: l10n.bannerPhotoTitle,
          action: l10n.bannerPhotoAction,
          onTap: () => _newPurchase(withAi: true),
        ),
      ai(
        key: 'home-ask-banner',
        picture: PromoPicture.ask,
        title: l10n.bannerAskTitle,
        action: l10n.bannerAskAction,
        onTap: _openAssistHelp,
      ),
      if (cloud.isSignedIn &&
          cloud.shopRole == 'owner' &&
          cloud.plan?.premium == false)
        PromoBanner(
          key: const ValueKey('home-premium-banner'),
          picture: PromoPicture.premium,
          label: l10n.storePremium,
          title: l10n.bannerPremiumTitle,
          action: l10n.moreSeePremium,
          onTap: () => showPremiumPromo(
            context,
            promo: PremiumPromoContext.forCloud(cloud),
          ),
        ),
    ];
  }

  /// Without Storely AI in this build, its entry points open the Premium
  /// pop-up in the AI context.
  void _showAiPromo() {
    showPremiumPromo(context, promo: PremiumPromoContext.ai);
  }

  void _quickBill() {
    if (CloudService.instance.accountApi?.user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.assistSignIn)));
      return;
    }
    widget.onVoiceBill?.call();
  }

  void _openAssistHelp() {
    if (CloudService.instance.accountApi == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.assistSignIn)));
      return;
    }
    openStorelyAi(context);
  }

  void _hideAiBanner() {
    final prefs = HomeSectionPrefs.instance;
    unawaited(prefs.setAiBannerHidden(true));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.homeAiBannerHidden),
          // An action keeps a snackbar up until tapped; let it time out.
          persist: false,
          action: SnackBarAction(
            label: context.l10n.undo,
            onPressed: () => unawaited(prefs.setAiBannerHidden(false)),
          ),
        ),
      );
  }

  /// Shop name ▾: "Your businesses" sheet. The open business opens its
  /// store profile (owners); Add a business uses the existing add flow.
  Future<void> _openBusinessSheet() async {
    final name = (_shopName?.trim().isNotEmpty ?? false)
        ? _shopName!.trim()
        : context.l10n.homeBusinessNamePlaceholder;
    final choice = await showAppOptionSheet<_BusinessChoice>(
      context,
      title: context.l10n.homeYourBusinesses,
      builder: (_) => _BusinessesSheet(shopName: name, logo: _shopLogo),
    );
    if (!mounted) return;
    switch (choice) {
      case _BusinessChoice.profile:
        if (CloudService.instance.state.value.isAdmin) {
          await _openStoreProfile();
        }
      case _BusinessChoice.add:
        await openBusinesses(context, add: true);
        if (mounted) _loadData();
      case null:
        break;
    }
  }

  Future<void> _openLanguage() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) =>
            LanguageScreen(onContinue: () => Navigator.of(routeContext).pop()),
      ),
    );
  }

  Future<void> _openBills({bool unpaidOnly = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BillsScreen(initialUnpaidOnly: unpaidOnly),
      ),
    );
    if (mounted) _loadData();
  }

  Future<void> _openUnpaidBills() => _openBills(unpaidOnly: true);

  Future<void> _openQrSheet() async {
    try {
      final products = await DatabaseHelper.instance.getAllProducts();
      if (!mounted) return;
      if (products.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.addProductsFirst)));
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => QrSheetScreen(products: products)),
      );
    } catch (error) {
      debugPrint('Home failed to open labels: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.genericLoadFailed)));
    }
  }

  void _openReports() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
    );
  }

  void _openDayBook() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const DayBookScreen()),
    );
  }

  Future<void> _newPurchase({bool withAi = false}) async {
    await openNewPurchaseFlow(context, withAi: withAi);
    if (mounted) _loadData();
  }

  void _openExpenses() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const ExpensesScreen()),
    );
  }
}

class _ShopNameGuide extends StatelessWidget {
  final VoidCallback onAddName;
  const _ShopNameGuide({required this.onAddName});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      key: const ValueKey('onboarding-shop-name'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.homeNameShopTitle,
            style: AppText.headline.copyWith(color: AppColors.labelOf(context)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.homeNameShopDetail,
            style: AppText.subheadline.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            key: const ValueKey('onboarding-shop-name-button'),
            onPressed: onAddName,
            icon: const Icon(Icons.storefront_outlined, size: 18),
            label: Text(l10n.homeNameShopAction),
          ),
        ],
      ),
    );
  }
}

/// After the first item and until the first bill: points to the bill screen.
class _FirstBillGuide extends StatelessWidget {
  final VoidCallback onCreateBill;
  const _FirstBillGuide({required this.onCreateBill});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      key: const ValueKey('onboarding-first-bill'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.homeFirstBillTitle,
            style: AppText.headline.copyWith(color: AppColors.labelOf(context)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.homeFirstBillDetail,
            style: AppText.subheadline.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            key: const ValueKey('onboarding-first-bill-button'),
            onPressed: onCreateBill,
            icon: const Icon(Icons.receipt_long_outlined, size: 18),
            label: Text(l10n.createBill),
          ),
        ],
      ),
    );
  }
}

class _FirstItemGuide extends StatelessWidget {
  final VoidCallback onAddProduct;
  const _FirstItemGuide({required this.onAddProduct});

  @override
  Widget build(BuildContext context) => AppCard(
    key: const ValueKey('onboarding-guidance'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Get your shop ready',
          style: AppText.headline.copyWith(color: AppColors.labelOf(context)),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Start with a name, selling price and opening stock. You can bill offline.',
          style: AppText.subheadline.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TestKeys.tag(
          TestKeys.homeAddProductBtn,
          button: true,
          FilledButton.icon(
            key: const ValueKey('onboarding-add-product'),
            onPressed: onAddProduct,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add your first item'),
          ),
        ),
      ],
    ),
  );
}

// ── Shared helpers ────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.xl,
        horizontal: AppSpacing.lg,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: AppColors.secondaryLabelOf(context)),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              message,
              style: AppText.caption.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _cleanBillNumber(Bill bill) {
  if (bill.billNumber.isEmpty) return 'Bill #${bill.id}';
  return bill.billNumber.replaceFirst(RegExp(r'^SHOP-LOCAL-local-'), 'INV-');
}
