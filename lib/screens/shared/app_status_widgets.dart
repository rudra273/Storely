import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_links.dart';
import '../../l10n/l10n.dart';
import '../../services/app_status_service.dart';
import '../../services/cloud_service.dart';
import '../../theme/app_theme.dart';

bool _inHindi(BuildContext context) {
  final locale = Localizations.localeOf(context);
  return locale.languageCode == 'hi' && locale.scriptCode != 'Latn';
}

Future<void> _openPlayStore(BuildContext context) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(AppLinks.playStore),
      mode: LaunchMode.externalApplication,
    );
  } on Object {
    opened = false;
  }
  if (opened || !context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(context.l10n.updateOpenFailed)));
}

/// Checks the app status when the app opens or comes back, and shows the
/// update message over Home. Sits around the main app.
class AppStatusHost extends StatefulWidget {
  final Widget child;
  final AppStatusService? service;

  const AppStatusHost({super.key, required this.child, this.service});

  @override
  State<AppStatusHost> createState() => _AppStatusHostState();
}

class _AppStatusHostState extends State<AppStatusHost>
    with WidgetsBindingObserver {
  late final AppStatusService _service =
      widget.service ?? AppStatusService.instance;
  late bool _paused = _service.pausesSync;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.addListener(_onStatus);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
    unawaited(_service.refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.removeListener(_onStatus);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_service.refresh());
  }

  void _onStatus() {
    // The update is no longer required: send what waited on this phone.
    if (_paused && !_service.pausesSync) {
      unawaited(CloudService.instance.syncNow(reason: 'Sync allowed again'));
    }
    _paused = _service.pausesSync;
    _ask();
  }

  /// Only over the main app, so it never interrupts a bill being made.
  Future<void> _ask() async {
    if (_shown || !mounted || !_service.shouldAsk) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    _shown = true;
    unawaited(_service.markAsked());
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AppUpdateSheet(service: _service),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// "A new Storely is ready", or "Please update Storely" when syncing waits.
class AppUpdateSheet extends StatelessWidget {
  final AppStatusService service;

  const AppUpdateSheet({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final must = service.update == AppUpdate.must;
    final message = service.status.message(hindi: _inHindi(context));
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: AppOptionIcon(Icons.system_update_outlined),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              must ? l10n.updateMustTitle : l10n.updateAskTitle,
              style: AppText.title.copyWith(color: AppColors.labelOf(context)),
            ),
            if (message.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: AppText.body.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            ],
            if (must) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.updateMustDetail,
                style: AppText.body.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              key: const ValueKey('app-update'),
              onPressed: () => _openPlayStore(context),
              child: Text(l10n.updateAction),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              key: const ValueKey('app-update-later'),
              onPressed: () => Navigator.pop(context),
              child: Text(must ? l10n.updateKeepBilling : l10n.updateLater),
            ),
          ],
        ),
      ),
    );
  }
}

/// Maintenance, "update to sync" and the notice, above everything on Home.
/// Takes no room when there is nothing to say.
class AppStatusNotices extends StatelessWidget {
  final AppStatusService? service;

  const AppStatusNotices({super.key, this.service});

  @override
  Widget build(BuildContext context) {
    final service = this.service ?? AppStatusService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final l10n = context.l10n;
        final notice = service.openNotice(hindi: _inHindi(context));
        final rows = [
          if (service.pausesSync)
            _NoticeRow(
              key: const ValueKey('home-update-row'),
              icon: Icons.system_update_outlined,
              text: l10n.updateSyncPaused,
              action: TextButton(
                onPressed: () => _openPlayStore(context),
                child: Text(l10n.updateAction),
              ),
            ),
          if (service.status.maintenance)
            _NoticeRow(
              key: const ValueKey('home-maintenance'),
              icon: Icons.build_outlined,
              text: l10n.appMaintenance,
            ),
          if (notice.isNotEmpty)
            _NoticeRow(
              key: const ValueKey('home-notice'),
              icon: Icons.campaign_outlined,
              text: notice,
              action: IconButton(
                tooltip: l10n.appNoticeClose,
                onPressed: service.closeNotice,
                icon: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            ),
        ];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: row,
              ),
          ],
        );
      },
    );
  }
}

class _NoticeRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? action;

  const _NoticeRow({
    super.key,
    required this.icon,
    required this.text,
    this.action,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xs,
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.warningOf(context)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: AppText.subheadline.copyWith(
                color: AppColors.labelOf(context),
              ),
            ),
          ),
          ?action,
        ],
      ),
    ),
  );
}
