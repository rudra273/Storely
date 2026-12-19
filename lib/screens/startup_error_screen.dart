import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Shown instead of a blank screen when the app cannot start (usually the
/// local database failing to open or upgrade). Before sign-in, ownership
/// cannot be checked and a raw database could include other people's shops.
class StartupErrorApp extends StatelessWidget {
  final Object error;
  final StackTrace? stackTrace;
  final Future<void> Function() onRetry;

  const StartupErrorApp({
    super.key,
    required this.error,
    required this.onRetry,
    this.stackTrace,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: StorelyTheme.light(),
      darkTheme: StorelyTheme.dark(),
      themeMode: ThemeMode.light,
      home: StartupErrorScreen(
        error: error,
        stackTrace: stackTrace,
        onRetry: onRetry,
      ),
    );
  }
}

class StartupErrorScreen extends StatefulWidget {
  final Object error;
  final StackTrace? stackTrace;
  final Future<void> Function() onRetry;

  const StartupErrorScreen({
    super.key,
    required this.error,
    required this.onRetry,
    this.stackTrace,
  });

  @override
  State<StartupErrorScreen> createState() => _StartupErrorScreenState();
}

class _StartupErrorScreenState extends State<StartupErrorScreen> {
  bool _busy = false;

  String get _details => [
    'Storely could not start.',
    'Error: ${widget.error.runtimeType}',
    if (widget.stackTrace != null)
      widget.stackTrace.toString().split('\n').take(12).join('\n'),
  ].join('\n');

  Future<void> _retry() async {
    setState(() => _busy = true);
    await widget.onRetry();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _details));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Error details copied')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          children: [
            const SizedBox(height: AppSpacing.xxxl),
            const Icon(
              Icons.error_outline_rounded,
              size: 56,
              color: AppColors.error,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Storely could not start',
              textAlign: TextAlign.center,
              style: AppText.title,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Try again. If this continues, copy the error details and contact support. '
              'Keep the app installed and do not clear its data.',
              textAlign: TextAlign.center,
              style: AppText.caption,
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: _busy ? null : _retry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(_busy ? 'Starting…' : 'Try again'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: _copy,
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy error details'),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SelectableText(
                '${widget.error.runtimeType}',
                style: AppText.caption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
