import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart' show DatabaseException;

import '../../l10n/l10n.dart';
import '../../services/app_settings_service.dart';

import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';
import '../app_text.dart';
import 'app_art.dart';

/// Centered "nothing here yet" message with an optional primary action.
class AppEmptyState extends StatelessWidget {
  /// The drawing on top; without one, [icon] in a small box.
  final AppArts? art;
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final Key? actionKey;
  final Widget? secondaryAction;

  const AppEmptyState({
    super.key,
    this.art,
    this.icon = Icons.inbox_outlined,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.actionKey,
    this.secondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (art != null)
              AppArt(art!)
            else
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: AppRadius.lgRadius,
                  border: Border.all(color: AppColors.cardBorderOf(context)),
                ),
                child: Icon(
                  icon,
                  size: 26,
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            const SizedBox(height: AppSpacing.md + 2),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.title3.copyWith(color: AppColors.labelOf(context)),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.xs + 2),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                key: actionKey,
                onPressed: onAction,
                icon: Icon(actionIcon ?? Icons.add_rounded, size: 18),
                label: Text(actionLabel!),
              ),
            ],
            if (secondaryAction != null) ...[
              const SizedBox(height: AppSpacing.sm),
              secondaryAction!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Something failed to load: a plain message plus Try again. Technical
/// details are tucked behind "Details" instead of shown raw.
class AppErrorState extends StatelessWidget {
  final String? title;
  final Object? error;
  final VoidCallback? onRetry;

  const AppErrorState({super.key, this.title, this.error, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n =
        Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        lookupAppLocalizations(const Locale('en'));
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: AppColors.dangerOf(context),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title ?? l10n.genericLoadFailed,
              textAlign: TextAlign.center,
              style: AppText.headline.copyWith(
                color: AppColors.labelOf(context),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.tryAgainMessage,
              textAlign: TextAlign.center,
              style: AppText.subheadline.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(l10n.retry),
              ),
            ],
            if (error != null)
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(l10n.details),
                    content: SelectableText('$error'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(l10n.close),
                      ),
                    ],
                  ),
                ),
                child: Text(l10n.details),
              ),
          ],
        ),
      ),
    );
  }
}

/// Subtle placeholder rows shown while a list loads.
class AppSkeletonList extends StatelessWidget {
  final int rows;
  final double rowHeight;

  const AppSkeletonList({super.key, this.rows = 6, this.rowHeight = 68});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.fillOf(context);
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: rows,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, i) => Semantics(
        label: i == 0 ? 'Loading' : null,
        child: Container(
          height: rowHeight,
          decoration: BoxDecoration(
            color: color,
            borderRadius: AppRadius.mdRadius,
          ),
        ),
      ),
    );
  }
}

/// Short user-facing text for an exception. Messages the app wrote are kept;
/// technical ones become a plain sentence in the app's language.
String friendlyError(Object error) {
  final String text;
  switch (error) {
    // Dart's own "No element" and "Too many elements" mean nothing to a shop.
    case StateError(:final message)
        when !const {'No element', 'Too many elements'}.contains(message):
      text = message;
    case RangeError():
      return _technical(error, (l10n) => l10n.errGeneric);
    case ArgumentError(:final message?):
      text = '$message';
    // Parsers set the source; the app's own checks do not.
    case FormatException(:final message, source: null):
      text = message;
    case FileSystemException():
      return _technical(error, (l10n) => l10n.errGeneric);
    case IOException() || TimeoutException() || http.ClientException():
      return _technical(error, (l10n) => l10n.errNetwork);
    case Error() ||
        FormatException() ||
        DatabaseException() ||
        PlatformException() ||
        MissingPluginException():
      return _technical(error, (l10n) => l10n.errGeneric);
    default:
      text = error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
  }
  return text.length > 160 ? '${text.substring(0, 157)}…' : text;
}

String _technical(Object error, String Function(AppLocalizations) message) {
  debugPrint('Shown as a plain message: $error');
  final locale =
      AppSettingsService.instance.locale ??
      WidgetsBinding.instance.platformDispatcher.locale;
  return message(
    lookupAppLocalizations(
      AppLocalizations.delegate.isSupported(locale)
          ? locale
          : const Locale('en'),
    ),
  );
}
