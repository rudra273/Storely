part of '../products_screen.dart';

/// Search bar on the grey canvas: white with a hairline border that turns
/// ink while typing. 52 dp tall, grows with large text.
class _ItemsSearchBar extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final VoidCallback onScan;

  const _ItemsSearchBar({
    required this.controller,
    required this.hint,
    required this.onScan,
  });

  @override
  State<_ItemsSearchBar> createState() => _ItemsSearchBarState();
}

class _ItemsSearchBarState extends State<_ItemsSearchBar> {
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
            child: TestKeys.tag(
              TestKeys.productSearchField,
              TextField(
                key: const ValueKey('items-search'),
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
              textField: true,
            ),
          ),
          if (hasText)
            IconButton(
              key: const ValueKey('items-search-clear'),
              tooltip: context.l10n.clearSearch,
              onPressed: widget.controller.clear,
              icon: Icon(Icons.close_rounded, size: 20, color: muted),
            ),
          IconButton(
            key: const ValueKey('items-search-scan'),
            tooltip: context.l10n.itemsScanBarcode,
            onPressed: widget.onScan,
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

/// Filter chip (design `.chip`): 36 dp visual inside a 48 dp touch area,
/// white with a hairline at rest, ink with white text when on. Quick filters
/// show a check; [onClear] swaps the caret for a × with its own 48 dp area;
/// [badge] shows a yellow count circle.
class _ItemsChip extends StatelessWidget {
  final String label;
  final int? count;
  final int? badge;
  final bool selected;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final String? clearTooltip;

  const _ItemsChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.badge,
    this.icon,
    this.trailingIcon,
    this.onClear,
    this.clearTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? AppColors.onAccentOf(context)
        : AppColors.labelOf(context);
    final countColor = fg.withValues(alpha: selected ? 0.8 : 0.6);
    final leadIcon =
        icon ??
        (selected && onClear == null && badge == null
            ? Icons.check_rounded
            : null);
    final clear = onClear;
    final main = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leadIcon != null) ...[
          Icon(leadIcon, size: 16, color: fg),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.subheadline.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 6),
          Text(
            '$count',
            style: AppText.subheadline.copyWith(
              color: countColor,
              fontWeight: FontWeight.w500,
              fontFeatures: AppText.tabular,
            ),
          ),
        ],
        if (badge != null) ...[
          const SizedBox(width: 6),
          Container(
            constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.yellow500,
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            child: Text(
              '$badge',
              style: AppText.caption.copyWith(
                color: AppColors.ink900,
                fontWeight: FontWeight.w700,
                fontFeatures: AppText.tabular,
              ),
            ),
          ),
        ],
        if (trailingIcon != null && clear == null) ...[
          const SizedBox(width: 4),
          Icon(trailingIcon, size: 18, color: fg),
        ],
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      child: CustomPaint(
        painter: _ChipBoxPainter(
          fill: selected
              ? AppColors.accentOf(context)
              : AppColors.surfaceOf(context),
          border: selected
              ? AppColors.accentOf(context)
              : AppColors.cardBorderOf(context),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      14,
                      12,
                      clear == null ? 14 : 2,
                      12,
                    ),
                    child: Center(widthFactor: 1, child: main),
                  ),
                ),
              ),
            ),
            if (clear != null)
              Tooltip(
                message: clearTooltip ?? '',
                child: InkResponse(
                  onTap: clear,
                  radius: 20,
                  child: SizedBox(
                    width: 36,
                    height: 48,
                    child: Icon(Icons.close_rounded, size: 16, color: fg),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Paints the chip's 36 dp box centred in its 48 dp touch area.
class _ChipBoxPainter extends CustomPainter {
  final Color fill;
  final Color border;

  const _ChipBoxPainter({required this.fill, required this.border});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 6.5, size.width - 1, size.height - 13),
      const Radius.circular(10),
    );
    canvas.drawRRect(rect, Paint()..color = fill);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ChipBoxPainter old) =>
      old.fill != fill || old.border != border;
}

/// 1 × 20 dp line between the quick filters and the sheet openers.
class _ChipDivider extends StatelessWidget {
  const _ChipDivider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 20,
    margin: const EdgeInsets.symmetric(horizontal: 4),
    color: AppColors.cardBorderOf(context),
  );
}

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

/// Extended yellow "Add item" button that shrinks to its icon while the list
/// scrolls down.
class _AddItemFab extends StatelessWidget {
  final bool extended;
  final VoidCallback onPressed;

  const _AddItemFab({required this.extended, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.itemsAddItem;
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);
    return TestKeys.tag(
      TestKeys.addProductBtn,
      Tooltip(
        message: label,
        child: Material(
          key: const ValueKey('items-add-item'),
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
                      const Icon(
                        Icons.add_rounded,
                        size: 24,
                        color: AppColors.ink900,
                      ),
                      if (extended) ...[
                        const SizedBox(width: 8),
                        Text(
                          label,
                          style: AppText.headline.copyWith(
                            color: AppColors.ink900,
                            fontWeight: FontWeight.w700,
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
      label: label,
      button: true,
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
