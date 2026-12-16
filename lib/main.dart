import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config/cloud_defaults.dart';
import 'db/database_helper.dart';
import 'screens/app_lock_gate.dart';
import 'screens/home_screen.dart';
import 'screens/products_screen.dart';
import 'screens/parties_screen.dart';
import 'screens/store_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/startup_error_screen.dart';
import 'screens/onboarding/language_screen.dart';
import 'screens/onboarding/login_screen.dart';
import 'screens/reminder_host.dart';
import 'services/app_settings_service.dart';
import 'services/cloud_service.dart';
import 'services/home_section_prefs.dart';
import 'services/thermal/thermal_printer_service.dart';
import 'services/kpi_prefs.dart';
import 'services/sync_status.dart';
import 'services/reminder_service.dart';
import 'services/app_log.dart';
import 'theme/app_theme.dart';
import 'l10n/l10n.dart';
import 'utils/test_keys.dart';

export 'theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  await AppLog.init();
  await _start();
}

/// Opens the database and loads settings, then runs the app. A failure shows
/// [StartupErrorApp] (retry / save data / copy details) instead of a blank
/// screen.
Future<void> _start() async {
  try {
    // A release build must only ever talk to an https API.
    CloudDefaults.checkReleaseConfig();
    // Open (and upgrade) the database first so a failure is caught here.
    await DatabaseHelper.instance.database;
    await AppSettingsService.instance.load();
    await HomeSectionPrefs.instance.load();
    await KpiPrefs.instance.load();
    try {
      await CloudService.instance.initialize();
    } catch (error, stack) {
      // Cloud sync is optional: the shop keeps working offline.
      AppLog.error('Cloud init', error, stack);
    }
    await ThermalPrinterService.instance.load();
    // Reminders are optional: init logs and carries on if it fails.
    await ReminderService.instance.init();
    unawaited(SyncStatus.instance.refresh());
  } catch (error, stack) {
    AppLog.error('Startup', error, stack);
    await DatabaseHelper.instance.close().catchError((_) {});
    runApp(StartupErrorApp(error: error, stackTrace: stack, onRetry: _start));
    return;
  }
  runApp(const StorelyApp());
}

final _navigatorKey = GlobalKey<NavigatorState>();

class StorelyApp extends StatelessWidget {
  const StorelyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettingsService.instance,
      builder: (context, _) => MaterialApp(
        title: 'Storely',
        debugShowCheckedModeBanner: false,
        theme: StorelyTheme.light(),
        darkTheme: StorelyTheme.dark(),
        themeMode: AppSettingsService.instance.themeMode,
        locale: AppSettingsService.instance.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        navigatorKey: _navigatorKey,
        // App Lock sits above the Navigator so it covers every screen.
        builder: (context, child) => AppLockGate(
          navigatorKey: _navigatorKey,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const AppGate(),
      ),
    );
  }
}

/// Decides the first screen: language → sign in → the app.
///
/// Everyone signs in (Google). The language is asked once; sign-in is asked
/// again whenever the phone is signed out. Billing keeps working offline once
/// signed in. The shop name is not asked up front: Home offers it later.
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

enum _GateStage { loading, language, login, app }

class _AppGateState extends State<AppGate> {
  _GateStage _stage = _GateStage.loading;

  @override
  void initState() {
    super.initState();
    CloudService.instance.state.addListener(_onCloudChanged);
    CloudService.instance.shopGeneration.addListener(_onShopSwitched);
    _decide();
  }

  @override
  void dispose() {
    CloudService.instance.state.removeListener(_onCloudChanged);
    CloudService.instance.shopGeneration.removeListener(_onShopSwitched);
    super.dispose();
  }

  /// Another business was opened: close every screen of the old one and
  /// rebuild the app below (see the key in [build]), so nothing cached for
  /// the previous business survives.
  void _onShopSwitched() {
    if (!mounted) return;
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {});
  }

  /// Signed out (from Store, or the server ended the session): back to login.
  void _onCloudChanged() {
    if (_stage == _GateStage.app &&
        !CloudService.instance.state.value.isSignedIn) {
      setState(() => _stage = _GateStage.login);
    }
  }

  void _decide() {
    final _GateStage next;
    if (!AppSettingsService.instance.languageChosen) {
      next = _GateStage.language;
    } else if (!CloudService.instance.state.value.isSignedIn) {
      next = _GateStage.login;
    } else {
      next = _GateStage.app;
    }
    if (mounted) setState(() => _stage = next);
  }

  @override
  Widget build(BuildContext context) {
    return switch (_stage) {
      _GateStage.loading => Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      _GateStage.language => LanguageScreen(onContinue: _decide),
      _GateStage.login => LoginScreen(
        onSignedIn: ({required joinedShop}) => _decide(),
      ),
      _GateStage.app => KeyedSubtree(
        key: ValueKey('business-${CloudService.instance.shopGeneration.value}'),
        child: const ReminderHost(child: AppShell()),
      ),
    };
  }
}

