import 'dart:convert';
import 'dart:typed_data';

import '../l10n/l10n.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/test_keys.dart';
import '../db/database_helper.dart';
import '../models/bill.dart';
import '../models/home_dashboard_period.dart';
import '../models/party.dart';
import '../models/product.dart';
import '../models/shop_profile.dart';
import 'analytics_screen.dart';
import 'qr_sheet_screen.dart';
import 'notifications_screen.dart';
import 'bills_screen.dart';
import 'expenses_screen.dart';
import 'store/store_profile_screen.dart';
import 'shared/sync_status_widgets.dart';
import 'shared/bill_quick_sheet.dart';
import '../services/needs_action.dart';
import '../services/home_search.dart';
import '../services/cloud_service.dart';
import 'products_screen.dart';
import 'parties_screen.dart';
import 'home/home_section_settings.dart';
import '../services/home_section_prefs.dart';
import '../utils/money.dart';

part 'home/home_dashboard_widgets.dart';

class HomeScreen extends StatefulWidget {
  final int refreshToken;
  final ValueChanged<int> onNavigate;
  final VoidCallback onAddProduct;

  /// Opens a new bill; when set, Home guides a new shop to its first bill.
  final VoidCallback? onCreateBill;

  const HomeScreen({
    super.key,
    this.refreshToken = 0,
    required this.onNavigate,
    required this.onAddProduct,
    this.onCreateBill,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Product> _lowStockProducts = [];

  /// False until the first load finishes, so zeros never flash as if the
  /// shop had no data.
  bool _loaded = false;
  bool _loadFailed = false;
  bool _searchFailed = false;
  bool _searchLoaded = false;
  int _needsActionCount = 0;
  List<Product> _searchProducts = [];
  List<Bill> _unpaidBills = [];
  List<Bill> _bills = [];
  List<PartySummary> _parties = [];
  int _runningLow = 0;
  double _outstanding = 0;
  bool _hasFirstProduct = false;
  bool _needsShopName = false;
  bool _hasSavedOriginalInvoice = false;
  (String?, CloudMembership, String?, String?)? _cloudSearchIdentity;
  int _loadGeneration = 0;
  int _searchGeneration = 0;
  CheckoutScope? _loadedSearchScope;
  HomeFinancials? _financials;
  HomeDashboardPeriod? _loadedPeriod;
  bool _savingPeriod = false;
  String? _shopName;

  /// Shop logo for the header avatar; decoded only when the stored base64
  /// changes so reloads don't re-decode the image.
  String? _shopLogoBase64;
  Uint8List? _shopLogo;
  final _homeSearchCtrl = TextEditingController();
  String _homeSearchQuery = '';
  bool _searchOpen = false;

  @override
  void initState() {
    super.initState();
    _homeSearchCtrl.addListener(_onSearchChanged);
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
    _homeSearchCtrl.clear();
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
    _loadData(refreshSearch: false);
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

  void _onSearchChanged() {
    final q = _homeSearchCtrl.text.trim();
    if (q != _homeSearchQuery) {
      setState(() => _homeSearchQuery = q);
    }
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _loadData();
  }

  @override
  void dispose() {
    _homeSearchCtrl.removeListener(_onSearchChanged);
    HomeSectionPrefs.instance.removeListener(_onPrefsChanged);
    CloudService.instance.state.removeListener(_onCloudSearchScopeChanged);
    _homeSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _editLowStockThreshold() async {
    final db = DatabaseHelper.instance;
    var baseline = await db.captureSettingsEditBaseline();
    if (!mounted) return;
    final threshold = await db.getLowStockThreshold();
    if (!mounted) return;
    await showNeedsAttentionSettings(
      context,
      threshold: threshold,
      onThreshold: (value) async {
        baseline = await db.saveLowStockThresholdWithBaseline(
          value,
          baseline: baseline,
        );
        if (mounted) await _loadData();
      },
    );
  }

  Future<void> _loadData({bool refreshSearch = true}) async {
    if (!mounted) return;
    final generation = ++_loadGeneration;
    if (_loadFailed) setState(() => _loadFailed = false);
    if (refreshSearch && _searchOpen) _loadSearchData();
    final db = DatabaseHelper.instance;
    final prefs = HomeSectionPrefs.instance;
    final period = prefs.period;
    final dates = period.ranges(DateTime.now());
    try {
      final scope = await db.captureCheckoutScope();
      if (!mounted || generation != _loadGeneration) return;
      final threshold = await db.getLowStockThreshold();
      if (!mounted || generation != _loadGeneration) return;
      final (
        progress,
        runningLow,
        lowStock,
        unpaid,
        outstanding,
        shopName,
        financials,
        needsActionCount,
        billSettings,
      ) = await (
        db.getFirstInvoiceProgress(),
        db.getLowStockCount(shopId: scope.shopId, threshold: threshold),
        db.getLowStockProducts(
          shopId: scope.shopId,
          threshold: threshold,
          limit: prefs.attentionCount,
        ),
        db.getUnpaidBills(
          shopId: scope.shopId,
          limit: prefs.unpaidCount,
          oldestFirst: prefs.unpaidSort == UnpaidBillsSort.oldest,
          highestBalanceFirst: prefs.unpaidSort == UnpaidBillsSort.highest,
        ),
        db.kpiUnpaidBillsValue(shopId: scope.shopId),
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
        _runningLow = runningLow;
        _outstanding = (outstanding['total'] as num).toDouble();
        _hasFirstProduct = progress.hasProducts;
        _needsShopName = needsShopName;
        _hasSavedOriginalInvoice = progress.hasInvoice;
        _financials = financials;
        _loadedPeriod = period;
        _unpaidBills = unpaid;
        _shopName = shopName;
        _lowStockProducts = lowStock;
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

  Future<void> _loadSearchData() async {
    final generation = ++_searchGeneration;
    setState(() {
      _searchLoaded = false;
      _searchFailed = false;
    });
    final db = DatabaseHelper.instance;
    try {
      final scope = await db.captureCheckoutScope();
      if (!mounted || generation != _searchGeneration) return;
      final (products, bills, parties) = await (
        db.getProductsForHomeSearch(scope.shopId),
        db.getBillsForHomeSearch(scope.shopId),
        db.getPartySummaries(),
      ).wait;
      if (!mounted || generation != _searchGeneration) return;
      final current = await isCurrentHomeSearchScope(scope);
      if (!mounted || generation != _searchGeneration || !current) return;
      setState(() {
        _searchLoaded = true;
        _loadedSearchScope = scope;
        _searchProducts = products;
        _bills = bills;
        _parties = parties;
      });
    } catch (error) {
      debugPrint('Home search failed to load: $error');
      if (!mounted || generation != _searchGeneration) return;
      setState(() => _searchFailed = true);
    }
  }

  void _toggleSearch() {
    if (_searchOpen) {
      _closeSearch();
      return;
    }
    setState(() => _searchOpen = true);
    _loadSearchData();
  }

  void _closeSearch() {
    _searchGeneration++;
    _homeSearchCtrl.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _searchOpen = false;
      _homeSearchQuery = '';
      _searchLoaded = false;
      _loadedSearchScope = null;
      _searchProducts = [];
      _bills = [];
      _parties = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final showSearchResults = _searchOpen && _homeSearchQuery.isNotEmpty;
    final period = HomeSectionPrefs.instance.period;
    final showItemSetup =
        !_hasFirstProduct &&
        !_hasSavedOriginalInvoice &&
        (DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true);

    return PopScope(
      canPop: !_searchOpen,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_searchOpen) _closeSearch();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: RefreshIndicator(
          color: AppColors.tintOf(context),
          onRefresh: _loadData,
          child: CustomScrollView(
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: AppScreenHeaderDelegate(
                  title: (_shopName?.trim().isNotEmpty ?? false)
                      ? _shopName!.trim()
                      : context.l10n.homeBusinessNamePlaceholder,
                  topPadding: MediaQuery.paddingOf(context).top,
                  leading: StoreAvatar(
                    name: _shopName ?? '',
                    logo: _shopLogo,
                    size: 36,
                    round: true,
                  ),
                  onTitleTap: CloudService.instance.state.value.isAdmin
                      ? _openStoreProfile
                      : null,
                  titleTapHint: context.l10n.storeEditShop,
                  titleOverride: _searchOpen
                      ? _HomeSearchField(controller: _homeSearchCtrl)
                      : null,
                  actions: [
                    if (!_searchOpen)
                      SyncStatusIcon(color: AppColors.labelOf(context)),
                    IconButton(
                      onPressed: _toggleSearch,
                      tooltip: _searchOpen
                          ? context.l10n.clearSearch
                          : context.l10n.search,
                      icon: Icon(
                        _searchOpen
                            ? Icons.close_rounded
                            : Icons.search_rounded,
                        color: AppColors.labelOf(context),
                        size: 24,
                      ),
                    ),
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
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: showSearchResults
                        ? [
                            if (_searchFailed)
                              AppErrorState(
                                title: context.l10n.homeSearchLoadFailed,
                                onRetry: _loadSearchData,
                              )
                            else if (!_searchLoaded)
                              const SizedBox(
                                height: 240,
                                child: AppSkeletonList(rows: 3, rowHeight: 80),
                              )
                            else
                              _HomeSearchResults(results: _searchResults),
                          ]
                        : _loadFailed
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
                            _HomePeriodPicker(
                              selected: period,
                              onSelected: _setPeriod,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _SalesHero(
                              period: period,
                              financials: _loadedPeriod == period
                                  ? _financials
                                  : null,
                              onBills: _openBills,
                            ),
                            if (_needsShopName &&
                                CloudService.instance.state.value.isAdmin) ...[
                              const SizedBox(height: AppSpacing.md),
                              _ShopNameGuide(onAddName: _openStoreProfile),
                            ],
                            if (showItemSetup) ...[
                              const SizedBox(height: AppSpacing.md),
                              _FirstItemGuide(
                                onAddProduct: widget.onAddProduct,
                              ),
                            ],
                            if (widget.onCreateBill != null &&
                                _loaded &&
                                _hasFirstProduct &&
                                !_hasSavedOriginalInvoice) ...[
                              const SizedBox(height: AppSpacing.md),
                              _FirstBillGuide(
                                onCreateBill: widget.onCreateBill!,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            _HomeStatusTiles(
                              runningLow: _runningLow,
                              outstanding: _outstanding,
                              onNeedsAttention: _openNeedsAttention,
                              onUnpaid: _openUnpaidBills,
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            _QuickActionsSection(
                              onAddProduct: showItemSetup
                                  ? null
                                  : widget.onAddProduct,
                              onQrSheet: _openQrSheet,
                              onReports: _openReports,
                              onExpenses: _openExpenses,
                            ),
                            if (!HomeSectionPrefs.instance.unpaidHidden) ...[
                              const SizedBox(height: AppSpacing.xl),
                              SectionHeader(
                                title: context.l10n.unpaidBills,
                                actionLabel: context.l10n.viewAll,
                                onAction: _openUnpaidBills,
                                onMenu: () => showUnpaidBillsSettings(context),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              _UnpaidBillsSection(
                                bills: _unpaidBills,
                                onTap: (bill) async {
                                  if (await showBillQuickSheet(context, bill) &&
                                      mounted) {
                                    _loadData();
                                  }
                                },
                              ),
                            ] else ...[
                              const SizedBox(height: AppSpacing.xl),
                              _HiddenSectionStrip(
                                title: context.l10n.unpaidBills,
                                onShow: () => HomeSectionPrefs.instance
                                    .setUnpaidHidden(false),
                              ),
                            ],
                            if (!HomeSectionPrefs.instance.attentionHidden) ...[
                              const SizedBox(height: AppSpacing.xl),
                              SectionHeader(
                                title: context.l10n.needsAttention,
                                actionLabel: context.l10n.viewAll,
                                onAction: () => widget.onNavigate(1),
                                onMenu: _editLowStockThreshold,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              _NeedsAttentionSection(
                                products: _lowStockProducts,
                                onUpdate: _loadData,
                              ),
                            ] else ...[
                              const SizedBox(height: AppSpacing.xl),
                              _HiddenSectionStrip(
                                title: context.l10n.needsAttention,
                                onShow: () => HomeSectionPrefs.instance
                                    .setAttentionHidden(false),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.xxl),
                          ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<_HomeSearchResult> get _searchResults {
    final query = HomeSearchQuery(_homeSearchQuery);
    final scope = _loadedSearchScope;
    if (!_searchLoaded || query.text.isEmpty || scope == null) return [];
    final shop = scope.shopId;
    final results = <_HomeSearchResult>[];

    final products =
        _searchProducts
            .where(
              (p) =>
                  p.shopId == shop &&
                  query.product(
                    p,
                    allowSupplier:
                        DatabaseHelper.instance.isAdminMutationAllowed
                            ?.call() ??
                        true,
                  ),
            )
            .toList()
          ..sort((a, b) {
            final name = a.name.toLowerCase().compareTo(b.name.toLowerCase());
            return name != 0 ? name : a.uuid.compareTo(b.uuid);
          });
    final bills =
        _bills.where((b) => b.shopId == shop && query.bill(b)).toList()
          ..sort((a, b) {
            final date = b.createdAt.compareTo(a.createdAt);
            if (date != 0) return date;
            final number = b.billNumber.compareTo(a.billNumber);
            return number != 0 ? number : a.uuid.compareTo(b.uuid);
          });
    final canSeeSuppliers =
        DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;
    final parties =
        _parties
            .where(
              (p) =>
                  p.party.shopId == shop &&
                  // Supplier details stay with the shop owner.
                  (p.party.isCustomer || canSeeSuppliers) &&
                  query.party(p.party),
            )
            .toList()
          ..sort((a, b) {
            final name = a.party.name.toLowerCase().compareTo(
              b.party.name.toLowerCase(),
            );
            return name != 0 ? name : a.party.uuid.compareTo(b.party.uuid);
          });
    for (final product in products.take(5)) {
      results.add(
        _HomeSearchResult(
          icon: Icons.inventory_2_outlined,
          color: AppColors.tintOf(context),
          title: product.name,
          subtitle: 'Item · ${product.quantityLabel} in stock',
          trailing: rupees(product.sellingPrice, decimals: 0),
          onTap: () => _openSearchProduct(product, scope),
        ),
      );
    }

    for (final bill in bills.take(5)) {
      results.add(
        _HomeSearchResult(
          icon: Icons.receipt_long_outlined,
          color: AppColors.tintOf(context),
          title: _cleanBillNumber(bill),
          subtitle: 'Bill · ${bill.customerName}',
          trailing: rupees(bill.totalAmount, decimals: 0),
          onTap: () => _openSearchBill(bill, scope),
        ),
      );
    }

    for (final summary in parties.take(5)) {
      final balance = summary.balance;
      results.add(
        _HomeSearchResult(
          icon: Icons.people_outline_rounded,
          color: AppColors.tintOf(context),
          title: summary.party.name,
          subtitle: PartyType.label(summary.party.type),
          trailing: balance.abs() < 0.005
              ? 'Settled'
              : '${balance > 0 ? 'To Collect' : 'To Pay'} '
                    '${rupees(balance.abs(), decimals: 0)}',
          onTap: () => _openSearchParty(summary.party, scope),
        ),
      );
    }

    return results;
  }

  Future<bool> _searchScopeIsCurrent(CheckoutScope scope) async {
    if (!await isCurrentHomeSearchScope(scope)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Shop changed. Search again.')),
        );
        _loadData();
      }
      return false;
    }
    return mounted;
  }

  Future<void> _openSearchProduct(Product product, CheckoutScope scope) async {
    final matches = (await DatabaseHelper.instance.getProductsForHomeSearch(
      scope.shopId,
    )).where((p) => p.uuid == product.uuid);
    if (!await _searchScopeIsCurrent(scope) || !mounted) return;
    if (matches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This product is no longer available.')),
      );
      _loadData();
      return;
    }
    final fresh = matches.single;
    if (!(DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true)) {
      await showModalBottomSheet<void>(
        context: context,
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(fresh.name, style: AppText.title),
                if (fresh.itemCode != null)
                  Text('Code: ${fresh.itemCode}', style: AppText.body),
                if (fresh.barcode != null)
                  Text('Barcode: ${fresh.barcode}', style: AppText.body),
                if (fresh.category != null)
                  Text('Category: ${fresh.category}', style: AppText.body),
                Text(
                  'Selling price: ${rupees(fresh.sellingPrice)}',
                  style: AppText.body,
                ),
                Text('In stock: ${fresh.quantityLabel}', style: AppText.body),
              ],
            ),
          ),
        ),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductsScreen(
          initialProductUuid: product.uuid,
          searchScope: scope,
        ),
      ),
    );
    if (mounted) _loadData();
  }

  Future<void> _openSearchBill(Bill bill, CheckoutScope scope) async {
    final db = DatabaseHelper.instance;
    final fresh = bill.id == null ? null : await db.getBillById(bill.id!);
    if (!await _searchScopeIsCurrent(scope) || !mounted) return;
    if (fresh == null ||
        fresh.uuid != bill.uuid ||
        fresh.shopId != scope.shopId ||
        fresh.deletedAt != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This invoice is no longer available.')),
      );
      _loadData();
      return;
    }
    if (await showBillQuickSheet(context, fresh) && mounted) _loadData();
  }

  Future<void> _openSearchParty(Party party, CheckoutScope scope) async {
    if (!await _searchScopeIsCurrent(scope) || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartyDetailScreen(partyId: party.id!),
      ),
    );
    if (mounted) _loadData();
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

  Future<void> _openNeedsAttention() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ProductsScreen(
          initialLowStockOnly: true,
          isActiveMainTab: false,
        ),
      ),
    );
    if (mounted) _loadData();
  }

  Future<void> _openQrSheet() async {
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
  }

  void _openReports() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
    );
  }

  void _openExpenses() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const ExpensesScreen()),
    );
  }
}

// ── Home Search ───────────────────────────────────────────────────────────────

/// Inline, borderless search field shown in the header after tapping search.
class _HomeSearchField extends StatelessWidget {
  final TextEditingController controller;

  const _HomeSearchField({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextField(
        key: const ValueKey('home-global-search'),
        controller: controller,
        maxLength: 60,
        autofocus: true,
        textInputAction: TextInputAction.search,
        style: AppText.body.copyWith(color: AppColors.labelOf(context)),
        cursorColor: AppColors.tintOf(context),
        decoration: InputDecoration(
          counterText: '',
          isCollapsed: true,
          filled: false,
          hintText: context.l10n.searchEverything,
          hintStyle: AppText.body.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }
}

/// Search results list shown in the body when a query is active.
class _HomeSearchResults extends StatelessWidget {
  final List<_HomeSearchResult> results;

  const _HomeSearchResults({required this.results});

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return _EmptyState(
        icon: Icons.search_off_rounded,
        message: 'No matching items, bills, or parties',
      );
    }
    return CompactListCard(
      rows: results
          .map(
            (result) => CompactListRow(
              leading: LeadingIconChip(icon: result.icon, color: result.color),
              title: result.title,
              subtitle: result.subtitle,
              trailing: Text(
                result.trailing,
                style: AppText.subheadline.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.labelOf(context),
                  fontFeatures: AppText.tabular,
                ),
              ),
              onTap: result.onTap,
            ),
          )
          .toList(),
    );
  }
}

class _HomeSearchResult {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String trailing;
  final VoidCallback onTap;

  const _HomeSearchResult({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });
}

// ── Hidden section strip ──────────────────────────────────────────────────────

/// Slim placeholder shown in place of a hidden home section so the user always
/// has a way to bring it back. Replaces the previous behaviour where hiding a
/// section also removed its only "unhide" control.
class _HiddenSectionStrip extends StatelessWidget {
  final String title;
  final VoidCallback onShow;

  const _HiddenSectionStrip({required this.title, required this.onShow});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.softFillOf(context),
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.visibility_off_outlined,
            size: 18,
            color: AppColors.secondaryLabelOf(context),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '$title hidden',
              style: AppText.body.copyWith(
                color: AppColors.secondaryLabelOf(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onShow,
            icon: const Icon(Icons.visibility_outlined, size: 18),
            label: const Text('Show'),
          ),
        ],
      ),
    );
  }
}

