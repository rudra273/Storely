part of '../products_screen.dart';

/// What was chosen on the supplier page: a supplier, [add] to make a new one
/// (named [name] when one was typed), or neither for no supplier.
typedef SupplierChoice = ({String? name, bool add});

/// Who the goods came from, with what the shop already owes each of them.
class PurchaseSupplierPicker extends StatefulWidget {
  final List<String> suppliers;
  final String? selected;

  /// Rupees owed, by lower-case supplier name.
  final Map<String, double> dues;
  const PurchaseSupplierPicker({
    super.key,
    required this.suppliers,
    required this.selected,
    required this.dues,
  });

  @override
  State<PurchaseSupplierPicker> createState() => _PurchaseSupplierPickerState();
}

class _PurchaseSupplierPickerState extends State<PurchaseSupplierPicker> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _choose(String? name, {bool add = false}) =>
      Navigator.pop<SupplierChoice>(context, (name: name, add: add));

  @override
  Widget build(BuildContext context) {
    final typed = _normaliseOptionName(_search.text);
    final query = typed?.toLowerCase() ?? '';
    final names = [
      for (final name in widget.suppliers)
        if (name.toLowerCase().contains(query)) name,
    ];
    final exists = widget.suppliers.any((n) => n.toLowerCase() == query);
    final addLabel = typed == null || exists
        ? context.l10n.npAddNewSupplier
        : context.l10n.npAddNamed(typed);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.npWhoFrom)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: AppSearchBar(
              controller: _search,
              hint: context.l10n.npSearchSuppliers,
              clearTooltip: context.l10n.purClearSearch,
            ),
          ),
          Expanded(
            child: ListView.builder(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              itemCount: names.length + 2,
              itemBuilder: (_, index) {
                if (index == 0) {
                  return CompactListRow(
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.brandGoldOf(context),
                      child: const Icon(
                        Icons.add_rounded,
                        color: AppColors.onBrandGold,
                      ),
                    ),
                    title: addLabel,
                    onTap: () => _choose(exists ? null : typed, add: true),
                  );
                }
                if (index == names.length + 1) {
                  return query.isEmpty
                      ? CompactListRow(
                          leading: const SupplierAvatar(name: null),
                          title: context.l10n.purNoSupplier,
                          subtitle: context.l10n.npCashPurchase,
                          trailing: widget.selected == null
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () => _choose(null),
                        )
                      : const SizedBox.shrink();
                }
                final name = names[index - 1];
                final due = widget.dues[name.toLowerCase()] ?? 0;
                return CompactListRow(
                  leading: SupplierAvatar(name: name),
                  title: name,
                  subtitle: due > 0.005
                      ? context.l10n.purYouOwe(rupees(due))
                      : null,
                  trailing: widget.selected == name
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => _choose(name),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
