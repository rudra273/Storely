part of '../products_screen.dart';

/// Categories (Item settings → Lists → Categories): add, rename, set GST
/// and delete. Deleting never deletes items; they move to No category.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _search = TextEditingController();
  List<String> _names = const [];
  Map<String, int> _counts = const {};
  Map<String, CategoryPricingSettings> _pricing = const {};
  bool _categoryGst = false;
  bool _loading = true;

  /// Set when loading failed; the page then offers only to try again.
  Object? _loadError;
  bool _fabExtended = true;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _retry() {
    setState(() => _loading = true);
    return _load();
  }

  Future<void> _load() async {
    final db = DatabaseHelper.instance;
    try {
      final names = await db.getCategories();
      final counts = await db.getCategoryItemCounts();
      final settings = await db.getItemSettings();
      final pricing = <String, CategoryPricingSettings>{};
      for (final name in names) {
        final value = await db.getCategoryPricing(name);
        if (value != null) pricing[name] = value;
      }
      if (!mounted) return;
      names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      setState(() {
        _names = names;
        _loadError = null;
        _counts = counts;
        _pricing = pricing;
        _categoryGst = settings.categoryGst;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error;
      });
    }
  }

  void _snack(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        // An action keeps a snackbar up until tapped; let it time out.
        SnackBar(content: Text(message), persist: false, action: action),
      );
  }

  /// True when [name] is taken by another category (case ignored).
  bool _isTaken(String name, {String? except}) => _names.any(
    (n) =>
        n.toLowerCase() == name.toLowerCase() &&
        n.toLowerCase() != except?.toLowerCase(),
  );

  Future<void> _add() async {
    final result = await _showCategorySheet(
      context,
      title: context.l10n.catAdd,
      pricing: null,
      itemCount: null,
      showGst: _categoryGst,
      isTaken: (name) => _isTaken(name),
    );
    if (result == null || !mounted) return;
    final db = DatabaseHelper.instance;
    try {
      await db.addCategoryOption(result.name);
      if (result.pricing case final pricing?) {
        await db.saveCategoryPricing(pricing.copyWith(name: result.name));
      }
    } catch (error) {
      if (mounted) _snack(context.l10n.isgCouldNotSave(friendlyError(error)));
    }
    await _load();
  }

  Future<void> _edit(String name) async {
    final count = _counts[name] ?? 0;
    final current = _pricing[name] ?? CategoryPricingSettings(name: name);
    final result = await _showCategorySheet(
      context,
      title: context.l10n.catEdit,
      initialName: name,
      pricing: current,
      itemCount: count,
      showGst: _categoryGst,
      isTaken: (value) => _isTaken(value, except: name),
    );
    if (result == null || !mounted) return;
    if (result.delete) return _delete(name, count);
    final db = DatabaseHelper.instance;
    try {
      var savedName = name;
      if (result.name != name) {
        await db.updateCategoryOption(name, result.name);
        savedName = result.name;
      }
      final pricing = result.pricing;
      if (pricing != null && !_sameTax(pricing, current)) {
        final next = pricing.copyWith(name: savedName);
        await db.saveCategoryPricing(next);
        await _load();
        if (!mounted) return;
        if (next.hasTaxDefault) await _offerApplyToItems(savedName, next);
        return;
      }
    } on DuplicateNameException {
      if (mounted) _snack(context.l10n.catDuplicate(result.name));
    } catch (error) {
      if (mounted) _snack(context.l10n.isgCouldNotSave(friendlyError(error)));
    }
    await _load();
  }

  bool _sameTax(CategoryPricingSettings a, CategoryPricingSettings b) =>
      a.taxType == b.taxType &&
      a.gstPercent == b.gstPercent &&
      a.cessPercent == b.cessPercent;

  Future<void> _delete(String name, int count) async {
    final l10n = context.l10n;
    if (count > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.catDeleteTitle(name)),
          content: Text(l10n.catDeleteBody(count)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              key: const ValueKey('category-delete-confirm'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.dangerOf(dialogContext),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.delete),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    final db = DatabaseHelper.instance;
    try {
      final deletion = await db.deleteCategoryOption(name);
      await _load();
      if (!mounted || deletion == null) return;
      _snack(
        l10n.catDeleted(name),
        action: SnackBarAction(
          key: const ValueKey('category-undo'),
          label: l10n.undo,
          onPressed: () async {
            await db.restoreCategory(deletion);
            if (mounted) await _load();
          },
        ),
      );
    } catch (error) {
      if (mounted) _snack(l10n.isgCouldNotSave(friendlyError(error)));
    }
  }

  /// Category GST only fills new items; existing items change only when the
  /// owner says so. Issued bills are never touched.
  Future<void> _offerApplyToItems(
    String category,
    CategoryPricingSettings pricing,
  ) async {
    final db = DatabaseHelper.instance;
    final ids = await db.getProductIdsInCategory(category);
    if (ids.isEmpty || !mounted) return;
    final l10n = context.l10n;
    final tax = _categoryTaxSelection(pricing);
    final apply = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surfaceOf(context),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.catUpdateTitle, style: AppText.title3),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.catUpdateBody(ids.length, tax.label, category),
                style: AppText.body.copyWith(
                  color: AppColors.secondaryLabelOf(sheetContext),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const ValueKey('category-tax-update-items'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.pop(sheetContext, true),
                child: Text(l10n.catUpdateN(ids.length)),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                key: const ValueKey('category-tax-new-only'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.pop(sheetContext, false),
                child: Text(l10n.catNewOnly),
              ),
            ],
          ),
        ),
      ),
    );
    if (apply != true) return;
    final updated = await db.bulkSetProductTax(
      ids,
      taxType: tax.taxType,
      gstPercent: tax.gstPercent,
      cessPercent: tax.cessPercent,
    );
    if (mounted) _snack(l10n.catUpdated(updated, category));
  }

  String? _gstLabel(String name) {
    final pricing = _pricing[name];
    if (!_categoryGst || pricing == null || !pricing.hasTaxDefault) {
      return null;
    }
    final tax = _categoryTaxSelection(pricing);
    return tax.taxType == TaxType.taxable && tax.cessPercent == 0
        ? context.l10n.catGstPill(_formatRate(tax.gstPercent))
        : tax.label;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = _search.text.trim().toLowerCase();
    final visible = [
      for (final name in _names)
        if (query.isEmpty || name.toLowerCase().contains(query)) name,
    ];
    final uncategorised = _counts[''] ?? 0;
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.isgCategories),
            // Space kept while loading so the title doesn't jump.
            Text(
              _loading ? '' : l10n.catCount(_names.length),
              style: AppText.footnote.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
          ],
        ),
      ),
      // No default scale-and-turn when the button appears.
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      floatingActionButton: _canEdit
          ? AppExtendedFab(
              buttonKey: const ValueKey('categories-add'),
              label: l10n.catAdd,
              extended: _fabExtended,
              onPressed: _add,
            )
          : null,
      body: _loading
          ? const AppSkeletonList()
          : _loadError != null
          ? AppErrorState(error: _loadError, onRetry: _retry)
          : NotificationListener<UserScrollNotification>(
              onNotification: (note) {
                if (note.direction == ScrollDirection.idle) return false;
                final extend = note.direction != ScrollDirection.reverse;
                if (extend != _fabExtended) {
                  setState(() => _fabExtended = extend);
                }
                return false;
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  96,
                ),
                children: [
                  if (_names.length > 8) ...[
                    AppSearchBar(
                      controller: _search,
                      hint: l10n.itemsSearchCategories,
                      clearTooltip: l10n.itemsClearCategory,
                      fieldKey: const ValueKey('categories-search'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (_names.isEmpty)
                    const _CategoriesEmpty()
                  else if (visible.isNotEmpty)
                    _GroupCard(
                      children: [
                        for (final name in visible)
                          _CategoryRow(
                            key: ValueKey('category-row-$name'),
                            name: name,
                            count: _counts[name] ?? 0,
                            gst: _gstLabel(name),
                            onTap: _canEdit ? () => _edit(name) : null,
                          ),
                      ],
                    ),
                  if (uncategorised > 0 && query.isEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    _GroupCard(
                      children: [
                        _CategoryRow(
                          key: const ValueKey('category-row-none'),
                          name: l10n.catNoCategory,
                          count: uncategorised,
                          gst: null,
                          onTap: null,
                          muted: true,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

String _formatRate(double rate) =>
    '${rate.toString().replaceFirst(RegExp(r'\.0$'), '')}%';

/// White card on the canvas holding rows split by hairlines.
class _GroupCard extends StatelessWidget {
  final List<Widget> children;

  const _GroupCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.cardBorderOf(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 68,
                color: AppColors.separatorOf(context),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final String name;
  final int count;
  final String? gst;
  final VoidCallback? onTap;
  final bool muted;

  const _CategoryRow({
    super.key,
    required this.name,
    required this.count,
    required this.gst,
    required this.onTap,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppColors.secondaryLabelOf(context);
    final label = gst;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: muted
                      ? AppColors.fillOf(context)
                      : AppColors.avatarTintOf(context, name),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: muted
                    ? Icon(Icons.inbox_outlined, size: 20, color: secondary)
                    : Text(
                        name.characters.first.toUpperCase(),
                        textScaler: TextScaler.noScaling,
                        style: AppText.headline.copyWith(
                          color: AppColors.labelOf(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppText.body.copyWith(
                        color: muted ? secondary : AppColors.labelOf(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          context.l10n.catItems(count),
                          style: AppText.footnote.copyWith(color: secondary),
                        ),
                        if (label != null)
                          StatusPill(
                            label: label,
                            variant: PillVariant.neutral,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(Icons.chevron_right_rounded, color: secondary)
              else
                const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoriesEmpty extends StatelessWidget {
  const _CategoriesEmpty();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        children: [
          Icon(
            Icons.category_outlined,
            size: 40,
            color: AppColors.tertiaryLabelOf(context),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.catEmptyTitle,
            textAlign: TextAlign.center,
            style: AppText.headline.copyWith(color: AppColors.labelOf(context)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.catEmptyBody,
            textAlign: TextAlign.center,
            style: AppText.footnote.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// What the add / edit sheet returns.
typedef _CategorySheetResult = ({
  String name,
  CategoryPricingSettings? pricing,
  bool delete,
});

Future<_CategorySheetResult?> _showCategorySheet(
  BuildContext context, {
  required String title,
  String? initialName,
  required CategoryPricingSettings? pricing,
  required int? itemCount,
  required bool showGst,
  required bool Function(String name) isTaken,
}) {
  return showModalBottomSheet<_CategorySheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surfaceOf(context),
    builder: (_) => _CategorySheet(
      title: title,
      initialName: initialName,
      pricing: pricing,
      itemCount: itemCount,
      showGst: showGst,
      isTaken: isTaken,
    ),
  );
}

/// The GST choice in the sheet: none, a plain rate, or keep a saved
/// exempt / cess setting the chips can't show.
sealed class _GstChoice {
  const _GstChoice();
}

class _GstNone extends _GstChoice {
  const _GstNone();
}

class _GstRate extends _GstChoice {
  final double rate;
  const _GstRate(this.rate);
}

class _GstKeep extends _GstChoice {
  const _GstKeep();
}

class _CategorySheet extends StatefulWidget {
  final String title;
  final String? initialName;
  final CategoryPricingSettings? pricing;

  /// Null when adding.
  final int? itemCount;
  final bool showGst;
  final bool Function(String name) isTaken;

  const _CategorySheet({
    required this.title,
    required this.initialName,
    required this.pricing,
    required this.itemCount,
    required this.showGst,
    required this.isTaken,
  });

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  late final _name = TextEditingController(text: widget.initialName ?? '');
  late final _GstChoice _initial = _initialChoice();
  late _GstChoice _gst = _initial;
  String? _error;

  _GstChoice _initialChoice() {
    final pricing = widget.pricing;
    if (pricing == null || !pricing.hasTaxDefault) return const _GstNone();
    final tax = _categoryTaxSelection(pricing);
    if (tax.taxType == TaxType.taxable &&
        tax.cessPercent == 0 &&
        billEntryGstRates.contains(tax.gstPercent)) {
      return _GstRate(tax.gstPercent);
    }
    return const _GstKeep();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// The pricing to save, or null when nothing about GST should change.
  CategoryPricingSettings? _pricingResult(String name) {
    if (!widget.showGst) return null;
    final base = widget.pricing ?? CategoryPricingSettings(name: name);
    return switch (_gst) {
      _GstKeep() => null,
      _GstNone() =>
        widget.pricing == null
            ? null
            : base.copyWith(
                clearTaxType: true,
                clearGstPercent: true,
                clearCessPercent: true,
              ),
      _GstRate(:final rate) => base.copyWith(
        taxType: TaxType.taxable,
        gstPercent: rate,
        cessPercent: 0,
      ),
    };
  }

  void _save() {
    final name = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final l10n = context.l10n;
    if (name.isEmpty) {
      setState(() => _error = l10n.catNameRequired);
      return;
    }
    if (widget.isTaken(name)) {
      setState(() => _error = l10n.catDuplicate(name));
      return;
    }
    Navigator.pop<_CategorySheetResult>(context, (
      name: name,
      pricing: _pricingResult(name),
      delete: false,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = widget.itemCount;
    final muted = AppColors.secondaryLabelOf(context);
    final saved = widget.pricing;
    final keepLabel = saved == null ? null : _categoryTaxSelection(saved).label;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(widget.title, style: AppText.title3),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    key: const ValueKey('category-name'),
                    controller: _name,
                    autofocus: widget.initialName == null,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l10n.catName,
                      errorText: _error,
                    ),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onSubmitted: (_) => _save(),
                  ),
                  if (widget.showGst) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.catGstNew,
                      style: AppText.subheadline.copyWith(
                        color: AppColors.labelOf(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          key: const ValueKey('category-gst-none'),
                          label: Text(l10n.catGstNone),
                          selected: _gst is _GstNone,
                          onSelected: (_) =>
                              setState(() => _gst = const _GstNone()),
                        ),
                        if (_initial is _GstKeep && keepLabel != null)
                          ChoiceChip(
                            key: const ValueKey('category-gst-keep'),
                            label: Text(keepLabel),
                            selected: _gst is _GstKeep,
                            onSelected: (_) =>
                                setState(() => _gst = const _GstKeep()),
                          ),
                        for (final rate in billEntryGstRates)
                          ChoiceChip(
                            key: ValueKey('category-gst-${_formatRate(rate)}'),
                            label: Text(_formatRate(rate)),
                            selected: switch (_gst) {
                              _GstRate(rate: final r) => r == rate,
                              _ => false,
                            },
                            onSelected: (_) =>
                                setState(() => _gst = _GstRate(rate)),
                          ),
                      ],
                    ),
                  ],
                  if (count != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.catInThis(count),
                      style: AppText.footnote.copyWith(color: muted),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        key: const ValueKey('category-delete'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.dangerOf(context),
                          minimumSize: const Size(48, 48),
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: () =>
                            Navigator.pop<_CategorySheetResult>(context, (
                              name: widget.initialName ?? '',
                              pricing: null,
                              delete: true,
                            )),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: Text(l10n.catDelete),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: FilledButton(
                key: const ValueKey('category-save'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _save,
                child: Text(l10n.save),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
