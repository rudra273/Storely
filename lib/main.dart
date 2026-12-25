import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config/cloud_defaults.dart';
import 'db/account_partitions.dart';
import 'db/database_helper.dart';
import 'screens/app_lock_gate.dart';
import 'screens/home_screen.dart';
import 'screens/products_screen.dart';
import 'screens/parties_screen.dart';
import 'screens/store_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/startup_error_screen.dart';
import 'screens/onboarding/language_screen.dart';
import 'screens/onboarding/account_check_screen.dart';
import 'screens/onboarding/login_screen.dart';
import 'screens/reminder_host.dart';
import 'screens/shared/app_status_widgets.dart';
import 'services/app_settings_service.dart';
import 'services/app_status_service.dart';
import 'services/cloud_service.dart';
import 'services/auth/mobile_access.dart';
import 'services/home_section_prefs.dart';
import 'services/thermal/thermal_printer_service.dart';
import 'services/sync_status.dart';
import 'services/reminder_service.dart';
import 'services/app_log.dart';
import 'theme/app_theme.dart';
import 'l10n/l10n.dart';
import 'widgets/storely_nav_bar.dart';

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
/// [StartupErrorApp] (retry / copy diagnostics) instead of a blank
/// screen.
Future<void> _start() async {
  try {
    // A release build must only ever talk to an https API.
    CloudDefaults.checkReleaseConfig();
    // Each account has its own database on this phone; open the one in use
    // (or the empty lobby while signed out). See account_partitions.dart.
    AccountPartitions.enabled = true;
    DatabaseHelper.databaseFileName = await AccountPartitions.startupFile();
    // Open (and upgrade) the database first so a failure is caught here.
    await DatabaseHelper.instance.database;
    await AppSettingsService.instance.load();
    await HomeSectionPrefs.instance.load();
    await AppStatusService.instance.load();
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
        localizationsDelegates: appLocalizationsDelegates,
        navigatorKey: _navigatorKey,
        // App Lock sits above the Navigator so it covers every screen.
        builder: (context, child) => AppLockGate(
          navigatorKey: _navigatorKey,
          child: ValueListenableBuilder<AccessCheck>(
            valueListenable: CloudService.instance.mobileAccess.status,
            child: child,
            builder: (context, access, navigator) => Stack(
              fit: StackFit.expand,
              children: [
                ExcludeFocus(
                  excluding: access != AccessCheck.open,
                  child: Offstage(
                    offstage: access != AccessCheck.open,
                    child: navigator,
                  ),
                ),
                if (access != AccessCheck.open)
                  Scaffold(
                    body: SafeArea(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: access == AccessCheck.checking
                              ? const CircularProgressIndicator()
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      context.l10n.sessionVerifyTitle,
                                      style: AppText.headline,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Text(
                                      access == AccessCheck.denied
                                          ? context.l10n.shopAccessDenied
                                          : context.l10n.sessionVerifyBody,
                                    ),
                                    if (CloudService
                                        .instance
                                        .mobileAccess
                                        .owned
                                        .isNotEmpty)
                                      TextButton(
                                        onPressed: CloudService
                                            .instance
                                            .returnToOwnedBusiness,
                                        child: Text(
                                          context.l10n.returnToOwnedShop,
                                        ),
                                      ),
                                    const SizedBox(height: AppSpacing.lg),
                                    FilledButton(
                                      onPressed: () => CloudService.instance
                                          .verifyAccess(cover: true),
                                      child: Text(context.l10n.retry),
                                    ),
                                    TextButton(
                                      onPressed: () => CloudService.instance
                                          .signOut(confirmLock: true),
                                      child: Text(context.l10n.accSignOut),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        home: const AppGate(),
      ),
    );
  }
}

/// Decides the first screen: language → sign in → the app.
///
/// Everyone signs in (Google). The language is asked once; sign-in is asked
/// again whenever the phone is signed out. Owners can keep working offline. The shop name is not asked up front: Home offers it later.
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

enum _GateStage { loading, language, login, accountCheck, app }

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
  /// The data-owner check (no internet) holds the app until it passes.
  void _onCloudChanged() {
    final cloud = CloudService.instance.state.value;
    if ((_stage == _GateStage.app || _stage == _GateStage.accountCheck) &&
        !cloud.isSignedIn) {
      setState(() => _stage = _GateStage.login);
    } else if (_stage == _GateStage.app && cloud.holdsApp) {
      setState(() => _stage = _GateStage.accountCheck);
    } else if (_stage == _GateStage.accountCheck && !cloud.holdsApp) {
      CloudService.instance.openWorkspace();
      setState(() => _stage = _GateStage.app);
    }
  }

  void _decide() {
    final _GateStage next;
    if (!AppSettingsService.instance.languageChosen) {
      next = _GateStage.language;
    } else if (!CloudService.instance.state.value.isSignedIn) {
      next = _GateStage.login;
    } else if (CloudService.instance.state.value.holdsApp) {
      next = _GateStage.accountCheck;
    } else {
      next = _GateStage.app;
    }
    if (next == _GateStage.app && !CloudService.instance.mobileAccess.active) {
      CloudService.instance.openWorkspace();
    }
    if (mounted) setState(() => _stage = next);
  }

  @override
  Widget build(BuildContext context) {
    return switch (_stage) {
      _GateStage.loading => Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      _GateStage.language => LanguageScreen(welcome: true, onContinue: _decide),
      _GateStage.login => LoginScreen(
        onSignedIn: ({required joinedShop}) => _decide(),
      ),
      _GateStage.accountCheck => const AccountCheckScreen(),
      _GateStage.app => KeyedSubtree(
        key: ValueKey('business-${CloudService.instance.shopGeneration.value}'),
        child: const ReminderHost(child: AppStatusHost(child: AppShell())),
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

  bool _hasDraft = false;

  @override
  void initState() {
    super.initState();
    _refreshDraft();
  }

  /// Shows the New Bill dot while an unsaved cart or held bill waits.
  Future<void> _refreshDraft() async {
    var hasDraft = false;
    try {
      final db = DatabaseHelper.instance;
      hasDraft =
          (await db.loadCartDraft()).isNotEmpty ||
          (await db.getHeldBills()).isNotEmpty;
    } catch (e) {
      debugPrint('Draft check failed: $e');
    }
    if (!mounted || hasDraft == _hasDraft) return;
    setState(() => _hasDraft = hasDraft);
  }

  void _openScanner() => _openBill(const ScanScreen(focusSearchOnOpen: true));

  void _startBill(BillStartOption option) => _openBill(switch (option) {
    BillStartOption.voice => const ScanScreen(startVoice: true),
    BillStartOption.scanBarcode => const ScanScreen(
      initialMode: BillingEntryMode.scan,
    ),
    BillStartOption.searchItems => const ScanScreen(
      initialMode: BillingEntryMode.manual,
      focusSearchOnOpen: true,
    ),
  });

  void _openBill(ScanScreen screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen)).then((
      _,
    ) {
      if (!mounted) return;
      setState(() {
        _homeRefreshToken++;
        _productsRefreshToken++;
        _partiesRefreshToken++;
      });
      _refreshDraft();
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
        onVoiceBill: () => _startBill(BillStartOption.voice),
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
        bottomNavigationBar: StorelyNavBar(
          currentIndex: _currentIndex,
          onTabTap: _switchTab,
          onNewBill: _openScanner,
          onStartBill: _startBill,
          hasDraft: _hasDraft,
        ),
      ),
    );
  }
}
