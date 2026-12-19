part of '../products_screen.dart';

/// 40 dp leading tile: the item's initial on a soft tint.
class _ItemInitialTile extends StatelessWidget {
  final String name;

  const _ItemInitialTile({required this.name});

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty
        ? '?'
        : String.fromCharCode(trimmed.runes.first).toUpperCase();
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.avatarTintOf(context, trimmed),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        initial,
        style: AppText.headline.copyWith(
          color: AppColors.labelOf(context),
          fontWeight: FontWeight.w700,
        ),
        textScaler: TextScaler.noScaling,
      ),
    );
  }
}

/// 40 dp check circle shown on rows while selecting.
class _SelectCircle extends StatelessWidget {
  final bool selected;

  const _SelectCircle({required this.selected});

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.accentOf(context);
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? ink : AppColors.surfaceOf(context),
        border: Border.all(
          color: selected ? ink : AppColors.ink300Of(context),
          width: 2,
        ),
      ),
      child: selected
          ? const Icon(
              Icons.check_rounded,
              size: 22,
              color: AppColors.yellow500,
            )
          : null,
    );
  }
}

/// Frame for the Items filter sheets: handle, 24 dp top corners, ink 40 %
/// scrim, a title with Reset, a scrolling body and a sticky "Show N items"
/// button. Follows the keyboard.
Future<T?> _showItemsFilterSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  barrierColor: AppColors.ink900.withValues(alpha: 0.4),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (sheetContext) => Padding(
    padding: EdgeInsets.only(
      bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
    ),
    child: Builder(builder: builder),
  ),
);

class _ItemsFilterSheetBody extends StatelessWidget {
  final String title;
  final VoidCallback? onReset;
  final List<Widget> children;
  final Widget? header;
  final String showLabel;
  final VoidCallback onShow;

  const _ItemsFilterSheetBody({
    required this.title,
    required this.onReset,
    required this.children,
    required this.showLabel,
    required this.onShow,
    this.header,
  });

  @override
  Widget build(BuildContext context) {
    final reset = onReset;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppText.title2.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                ),
                if (reset != null)
                  TextButton(
                    key: const ValueKey('items-sheet-reset'),
                    onPressed: reset,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.labelOf(context),
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(context.l10n.itemsReset),
                  ),
              ],
            ),
          ),
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: header,
            ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              children: children,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              border: Border(
                top: BorderSide(color: AppColors.cardBorderOf(context)),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: FilledButton(
                  key: const ValueKey('items-sheet-show'),
                  onPressed: onShow,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.yellow500,
                    foregroundColor: AppColors.ink900,
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                    textStyle: AppText.headline.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(showLabel, textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small grey section label in a filter sheet.
class _FilterSectionLabel extends StatelessWidget {
  final String text;

  const _FilterSectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 2),
    child: Text(
      text,
      style: AppText.footnote.copyWith(
        color: AppColors.secondaryLabelOf(context),
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Base row for the filter sheets: at least 56 dp, label, optional detail,
/// trailing control.
class _FilterRow extends StatelessWidget {
  final String label;
  final String? detail;
  final Widget trailing;
  final VoidCallback onTap;
  final bool selected;

  const _FilterRow({
    super.key,
    required this.label,
    required this.trailing,
    required this.onTap,
    this.detail,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final extra = detail;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: AppText.body.copyWith(
                      color: AppColors.labelOf(context),
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (extra != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      extra,
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.subheadline.copyWith(
                        color: AppColors.secondaryLabelOf(context),
                        fontFeatures: AppText.tabular,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 12),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 22 dp check box: yellow with an ink tick when on, a line square when off.
class _FilterCheckBox extends StatelessWidget {
  final bool checked;

  const _FilterCheckBox({required this.checked});

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      color: checked ? AppColors.yellow500 : AppColors.surfaceOf(context),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(
        color: checked ? AppColors.yellow500 : AppColors.ink300Of(context),
        width: 1.5,
      ),
    ),
    child: checked
        ? const Icon(Icons.check_rounded, size: 18, color: AppColors.ink900)
        : null,
  );
}

/// 22 dp radio: an ink ring with an ink dot when chosen.
class _FilterRadio extends StatelessWidget {
  final bool selected;

  const _FilterRadio({required this.selected});

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.labelOf(context);
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? ink : AppColors.ink300Of(context),
          width: 2,
        ),
      ),
      child: selected
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(shape: BoxShape.circle, color: ink),
            )
          : null,
    );
  }
}
