import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../invoice/invoice_theme_colors.dart';
import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../theme/app_theme.dart';

/// Theme colour: Default (template colours), the preset swatches, and
/// Custom (any hex).
class ThemeColorPicker extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const ThemeColorPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  Future<void> _custom(BuildContext context) async {
    final picked = await showDialog<String>(
      context: context,
      builder: (_) => _CustomColorDialog(initial: value),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isCustom = value != null && InvoiceThemeColors.byHex(value) == null;
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ChoiceChip(
          key: const ValueKey('bill-theme-default'),
          label: Text(l10n.bsColorDefault),
          selected: value == null,
          onSelected: (_) => onChanged(null),
        ),
        for (final preset in InvoiceThemeColors.presets)
          _Swatch(
            key: ValueKey('bill-theme-${preset.id}'),
            color: Color(preset.argb),
            label: preset.name,
            selected: value == preset.hex,
            onTap: () => onChanged(preset.hex),
          ),
        ChoiceChip(
          key: const ValueKey('bill-theme-custom'),
          avatar: isCustom
              ? CircleAvatar(
                  backgroundColor: Color(
                    0xFF000000 | int.parse(value!.substring(1), radix: 16),
                  ),
                )
              : const Icon(Icons.palette_outlined, size: 18),
          label: Text(isCustom ? value! : l10n.bsColorCustom),
          selected: isCustom,
          onSelected: (_) => _custom(context),
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Swatch({
    super.key,
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs + 1),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? AppColors.labelOf(context)
                      : AppColors.separatorOf(context),
                  width: selected ? 2 : 1,
                ),
              ),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// A hex field with a hue slider for picking by eye; pops '#RRGGBB'.
class _CustomColorDialog extends StatefulWidget {
  final String? initial;

  const _CustomColorDialog({required this.initial});

  @override
  State<_CustomColorDialog> createState() => _CustomColorDialogState();
}

class _CustomColorDialogState extends State<_CustomColorDialog> {
  late final TextEditingController _hex = TextEditingController(
    text: (widget.initial ?? '#1F3A5F').substring(1),
  );

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  String? get _clean => BillSettings.cleanThemeColor(_hex.text);

  Color? get _color {
    final hex = _clean;
    return hex == null
        ? null
        : Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
  }

  void _setHue(double hue) {
    // Saturated but dark enough that white and black print stay readable.
    final color = HSVColor.fromAHSV(1, hue, 0.7, 0.6).toColor();
    final rgb = color.toARGB32() & 0xFFFFFF;
    setState(
      () => _hex.text = rgb.toRadixString(16).padLeft(6, '0').toUpperCase(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = _color;
    final hue = color == null ? 0.0 : HSVColor.fromColor(color).hue;
    return AlertDialog(
      title: Text(l10n.bsColorCustomTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color ?? AppColors.softFillOf(context),
                  borderRadius: AppRadius.smRadius,
                  border: Border.all(color: AppColors.separatorOf(context)),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  key: const ValueKey('bill-theme-custom-hex'),
                  controller: _hex,
                  maxLength: 6,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixText: '#',
                    labelText: l10n.bsColorHex,
                    counterText: '',
                    errorText: _hex.text.isNotEmpty && color == null
                        ? l10n.bsColorHexProblem
                        : null,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Slider(
            value: hue.clamp(0, 360),
            max: 360,
            onChanged: _setHue,
            label: l10n.bsColorHue,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: color == null
              ? null
              : () => Navigator.pop(context, _clean),
          child: Text(l10n.bsColorUse),
        ),
      ],
    );
  }
}
