import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../models/product.dart';
import '../../services/ai/ai_speaker.dart';
import '../../services/ai/ai_messages.dart';
import '../../services/ai/item_match.dart';
import '../../theme/app_theme.dart';
import '../../utils/money.dart';

String _amount(double n) =>
    n == n.roundToDouble() ? n.toStringAsFixed(0) : '$n';

/// Asks which item the merchant meant, one popup per item. Closing a popup
/// skips that item. Only a tap ever picks one.
Future<Map<SpokenItem, Product>> chooseItems(
  BuildContext context,
  ItemMatcher matcher,
  List<SpokenItem> ask,
) async {
  final picked = <SpokenItem, Product>{};
  // Forget the text field first, or closing the popup reopens the keyboard.
  FocusManager.instance.primaryFocus?.unfocus();
  for (final (i, op) in ask.indexed) {
    if (!context.mounted) break;
    final match = matcher.find(op);
    final product = await showDialog<Product>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surfaceOf(context),
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlRadius),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ItemPicker(
            op: op,
            matcher: matcher,
            options: match.options,
            step: ask.length > 1 ? (i + 1, ask.length) : null,
          ),
        ),
      ),
    );
    if (product != null) picked[op] = product;
  }
  return picked;
}

/// Asks which item was said on New Bill: a tall sheet with [avatar] at the top,
/// so the merchant sees that it still listens. Null when it is closed.
Future<Product?> chooseSpokenItem(
  BuildContext context,
  ItemMatcher matcher,
  SpokenItem op, {
  Widget? avatar,
  ValueChanged<String>? onCreate,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<Product>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceOf(context),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .82,
        ),
        child: ItemPicker(
          op: op,
          matcher: matcher,
          options: matcher.find(op).options,
          sheet: true,
          avatar: avatar,
          onCreate: onCreate,
        ),
      ),
    ),
  );
}

class ItemPicker extends StatefulWidget {
  final SpokenItem op;
  final ItemMatcher matcher;
  final List<Product> options;
  final (int, int)? step;

  /// In the sheet of New Bill a × closes it; the popup has Skip.
  final bool sheet;
  final Widget? avatar;

  /// Makes a new item with this name, when nothing in the shop fits. Closes the
  /// sheet first.
  final ValueChanged<String>? onCreate;
  const ItemPicker({
    super.key,
    required this.op,
    required this.matcher,
    required this.options,
    this.step,
    this.sheet = false,
    this.avatar,
    this.onCreate,
  });

  @override
  State<ItemPicker> createState() => _ItemPickerState();
}

class _ItemPickerState extends State<ItemPicker> {
  final _search = TextEditingController();
  late List<Product> _shown = widget.options;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _search.addListener(_find);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _find() {
    final query = _search.text.trim();
    if (query == _query) return;
    setState(() {
      _query = query;
      _shown = query.isEmpty ? widget.options : widget.matcher.search(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final op = widget.op;
    final muted = AppColors.secondaryLabelOf(context);
    final unit = op.unit == 'catalog' ? '' : ' ${op.unit}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: CustomScrollView(
        shrinkWrap: true,
        slivers: [
          SliverList.list(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.options.isEmpty
                          ? l.assistNoMatch
                          : widget.sheet
                          ? l.billerWhich(op.mention)
                          : l.assistWhich,
                      style: AppText.title3.copyWith(
                        color: AppColors.labelOf(context),
                      ),
                    ),
                  ),
                  if (widget.step case (final n, final total))
                    Text(
                      l.assistPickStep(n, total),
                      style: AppText.footnote.copyWith(color: muted),
                    ),
                  ?widget.avatar,
                  if (widget.sheet)
                    IconButton(
                      key: const ValueKey('ai-pick-close'),
                      tooltip: l.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '“${op.mention}” · ${_amount(op.quantity)}$unit',
                style: AppText.body.copyWith(color: muted),
              ),
              const SizedBox(height: AppSpacing.md),
              AppSearchBar(
                controller: _search,
                hint: l.assistPickSearch,
                clearTooltip: l.clear,
                fieldKey: const ValueKey('ai-pick-search'),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Text(
                    l.assistPickEmpty,
                    style: AppText.body.copyWith(color: muted),
                  ),
                ),
              if (widget.onCreate case final create? when _shown.isEmpty)
                OutlinedButton.icon(
                  key: const ValueKey('ai-pick-create'),
                  onPressed: () {
                    Navigator.pop(context);
                    create(_query.isEmpty ? op.mention : _query);
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.billerNewItem),
                ),
            ],
          ),
          SliverList.builder(
            itemCount: _shown.length,
            itemBuilder: (context, i) {
              final p = _shown[i];
              return _Choice(
                key: ValueKey('ai-pick-${p.id}'),
                product: p,
                op: op,
                onTap: () => Navigator.pop(context, p),
              );
            },
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: widget.sheet
                  ? null
                  : TextButton(
                      key: const ValueKey('ai-pick-skip'),
                      onPressed: () => Navigator.pop(context),
                      child: Text(l.assistSkip),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One item to choose: name and stock, with the price at the end.
class _Choice extends StatelessWidget {
  final Product product;
  final SpokenItem op;
  final VoidCallback onTap;
  const _Choice({
    super.key,
    required this.product,
    required this.op,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = product;
    final large = AppText.isLarge(context);
    final unit = p.unit?.trim() ?? 'pcs';
    final muted = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    final warning = AppText.subheadline.copyWith(
      color: AppColors.warningOf(context),
      fontWeight: FontWeight.w500,
    );
    final price = Column(
      crossAxisAlignment: large
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          rupees(p.sellingPrice),
          style: AppText.title3.copyWith(
            color: AppColors.labelOf(context),
            fontFeatures: AppText.tabular,
          ),
        ),
        if (unit.isNotEmpty) Text(l.billerPerUnit(unit), style: muted),
      ],
    );
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.separatorOf(context)),
          ),
        ),
        child: Row(
          children: [
            const AppOptionIcon(Icons.inventory_2_outlined),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: AppText.headline.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                  if (p.trackStock)
                    p.quantity > 0
                        ? Text(l.assistPickStock(p.quantityLabel), style: muted)
                        : Text(l.billerNoStock, style: warning),
                  if (!op.sameUnit(p))
                    Text(l.assistPickUnit(unit, op.unit), style: warning),
                  if (large) price,
                ],
              ),
            ),
            if (!large) ...[const SizedBox(width: AppSpacing.md), price],
          ],
        ),
      ),
    );
  }
}

/// Reads one chat reply aloud, or stops it.
class AiListenButton extends StatelessWidget {
  final String id, text, language;
  const AiListenButton({
    super.key,
    required this.id,
    required this.text,
    required this.language,
  });

  Future<void> _tap(BuildContext context, bool reading) async {
    final speaker = AiSpeaker.instance;
    if (reading) return speaker.stop();
    final missing = context.l10n.assistSpeakerMissing;
    final messenger = ScaffoldMessenger.of(context);
    if (await speaker.read(id, text, language: language)) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(missing)));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: AiSpeaker.instance.reading,
    builder: (context, current, _) {
      final reading = current == id;
      return IconButton(
        key: ValueKey('ai-listen-$id'),
        tooltip: reading
            ? context.l10n.assistListenStop
            : context.l10n.assistListen,
        onPressed: () => _tap(context, reading),
        icon: Icon(
          reading ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
          size: 21,
        ),
      );
    },
  );
}
