part of '../parties_screen.dart';

/// A customer's own item prices. Billing this customer uses them in place
/// of the items' normal selling prices.
class PartyItemPricesScreen extends StatefulWidget {
  final Party party;

  const PartyItemPricesScreen({super.key, required this.party});

  @override
  State<PartyItemPricesScreen> createState() => _PartyItemPricesScreenState();
}

class _PartyItemPricesScreenState extends State<PartyItemPricesScreen> {
  List<PartyItemPrice> _prices = const [];
  bool _loading = true;
  Object? _loadError;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prices = await DatabaseHelper.instance.getPartyItemPrices(
        widget.party.id!,
      );
      if (!mounted) return;
      setState(() {
        _prices = prices;
        _loadError = null;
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

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _retry() {
    setState(() => _loading = true);
    return _load();
  }

  Future<void> _remove(PartyItemPrice item) async {
    final sure = await confirmLoss(
      context,
      title: context.l10n.askPriceTitle,
      body: context.l10n.askPriceBody(widget.party.name, item.productName),
      action: context.l10n.askPriceAction,
    );
    if (sure && mounted) await _set(item.productId, null);
  }

  Future<void> _set(int productId, double? price) async {
    try {
      await DatabaseHelper.instance.setPartyItemPrice(
        widget.party.id!,
        productId,
        price,
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showSnack(
        error is ArgumentError ? '${error.message}' : friendlyError(error),
      );
    }
  }

  Future<void> _add() async {
    final products = await DatabaseHelper.instance.getAllProducts();
    if (!mounted) return;
    final priced = {for (final p in _prices) p.productId};
    final choices = products
        .where((p) => p.id != null && !priced.contains(p.id))
        .toList();
    if (choices.isEmpty) {
      _showSnack(
        products.isEmpty ? 'Add items first' : 'Every item has a price here',
      );
      return;
    }
    final product = await showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ItemPickerSheet(products: choices),
    );
    if (product == null || !mounted) return;
    await _edit(
      PartyItemPrice(
        productId: product.id!,
        productName: product.name,
        price: product.sellingPrice,
        regularPrice: product.sellingPrice,
      ),
    );
  }

  Future<void> _edit(PartyItemPrice item) async {
    final price = await showDialog<double>(
      context: context,
      builder: (_) => _ItemPriceDialog(item: item),
    );
    if (price == null || !mounted) return;
    await _set(item.productId, price);
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    return Scaffold(
      backgroundColor: AppColors.surfaceOf(context),
      appBar: AppBar(title: Text('Prices for ${widget.party.name}')),
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      floatingActionButton: _canEdit && _loadError == null
          ? FloatingActionButton.extended(
              key: const ValueKey('party-item-price-add'),
              onPressed: _add,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add item price'),
            )
          : null,
      body: _loading
          ? const AppSkeletonList()
          : _loadError != null
          ? AppErrorState(error: _loadError, onRetry: _retry)
          : _prices.isEmpty
          ? AppEmptyState(
              icon: Icons.price_change_outlined,
              title: 'No special prices yet',
              message:
                  'Add the items this customer gets at their own price. '
                  'Bills for them use it automatically.',
            )
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: _prices.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final item = _prices[index];
                return ListTile(
                  key: ValueKey('party-item-price-${item.productId}'),
                  contentPadding: const EdgeInsets.only(left: AppSpacing.lg),
                  title: Text(item.productName, style: AppText.body),
                  subtitle: Text(
                    'Normal price ${rupees(item.regularPrice)}',
                    style: AppText.caption.copyWith(color: muted),
                  ),
                  onTap: _canEdit ? () => _edit(item) : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        rupees(item.price),
                        style: AppText.subtitle.copyWith(
                          color: AppColors.tintOf(context),
                        ),
                      ),
                      if (_canEdit)
                        IconButton(
                          tooltip: 'Remove price',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => _remove(item),
                        )
                      else
                        const SizedBox(width: AppSpacing.lg),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

/// Picks one item, with a search box.
class _ItemPickerSheet extends StatefulWidget {
  final List<Product> products;

  const _ItemPickerSheet({required this.products});

  @override
  State<_ItemPickerSheet> createState() => _ItemPickerSheetState();
}

class _ItemPickerSheetState extends State<_ItemPickerSheet> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final matches = [
      for (final product in widget.products)
        if (query.isEmpty || product.name.toLowerCase().contains(query))
          product,
    ];
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: TextField(
              key: const ValueKey('party-item-price-search'),
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'Search items',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: ListView.builder(
              itemCount: matches.length,
              itemBuilder: (_, index) {
                final product = matches[index];
                return ListTile(
                  key: ValueKey('party-item-pick-${product.id}'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  title: Text(product.name, style: AppText.body),
                  trailing: Text(rupees(product.sellingPrice)),
                  onTap: () => Navigator.pop(context, product),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemPriceDialog extends StatefulWidget {
  final PartyItemPrice item;

  const _ItemPriceDialog({required this.item});

  @override
  State<_ItemPriceDialog> createState() => _ItemPriceDialogState();
}

class _ItemPriceDialogState extends State<_ItemPriceDialog> {
  late final _controller = TextEditingController(
    text: _PartyFormScreenState._money(widget.item.price),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final price = double.tryParse(_controller.text.trim());
    if (price == null || price < 0) {
      setState(() => _error = 'Enter a valid price');
      return;
    }
    Navigator.pop(context, price);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item.productName),
      content: TextField(
        key: const ValueKey('party-item-price-value'),
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
        ],
        decoration: InputDecoration(
          labelText: 'Price for this customer',
          prefixText: '₹ ',
          helperText: 'Normal price ${rupees(widget.item.regularPrice)}',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('party-item-price-save'),
          onPressed: _submit,
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}
