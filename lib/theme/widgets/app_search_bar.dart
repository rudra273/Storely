import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../app_spacing.dart';
import '../app_text.dart';

/// Search bar on the grey canvas (Items, Parties): white with a hairline border that turns
/// ink while typing. 52 dp tall, grows with large text.
class AppSearchBar extends StatefulWidget {
  final TextEditingController controller;
  final String hint;

  /// Shows a scan button at the end when set.
  final VoidCallback? onScan;
  final String? scanTooltip;
  final String clearTooltip;

  /// Keys for tests: the field, the × and the scan button.
  final Key? fieldKey;
  final Key? clearKey;
  final Key? scanKey;

  /// Semantics identifier for UI automation.
  final String? semanticsId;

  const AppSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.clearTooltip,
    this.onScan,
    this.scanTooltip,
    this.fieldKey,
    this.clearKey,
    this.scanKey,
    this.semanticsId,
  });

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    final hasText = widget.controller.text.isNotEmpty;
    final muted = AppColors.secondaryLabelOf(context);
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 150),
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.only(left: AppSpacing.lg, right: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: focused
              ? AppColors.labelOf(context)
              : AppColors.cardBorderOf(context),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 20, color: muted),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              identifier: widget.semanticsId,
              textField: true,
              container: true,
              child: TextField(
                key: widget.fieldKey,
                controller: widget.controller,
                focusNode: _focus,
                textInputAction: TextInputAction.search,
                style: AppText.body.copyWith(color: AppColors.labelOf(context)),
                cursorColor: AppColors.labelOf(context),
                decoration: InputDecoration(
                  isCollapsed: true,
                  hintText: widget.hint,
                  hintStyle: AppText.body.copyWith(
                    color: AppColors.tertiaryLabelOf(context),
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          if (hasText)
            IconButton(
              key: widget.clearKey,
              tooltip: widget.clearTooltip,
              onPressed: widget.controller.clear,
              icon: Icon(Icons.close_rounded, size: 20, color: muted),
            ),
          if (widget.onScan case final scan?)
            IconButton(
              key: widget.scanKey,
              tooltip: widget.scanTooltip,
              onPressed: scan,
              icon: Icon(
                Icons.qr_code_scanner_rounded,
                size: 20,
                color: AppColors.labelOf(context),
              ),
            ),
        ],
      ),
    );
  }
}
