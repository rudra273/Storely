import 'dart:async';

import 'package:flutter/material.dart';

import '../services/cloud_service.dart';
import '../services/reminder_service.dart';
import 'products_screen.dart';
import 'reports_screens.dart';

/// Keeps Store reminders up to date and opens the right screen when one is
/// tapped. Sits around the main app, after the app lock and welcome screens.
class ReminderHost extends StatefulWidget {
  final Widget child;
  final ReminderService? service;

  const ReminderHost({super.key, required this.child, this.service});

  @override
  State<ReminderHost> createState() => _ReminderHostState();
}

class _ReminderHostState extends State<ReminderHost>
    with WidgetsBindingObserver {
  late (String?, CloudMembership, String?, String?) _identity;
  bool _opening = false;

  ReminderService get _service => widget.service ?? ReminderService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _identity = _currentIdentity();
    CloudService.instance.state.addListener(_onCloudChanged);
    _service.openRequest.addListener(_onOpenRequest);
    unawaited(_service.refresh());
    WidgetsBinding.instance.addPostFrameCallback((_) => _onOpenRequest());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    CloudService.instance.state.removeListener(_onCloudChanged);
    _service.openRequest.removeListener(_onOpenRequest);
    super.dispose();
  }

  static (String?, CloudMembership, String?, String?) _currentIdentity() {
    final state = CloudService.instance.state.value;
    return (
      state.user?.id,
      state.membership,
      state.shopRole,
      state.config?.url,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // On leaving, the numbers reflect everything just done in the app; on
    // return, anything synced while away.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.resumed) {
      unawaited(_service.refresh());
    }
  }

  void _onCloudChanged() {
    final next = _currentIdentity();
    if (next == _identity) return;
    _identity = next;
    unawaited(_service.refresh());
  }

  Future<void> _onOpenRequest() async {
    final kind = _service.openRequest.value;
    if (kind == null || _opening || !mounted) return;
    _service.openRequest.value = null;
    _opening = true;
    try {
      final screen = switch (kind) {
        ReminderKind.dailySales => const DayBookScreen(),
        ReminderKind.dues => const ReceivablesScreen(),
        ReminderKind.lowStock => const ProductsScreen(
          initialLowStockOnly: true,
          isActiveMainTab: false,
        ),
      };
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => screen));
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
