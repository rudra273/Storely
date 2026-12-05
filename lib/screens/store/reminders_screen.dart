import 'package:flutter/material.dart';

import '../../db/database_helper.dart';
import '../../l10n/l10n.dart';
import '../../services/cloud_service.dart';
import '../../services/reminder_service.dart';
import '../../theme/app_theme.dart';

/// Store → Reminders: daily nudges on this phone for sales, dues and stock.
class RemindersScreen extends StatefulWidget {
  final ReminderService? service;

  const RemindersScreen({super.key, this.service});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  ReminderSettings? _settings;
  ReminderKind? _busy;
  bool _exact = true;

  ReminderService get _service => widget.service ?? ReminderService.instance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await ReminderSettings.load();
    final exact = settings.enabledCount == 0 || await _service.exactAllowed();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _exact = exact;
    });
  }

  bool get _canSeeDues =>
      CloudService.instance.state.value.isAdmin &&
      (DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true);

  Future<void> _run(ReminderKind kind, Future<bool> Function() action) async {
    if (_busy != null) return;
    setState(() => _busy = kind);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final allowed = await action();
      if (!mounted) return;
      if (!allowed) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.remPermissionDenied)),
        );
      }
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(l10n.remSaveFailed)));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
    await _load();
  }

  Future<void> _toggle(ReminderKind kind, bool on) {
    final minute = _settings![kind].minuteOfDay;
    return _run(kind, () async {
      if (on) return _service.enable(kind, minute);
      await _service.disable(kind);
      return true;
    });
  }

  Future<void> _pickTime(ReminderKind kind) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _settings![kind].time,
    );
    if (!mounted || picked == null) return;
    await _run(kind, () async {
      await _service.setTime(kind, ReminderSetting.minuteOf(picked));
      return true;
    });
  }

  Future<void> _allowExact() async {
    await _service.allowExact();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = _settings;
    final kinds = [
      ReminderKind.dailySales,
      if (_canSeeDues) ReminderKind.dues,
      ReminderKind.lowStock,
    ];
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(l10n.reminders)),
      body: settings == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(l10n.remIntro, style: AppText.caption),
                const SizedBox(height: AppSpacing.lg),
                for (final kind in kinds) ...[
                  _ReminderCard(
                    kind: kind,
                    setting: settings[kind],
                    busy: _busy == kind,
                    onToggle: (on) => _toggle(kind, on),
                    onPickTime: () => _pickTime(kind),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (!_exact) _ExactCard(onAllow: _allowExact),
              ],
            ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final ReminderKind kind;
  final ReminderSetting setting;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;

  const _ReminderCard({
    required this.kind,
    required this.setting,
    required this.busy,
    required this.onToggle,
    required this.onPickTime,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, hint, icon) = switch (kind) {
      ReminderKind.dailySales => (
        l10n.remDailySales,
        l10n.remDailySalesHint,
        Icons.bar_chart_rounded,
      ),
      ReminderKind.dues => (
        l10n.remDues,
        l10n.remDuesHint,
        Icons.account_balance_wallet_outlined,
      ),
      ReminderKind.lowStock => (
        l10n.remLowStock,
        l10n.remLowStockHint,
        Icons.inventory_2_outlined,
      ),
    };
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LeadingIconChip(icon: icon, color: AppColors.amber),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.subtitle),
                    const SizedBox(height: 2),
                    Text(hint, style: AppText.caption),
                  ],
                ),
              ),
              Switch(
                key: ValueKey('reminder-${kind.storageId}'),
                value: setting.enabled,
                onChanged: busy ? null : onToggle,
              ),
            ],
          ),
          if (setting.enabled) ...[
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.only(left: 48),
              child: TextButton.icon(
                key: ValueKey('reminder-time-${kind.storageId}'),
                onPressed: busy ? null : onPickTime,
                icon: const Icon(Icons.schedule_rounded, size: 18),
                label: Text('${l10n.remTime}: ${setting.time.format(context)}'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExactCard extends StatelessWidget {
  final VoidCallback onAllow;

  const _ExactCard({required this.onAllow});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      key: const ValueKey('reminder-exact'),
      color: AppColors.amber.withValues(alpha: 0.08),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          const LeadingIconChip(
            icon: Icons.alarm_rounded,
            color: AppColors.amber,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.remExactTitle, style: AppText.subtitle),
                const SizedBox(height: 2),
                Text(l10n.remExactHint, style: AppText.caption),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilledButton(onPressed: onAllow, child: Text(l10n.remExactAllow)),
        ],
      ),
    );
  }
}