// ── App Shell with Bottom Nav ── (DO NOT CHANGE)
class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;
  int _homeRefreshToken = 0;
  int _productsRefreshToken = 0;
  int _partiesRefreshToken = 0;
  int _storeRefreshToken = 0;
  int _productPurchaseRequestToken = 0;

  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
      if (index == 0) _homeRefreshToken++;
      if (index == 1) _productsRefreshToken++;
      if (index == 2) _partiesRefreshToken++;
      if (index == 3) _storeRefreshToken++;
    });
  }

  void _openScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ScanScreen(focusSearchOnOpen: true),
      ),
    ).then((_) {
      if (!mounted) return;
      setState(() {
        _homeRefreshToken++;
        _productsRefreshToken++;
        _partiesRefreshToken++;
      });
    });
  }

  void _goHomeFromBack() {
    if (_currentIndex == 0) return;
    _switchTab(0);
  }

  void _openProductPurchaseFlow() {
    setState(() {
      _productPurchaseRequestToken++;
    });
  }

  void _refreshAfterProductPurchaseFlow() {
    if (!mounted) return;
    setState(() {
      _homeRefreshToken++;
      _productsRefreshToken++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        refreshToken: _homeRefreshToken,
        onNavigate: _switchTab,
        onAddProduct: _openProductPurchaseFlow,
        onCreateBill: _openScanner,
      ),
      ProductsScreen(
        refreshToken: _productsRefreshToken,
        isActiveMainTab: _currentIndex == 1,
        openPurchaseFlowToken: _productPurchaseRequestToken,
        onPurchaseFlowComplete: _refreshAfterProductPurchaseFlow,
        onBackToHome: _goHomeFromBack,
      ),
      PartiesScreen(refreshToken: _partiesRefreshToken),
      StoreScreen(refreshToken: _storeRefreshToken),
    ];

    return PopScope(
      canPop: _currentIndex == 0 || _currentIndex == 1,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _currentIndex == 1) return;
        _goHomeFromBack();
      },
      child: Scaffold(
        body: IndexedStack(index: _currentIndex, children: pages),
        bottomNavigationBar: _BottomNavBar(
          currentIndex: _currentIndex,
          onTabTap: _switchTab,
          onScanTap: _openScanner,
        ),
      ),
    );
  }
}

// ── Custom Bottom Nav Bar ──
class _BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabTap;
  final VoidCallback onScanTap;

  const _BottomNavBar({
    required this.currentIndex,
    required this.onTabTap,
    required this.onScanTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevatedOf(context),
        border: Border(
          top: BorderSide(color: AppColors.separatorOf(context), width: 0.75),
        ),
      ),
      // Tab labels grow at most 20 % so all five slots always fit cleanly.
      child: SafeArea(
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TestKeys.tag(
                  TestKeys.navHome,
                  _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: context.l10n.navHome,
                    isActive: currentIndex == 0,
                    onTap: () => onTabTap(0),
                  ),
                  button: true,
                ),
                TestKeys.tag(
                  TestKeys.navProducts,
                  _NavItem(
                    icon: Icons.inventory_2_outlined,
                    activeIcon: Icons.inventory_2_rounded,
                    label: context.l10n.navProducts,
                    isActive: currentIndex == 1,
                    onTap: () => onTabTap(1),
                  ),
                  button: true,
                ),
                TestKeys.tag(
                  TestKeys.navScan,
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onScanTap,
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.brandGoldOf(context),
                          shape: BoxShape.circle,
                          boxShadow: AppShadows.soft,
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: AppColors.onBrandGold,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                  label: context.l10n.navScan,
                  button: true,
                ),
                TestKeys.tag(
                  TestKeys.navParties,
                  _NavItem(
                    icon: Icons.people_outline_rounded,
                    activeIcon: Icons.people_rounded,
                    label: context.l10n.navParties,
                    isActive: currentIndex == 2,
                    onTap: () => onTabTap(2),
                  ),
                  button: true,
                ),
                TestKeys.tag(
                  TestKeys.navStore,
                  _NavItem(
                    icon: Icons.storefront_outlined,
                    activeIcon: Icons.storefront_rounded,
                    label: context.l10n.navStore,
                    isActive: currentIndex == 3,
                    onTap: () => onTabTap(3),
                  ),
                  button: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon, activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = AppColors.labelOf(context);
    final inactiveColor = AppColors.secondaryLabelOf(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        height: 54,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: duration,
              width: isActive ? 20 : 0,
              height: 2.5,
              margin: const EdgeInsets.only(bottom: 5),
              decoration: BoxDecoration(
                color: isActive ? activeColor : Colors.transparent,
                borderRadius: AppRadius.pillRadius,
              ),
            ),
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? activeColor : inactiveColor,
              size: 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.visible,
              softWrap: false,
              style: AppText.caption1.copyWith(
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
