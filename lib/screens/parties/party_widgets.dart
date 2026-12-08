part of '../parties_screen.dart';

/// "To Collect" (green) or "To Pay" (red) for a signed balance.
({String label, Color color}) _balanceTone(
  BuildContext context,
  double balance,
) {
  if (balance > 0.005) {
    return (label: 'To Collect', color: AppColors.successOf(context));
  }
  if (balance < -0.005) {
    return (label: 'To Pay', color: AppColors.dangerOf(context));
  }
  return (label: 'Settled', color: AppColors.inkMutedOf(context));
}

/// Totals across all parties: what customers owe and what is owed.
class _PartyTotals extends StatelessWidget {
  final List<PartySummary> parties;

  const _PartyTotals({required this.parties});

  @override
  Widget build(BuildContext context) {
    var toCollect = 0.0;
    var toPay = 0.0;
    for (final summary in parties) {
      toCollect += summary.toCollect;
      toPay += summary.toPay;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: _TotalTile(
              key: const ValueKey('parties-to-collect'),
              label: 'To Collect',
              amount: toCollect,
              color: AppColors.successOf(context),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _TotalTile(
              key: const ValueKey('parties-to-pay'),
              label: 'To Pay',
              amount: toPay,
              color: AppColors.dangerOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalTile extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _TotalTile({
    super.key,
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppText.subheadline.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            rupees(amount),
            style: AppText.title2.copyWith(
              color: color,
              fontFeatures: AppText.tabular,
            ),
          ),
        ],
      ),
    );
  }
}

class _PartyTypeFilter extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  /// The shop's party categories; none hides the category filter.
  final List<String> categories;
  final String? category;
  final ValueChanged<String?> onCategoryChanged;

  const _PartyTypeFilter({
    required this.value,
    required this.onChanged,
    required this.categories,
    required this.category,
    required this.onCategoryChanged,
  });

  @override
  Widget build(BuildContext context) {
    const options = <(String?, String)>[
      (null, 'All'),
      (PartyType.customer, 'Customers'),
      (PartyType.supplier, 'Suppliers'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final option in options) ...[
              ChoiceChip(
                key: ValueKey('parties-filter-${option.$1 ?? 'all'}'),
                label: Text(option.$2),
                selected: value == option.$1,
                onSelected: (_) => onChanged(option.$1),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            if (categories.isNotEmpty)
              // A null value would read as a dismissed menu, so "all" is ''.
              PopupMenuButton<String>(
                key: const ValueKey('parties-filter-category'),
                tooltip: 'Filter by category',
                onSelected: (name) =>
                    onCategoryChanged(name.isEmpty ? null : name),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: '', child: Text('All categories')),
                  for (final name in categories)
                    PopupMenuItem(value: name, child: Text(name)),
                ],
                child: Chip(
                  avatar: const Icon(Icons.sell_outlined, size: 18),
                  label: Text(category ?? 'Category'),
                  deleteIcon: const Icon(Icons.arrow_drop_down_rounded),
                  onDeleted: null,
                  backgroundColor: category == null
                      ? null
                      : AppColors.accentSoftOf(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One party in the list: name, type and phone, and its balance.
class _PartyRow extends StatelessWidget {
  final PartySummary summary;
  final VoidCallback onTap;

  const _PartyRow({required this.summary, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final party = summary.party;
    final tone = _balanceTone(context, summary.balance);
    final muted = AppColors.inkMutedOf(context);
    return ListTile(
      key: ValueKey('party-row-${party.uuid}'),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: _PartyAvatar(party: party),
      title: Text(
        party.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.subtitle.copyWith(color: AppColors.inkOf(context)),
      ),
      subtitle: Text(
        [
          PartyType.label(party.type),
          ?party.category,
          ?_displayPhone(party.phone),
        ].join(' · '),
        style: AppText.subheadline.copyWith(color: muted),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            rupees(summary.balance.abs()),
            style: AppText.headline.copyWith(
              color: tone.color,
              fontFeatures: AppText.tabular,
            ),
          ),
          Text(tone.label, style: AppText.caption.copyWith(color: muted)),
        ],
      ),
    );
  }
}

class _PartyAvatar extends StatelessWidget {
  final Party party;

  const _PartyAvatar({required this.party});

  @override
  Widget build(BuildContext context) {
    // Customers on cream, suppliers on grey; the initial is always ink.
    return CircleAvatar(
      backgroundColor: party.isSupplier
          ? AppColors.fillOf(context)
          : AppColors.accentSoftOf(context),
      foregroundColor: party.isSupplier
          ? AppColors.labelOf(context)
          : AppColors.onAccentSoftOf(context),
      child: Text(
        party.name.isEmpty ? '?' : party.name.characters.first.toUpperCase(),
        style: AppText.subtitle,
      ),
    );
  }
}

/// "+91 98765 43210" for a stored 91-prefixed number.
String? _displayPhone(String? phone) {
  if (phone == null) return null;
  if (phone.length == 12 && phone.startsWith('91')) {
    return '+91 ${phone.substring(2, 7)} ${phone.substring(7)}';
  }
  return phone;
}
