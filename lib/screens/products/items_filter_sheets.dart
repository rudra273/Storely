part of '../products_screen.dart';

/// Category sheet: check rows with item counts (search past 8 categories),
/// Reset, and "Show N items". Pops the chosen set, or null when dismissed.
class _CategoryFilterSheet extends StatefulWidget {
  final List<String> categories;
  final Map<String, int> itemCounts;
  final Set<String> initial;
  final int Function(Set<String> categories) countFor;

  const _CategoryFilterSheet({
    required this.categories,
    required this.itemCounts,
    required this.initial,
    required this.countFor,
  });

  @override
  State<_CategoryFilterSheet> createState() => _CategoryFilterSheetState();
}

class _CategoryFilterSheetState extends State<_CategoryFilterSheet> {
  late final Set<String> _chosen = {...widget.initial};
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = _search.text.trim().toLowerCase();
    final shown = widget.categories
        .where((c) => query.isEmpty || c.toLowerCase().contains(query))
        .toList();
    return _ItemsFilterSheetBody(
      title: l10n.itemsCategoryTitle,
      onReset: _chosen.isEmpty ? null : () => setState(_chosen.clear),
      showLabel: l10n.itemsShowCount(widget.countFor(_chosen)),
      onShow: () => Navigator.of(context).pop(_chosen),
      header: widget.categories.length > 8
          ? _SheetSearchField(
              controller: _search,
              hint: l10n.itemsSearchCategories,
            )
          : null,
      children: [
        if (widget.categories.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              l10n.itemsNoCategories,
              style: AppText.subheadline.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
          ),
        for (final category in shown)
          _FilterRow(
            key: ValueKey('items-category-$category'),
            label: category,
            detail: '${widget.itemCounts[category] ?? 0}',
            selected: _chosen.contains(category),
            trailing: _FilterCheckBox(checked: _chosen.contains(category)),
            onTap: () => setState(() {
              if (!_chosen.remove(category)) _chosen.add(category);
            }),
          ),
      ],
    );
  }
}

/// What the Filter & sort sheet hands back.
typedef _ProductFilterChoice = ({
  Set<String> suppliers,
  DateTime? purchaseDate,
  Set<int> purchaseDateIds,
  String? type,
  _ProductSortMode sort,
});

/// Filter & sort sheet: Type, Supplier, Purchase date and Sort by, with
/// Reset and "Show N items". Pops the choice, or null when dismissed.
class _ProductFilterSheet extends StatefulWidget {
  final List<String> suppliers;
  final _ProductFilterChoice initial;
  final int Function(_ProductFilterChoice choice) countFor;

  const _ProductFilterSheet({
    required this.suppliers,
    required this.initial,
    required this.countFor,
  });

  @override
  State<_ProductFilterSheet> createState() => _ProductFilterSheetState();
}

class _ProductFilterSheetState extends State<_ProductFilterSheet> {
  late Set<String> _suppliers = {...widget.initial.suppliers};
  late DateTime? _date = widget.initial.purchaseDate;
  late Set<int> _dateIds = widget.initial.purchaseDateIds;
  late String? _type = widget.initial.type;
  late _ProductSortMode _sort = widget.initial.sort;

  _ProductFilterChoice get _choice => (
    suppliers: _suppliers,
    purchaseDate: _date,
    purchaseDateIds: _dateIds,
    type: _type,
    sort: _sort,
  );

  bool get _isDefault =>
      _suppliers.isEmpty &&
      _date == null &&
      _type == null &&
      _sort == _ProductSortMode.lastAdded;

