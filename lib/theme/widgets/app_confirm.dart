import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../app_theme.dart';

/// Asks before something is lost for good. True only when the person agrees.
Future<bool> confirmLoss(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  String? keep,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(body),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(keep ?? context.l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('confirm-loss'),
            onPressed: () => Navigator.pop(dialog, true),
            style: StorelyTheme.destructiveButton(dialog),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