/// The shop name is not asked at first run; this asks for it on Home until set.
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

// ── Unpaid Bills Section ─────────────────────────────────────────────────────

class _UnpaidBillsSection extends StatelessWidget {
  final List<Bill> bills;
  final ValueChanged<Bill> onTap;
  const _UnpaidBillsSection({required this.bills, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (bills.isEmpty) {
      return _EmptyState(
        icon: Icons.task_alt_rounded,
        message: context.l10n.allBillsPaid,
      );
    }
    return CompactListCard(
      rows: bills
          .map(
            (bill) => CompactListRow(
              onTap: () => onTap(bill),
              leading: const AppIconTile(icon: Icons.receipt_long_outlined),
              title: bill.customerName.isEmpty
                  ? context.l10n.walkIn
                  : bill.customerName,
              subtitle:
                  '${_cleanBillNumber(bill)} · '
                  '${context.l10n.itemCount(bill.itemCount)}',
              trailing: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    rupees(bill.balanceDue, decimals: 0),
                    style: AppText.headline.copyWith(
                      color: AppColors.labelOf(context),
                      fontFeatures: AppText.tabular,
                    ),
                  ),
                  const SizedBox(height: 3),
                  bill.paymentStatus == Bill.statusPartial
                      ? StatusPill(
                          label: context.l10n.partial,
                          variant: PillVariant.warning,
                        )
                      : StatusPill(
                          label: context.l10n.unpaid,
                          variant: PillVariant.unpaid,
                        ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

// ── Needs Attention Section ──────────────────────────────────────────────────

class _NeedsAttentionSection extends StatelessWidget {
  final List<Product> products;
  final VoidCallback onUpdate;

  const _NeedsAttentionSection({
    required this.products,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return _EmptyState(
        icon: Icons.inventory_2_outlined,
        message: context.l10n.allStockedUp,
      );
    }

    // Leading widget is an 8 dp StatusDot (plus 16 dp padding + 12 dp gap),
    // so the inset separator aligns cleanly with the item name.
    return CompactListCard(
      separatorIndent: AppSpacing.lg + 8 + AppSpacing.md,
      rows: products
          .map((p) => _LowStockRow(product: p, onUpdate: onUpdate))
          .toList(),
    );
  }
}

class _LowStockRow extends StatelessWidget {
  final Product product;
  final VoidCallback onUpdate;

  const _LowStockRow({required this.product, required this.onUpdate});

  @override
  Widget build(BuildContext context) {
    final isOut = product.quantity == 0;
    return CompactListRow(
      leading: StatusDot(
        color: isOut
            ? AppColors.dangerOf(context)
            : AppColors.warningOf(context),
      ),
      title: product.name,
      subtitle: isOut ? 'Out of stock' : 'Only ${product.quantityLabel} left',
      trailing: StatusPill(
        label: isOut ? 'Out' : 'Low',
        variant: isOut ? PillVariant.out : PillVariant.low,
      ),
      onTap: () => _addStock(context),
    );
  }

  /// Stock changes only through the Add stock sheet, so it is recorded in
  /// the item's stock history.
  Future<void> _addStock(BuildContext context) async {
    if (await showStockAdjustSheet(context, product)) onUpdate();
  }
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
          Text(
            message,
            style: AppText.caption.copyWith(
              color: AppColors.secondaryLabelOf(context),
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
