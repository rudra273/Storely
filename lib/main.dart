import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'db/database_helper.dart';
import 'screens/app_lock_gate.dart';
import 'screens/home_screen.dart';
import 'screens/products_screen.dart';
import 'screens/parties_screen.dart';
import 'screens/store_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/startup_error_screen.dart';
import 'screens/welcome_screen.dart';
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

class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _isLoading = true;
  bool _isFirstLaunch = true;

  @override
  void initState() {
    super.initState();
    _checkFirstLaunch();
  }

  Future<void> _checkFirstLaunch() async {
    final needsSetup = !await DatabaseHelper.instance.hasCompletedShopSetup();
    // A returning user who is already signed in to cloud has onboarded, even if
    // their local shop name hasn't synced yet (newly-invited staff). At cold
    // start membership isn't resolved, so use signed-in as the durable signal.
    final signedInToCloud = CloudService.instance.state.value.isSignedIn;
    if (mounted) {
      setState(() {
        _isFirstLaunch = needsSetup && !signedInToCloud;
        _isLoading = false;
      });
    }
  }

  Future<void> _completeWelcome() async {
    // A user who joined a cloud shop has finished setup even if the shop's name
    // hasn't synced to this device yet (a newly-invited staff member starts with
    // an empty/'My Shop' local profile). Treat cloud membership as done so the
    // welcome screen doesn't loop back on itself.
    final cloudState = CloudService.instance.state.value;
    final joinedCloudShop =
        cloudState.isSignedIn &&
        cloudState.membership == CloudMembership.member;
    final needsSetup = !await DatabaseHelper.instance.hasCompletedShopSetup();
    if (mounted) {
      setState(() {
        _isFirstLaunch = needsSetup && !joinedCloudShop;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      );
    }
    return _isFirstLaunch
        ? WelcomeScreen(onComplete: _completeWelcome)
        : const ReminderHost(child: AppShell());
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

// ── Custom Bottom Nav Bar (DO NOT CHANGE) ──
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
          top: BorderSide(color: AppColors.separatorOf(context), width: 0.5),
        ),
      ),
      // Tab labels are the one text kept small (HIG): they grow at most 20 %
      // so the five tabs always fit; screens scale fully.
      child: SafeArea(
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TestKeys.tag(
                  TestKeys.navHome,
                  _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home,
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
                    activeIcon: Icons.inventory_2,
                    label: context.l10n.navProducts,
                    isActive: currentIndex == 1,
                    onTap: () => onTabTap(1),
                  ),
                  button: true,
                ),
                TestKeys.tag(
                  TestKeys.navScan,
                  GestureDetector(
                    onTap: onScanTap,
                    child: Container(
                      width: 52,
                      height: 52,
                      margin: const EdgeInsets.only(bottom: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accentOf(context),
                        shape: BoxShape.circle,
                        boxShadow: AppShadows.soft,
                      ),
                      child: Icon(
                        Icons.qr_code_scanner_rounded,
                        color: AppColors.onAccentOf(context),
                        size: 26,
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
                    activeIcon: Icons.storefront,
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

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        height: AppSpacing.minTouch + 8,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              width: 56,
              height: 30,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.accentSoftOf(context)
                    : Colors.transparent,
                borderRadius: AppRadius.pillRadius,
              ),
              child: Icon(
                isActive ? activeIcon : icon,
                color: isActive
                    ? AppColors.onAccentSoftOf(context)
                    : inactiveColor,
                size: 24,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.visible,
              softWrap: false,
              style: AppText.caption1.copyWith(
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
