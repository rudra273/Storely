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

class ItemPicker extends StatefulWidget {
  final SpokenItem op;
  final ItemMatcher matcher;
  final List<Product> options;
  final (int, int)? step;
  const ItemPicker({
    super.key,
    required this.op,
    required this.matcher,
    required this.options,
    this.step,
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
                      widget.options.isEmpty ? l.assistNoMatch : l.assistWhich,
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
            ],
          ),
          SliverList.builder(
            itemCount: _shown.length,
            itemBuilder: (context, i) {
              final p = _shown[i];
              return AppSheetOption(
                key: ValueKey('ai-pick-${p.id}'),
                leading: const AppOptionIcon(Icons.inventory_2_outlined),
                title: p.name,
                subtitle: [
                  rupees(p.sellingPrice),
                  if (p.trackStock) l.assistPickStock(p.quantityLabel),
                  if (!op.sameUnit(p))
                    l.assistPickUnit(p.unit?.trim() ?? 'pcs', op.unit),
                ].join(' · '),
                onTap: () => Navigator.pop(context, p),
              );
            },
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: TextButton(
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