  Future<void> _pickSuppliers() async {
    final picked = await _showItemsFilterSheet<Set<String>>(
      context,
      builder: (_) => _SupplierPickerSheet(
        suppliers: widget.suppliers,
        initial: _suppliers,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _suppliers = picked);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    final ids = await DatabaseHelper.instance.getProductIdsPurchasedOn(picked);
    if (!mounted) return;
    setState(() {
      _date = picked;
      _dateIds = ids;
    });
  }

  String _sortLabel(AppLocalizations l10n, _ProductSortMode mode) =>
      switch (mode) {
        _ProductSortMode.lastAdded => l10n.itemsSortLastAdded,
        _ProductSortMode.firstAdded => l10n.itemsSortFirstAdded,
        _ProductSortMode.nameAsc => l10n.itemsSortAZ,
        _ProductSortMode.nameDesc => l10n.itemsSortZA,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = _date;
    return _ItemsFilterSheetBody(
      title: l10n.itemsFilterTitle,
      onReset: _isDefault
          ? null
          : () => setState(() {
              _suppliers = {};
              _date = null;
              _dateIds = {};
              _type = null;
              _sort = _ProductSortMode.lastAdded;
            }),
      showLabel: l10n.itemsShowCount(widget.countFor(_choice)),
      onShow: () => Navigator.of(context).pop(_choice),
      children: [
        _FilterSectionLabel(l10n.itemsSectionType),
        for (final (value, label) in [
          (null, l10n.itemsTypeAll),
          (ItemType.product, l10n.itemsTypeProducts),
          (ItemType.service, l10n.itemsTypeServices),
        ])
          _FilterRow(
            key: ValueKey('item-filter-type-${value ?? 'all'}'),
            label: label,
            selected: _type == value,
            trailing: _FilterRadio(selected: _type == value),
            onTap: () => setState(() => _type = value),
          ),
        _FilterSectionLabel(l10n.itemsSectionSupplier),
        _FilterRow(
          key: const ValueKey('item-filter-supplier'),
          label: switch (_suppliers.length) {
            0 => l10n.itemsSupplierAny,
            1 => _suppliers.first,
            final n => l10n.itemsSupplierCount(n),
          },
          selected: _suppliers.isNotEmpty,
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: AppColors.tertiaryLabelOf(context),
          ),
          onTap: _pickSuppliers,
        ),
        _FilterSectionLabel(l10n.itemsSectionPurchaseDate),
        _FilterRow(
          key: const ValueKey('item-filter-date'),
          label: date == null ? l10n.itemsDateAny : _formatFullDate(date),
          selected: date != null,
          trailing: date == null
              ? Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.tertiaryLabelOf(context),
                )
              : IconButton(
                  key: const ValueKey('item-filter-date-clear'),
                  tooltip: l10n.itemsReset,
                  onPressed: () => setState(() {
                    _date = null;
                    _dateIds = {};
                  }),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
          onTap: _pickDate,
        ),
        _FilterSectionLabel(l10n.itemsSectionSort),
        for (final mode in _ProductSortMode.values)
          _FilterRow(
            key: ValueKey('item-filter-sort-${mode.name}'),
            label: _sortLabel(l10n, mode),
            selected: _sort == mode,
            trailing: _FilterRadio(selected: _sort == mode),
            onTap: () => setState(() => _sort = mode),
          ),
      ],
    );
  }
}

/// Supplier picker opened from the Filter & sort sheet: check rows.
class _SupplierPickerSheet extends StatefulWidget {
  final List<String> suppliers;
  final Set<String> initial;

  const _SupplierPickerSheet({required this.suppliers, required this.initial});

  @override
  State<_SupplierPickerSheet> createState() => _SupplierPickerSheetState();
}

class _SupplierPickerSheetState extends State<_SupplierPickerSheet> {
  late final Set<String> _chosen = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _ItemsFilterSheetBody(
      title: l10n.itemsSectionSupplier,
      onReset: _chosen.isEmpty ? null : () => setState(_chosen.clear),
      showLabel: MaterialLocalizations.of(context).okButtonLabel,
      onShow: () => Navigator.of(context).pop(_chosen),
      children: [
        if (widget.suppliers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              l10n.itemsNoSuppliers,
              style: AppText.subheadline.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
          ),
        for (final supplier in widget.suppliers)
          _FilterRow(
            key: ValueKey('items-supplier-$supplier'),
            label: supplier,
            selected: _chosen.contains(supplier),
            trailing: _FilterCheckBox(checked: _chosen.contains(supplier)),
            onTap: () => setState(() {
              if (!_chosen.remove(supplier)) _chosen.add(supplier);
            }),
          ),
      ],
    );
  }
}

/// Soft search field at the top of a long sheet list.
class _SheetSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;

  const _SheetSearchField({required this.controller, required this.hint});

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('items-sheet-search'),
    controller: controller,
    textInputAction: TextInputAction.search,
    style: AppText.body.copyWith(color: AppColors.labelOf(context)),
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: const Icon(Icons.search_rounded, size: 20),
      filled: true,
      fillColor: AppColors.fillOf(context),
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.cardBorderOf(context)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.cardBorderOf(context)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.labelOf(context)),
      ),
    ),
  );
}
