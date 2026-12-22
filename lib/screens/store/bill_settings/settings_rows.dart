import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';

/// Small upper-case section title, as on Item settings.
class BillSettingsHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const BillSettingsHeader(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xxl,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: AppText.caption.copyWith(
              color: muted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: AppText.caption.copyWith(color: muted)),
          ],
        ],
      ),
    );
  }
}

/// One show/hide switch.
class BillSettingsSwitch extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const BillSettingsSwitch({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      title: Text(title, style: AppText.body),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: AppText.caption.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// A text field or control inset to line up with the switches.
class BillSettingsField extends StatelessWidget {
  final Widget child;

  const BillSettingsField({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: child,
    );
  }
}

/// An image on the invoice (logo, signature): show switch plus
/// choose / remove.
class BillSettingsAssetRow extends StatelessWidget {
  final String title;
  final bool hasAsset;
  final bool enabled;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const BillSettingsAssetRow({
    super.key,
    required this.title,
    required this.hasAsset,
    required this.enabled,
    required this.onToggle,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      children: [
        BillSettingsSwitch(
          title: title,
          subtitle: hasAsset ? l10n.bsImageAdded : l10n.bsImageNone,
          value: enabled,
          onChanged: onToggle,
        ),
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.sm,
            right: AppSpacing.sm,
          ),
          child: Row(
            children: [
              TextButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: Text(hasAsset ? l10n.bsImageChange : l10n.bsImageChoose),
              ),
              if (hasAsset)
                TextButton.icon(
                  onPressed: onClear,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.secondaryLabelOf(context),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(l10n.bsImageRemove),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A labelled row of choice chips (copies, paper size...).
class BillSettingsChoices<T> extends StatelessWidget {
  final String label;
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String keyPrefix;

  const BillSettingsChoices({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.keyPrefix,
  });

  @override
  Widget build(BuildContext context) {
    return BillSettingsField(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppText.caption.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final option in options)
                ChoiceChip(
                  key: ValueKey('$keyPrefix-${option.$1}'),
                  label: Text(option.$2),
                  selected: option.$1 == selected,
                  onSelected: (_) => onSelected(option.$1),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
