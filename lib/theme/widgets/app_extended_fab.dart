import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../app_text.dart';

/// Extended yellow add button ("Add item", "Add customer") that shrinks to
/// its icon while the list scrolls down.
class AppExtendedFab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool extended;
  final VoidCallback onPressed;

  /// Key on the button, and a semantics identifier for UI automation.
  final Key? buttonKey;
  final String? semanticsId;

  const AppExtendedFab({
    super.key,
    required this.label,
    required this.extended,
    required this.onPressed,
    this.icon = Icons.add_rounded,
    this.buttonKey,
    this.semanticsId,
  });

  @override
  Widget build(BuildContext context) {
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);
    return Semantics(
      identifier: semanticsId,
      label: label,
      button: true,
      container: true,
      child: Tooltip(
        message: label,
        child: Material(
          key: buttonKey,
          color: AppColors.yellow500,
          elevation: 3,
          shadowColor: const Color(0x66785A00),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56, minWidth: 56),
              child: AnimatedSize(
                duration: motion,
                curve: const Cubic(0.2, 0, 0, 1),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: extended ? 18 : 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 24, color: AppColors.ink900),
                      if (extended) ...[
                        const SizedBox(width: 8),
                        // Wraps to two lines at large text, never overflows.
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.headline.copyWith(
                                color: AppColors.ink900,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
