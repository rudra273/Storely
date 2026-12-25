import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/backup_service.dart';
import '../../services/cloud_service.dart';
import '../../theme/app_theme.dart';

/// Back up owned businesses to one file, or restore from one.
/// Pops `true` after a restore (callers should reload everything).
class BackupSheet extends StatefulWidget {
  final Future<void> Function()? assertWorkspace;
  const BackupSheet({super.key, this.assertWorkspace});

  @override
  State<BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends State<BackupSheet> {
  DateTime? _lastBackup;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    BackupService.lastBackupAt().then((value) {
      if (mounted) setState(() => _lastBackup = value);
    });
  }

  Future<void> _backup() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.assertWorkspace?.call();
      await BackupService.shareBackup();
      final last = await BackupService.lastBackupAt();
      if (!mounted) return;
      setState(() => _lastBackup = last);
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = 'Backup failed: ${friendlyError(error)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    try {
      await widget.assertWorkspace?.call();
    } catch (error) {
      if (mounted) setState(() => _message = friendlyError(error));
      return;
    }
    final picked = await FilePicker.pickFiles(
      type: FileType.any,
      withData: true,
    );
    final bytes = picked?.files.single.bytes;
    if (!mounted || bytes == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.assertWorkspace?.call();
      final (info, dbBytes) = await BackupService.readBackup(bytes);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.restore_rounded, size: 32),
          scrollable: true,
          title: const Text('Replace data on this phone?'),
          content: Text(
            '${info.shopName}\n'
            'Backed up ${DateFormat('dd MMM yyyy, hh:mm a').format(info.createdAt)}\n'
            '${info.products} products · ${info.bills} bills · '
            '${info.parties} parties\n\n'
            'This account’s local data will be replaced. Connect to the internet before issuing new bills. '
            'A copy of the current data is kept on the phone first.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirmed != true) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      await widget.assertWorkspace?.call();
      await CloudService.instance.restoreAccountBackup(dbBytes);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on BackupException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'Restore failed: ${friendlyError(error)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = CloudService.instance.state.value;
    final canManage =
        !state.isConfigured ||
        (state.isSignedIn &&
            (state.shopRole == 'owner' || state.needsShopRegistration));
    final last = _lastBackup;
    final stale = last == null || DateTime.now().difference(last).inDays >= 7;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Backup & restore', style: AppText.title),
            const SizedBox(height: AppSpacing.xs),
            Text(
              last == null
                  ? 'No manual backup yet. Unsynced records can be lost with this phone.'
                  : 'Last backup ${DateFormat('dd MMM yyyy, hh:mm a').format(last)}',
              style: AppText.caption.copyWith(
                color: stale ? AppColors.dangerOf(context) : null,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              key: const ValueKey('backup-now'),
              onPressed: _busy || !canManage ? null : _backup,
              icon: const Icon(Icons.backup_outlined),
              label: const Text('Back up now'),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Save an unencrypted copy of your own businesses in a safe place. '
              'Shared businesses where you are staff or admin are excluded.',
              style: AppText.caption,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              key: const ValueKey('restore-backup'),
              onPressed: _busy || !canManage ? null : _restore,
              icon: const Icon(Icons.restore_rounded),
              label: const Text('Restore from a backup file'),
            ),
            if (state.isSignedIn) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                canManage
                    ? 'Only synced records appear on another phone. Restore a file from this account to recover local records.'
                    : 'Only the business owner can back up or restore data.',
                style: AppText.caption,
              ),
            ],
            if (_busy) ...[
              const SizedBox(height: AppSpacing.md),
              const LinearProgressIndicator(minHeight: 2),
            ],
            if (_message != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _message!,
                style: AppText.caption.copyWith(
                  color: AppColors.dangerOf(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
