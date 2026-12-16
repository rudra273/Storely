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
  return (label: 'Settled', color: AppColors.secondaryLabelOf(context));
}

/// Equal-height KPI summary tiles for receivables and payables.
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
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _TotalTile(
                key: const ValueKey('parties-to-collect'),
                label: 'To Collect',
                amount: toCollect,
                color: AppColors.successOf(context),
                icon: Icons.south_west_rounded,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _TotalTile(
                key: const ValueKey('parties-to-pay'),
                label: 'To Pay',
                amount: toPay,
                color: AppColors.dangerOf(context),
                icon: Icons.north_east_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalTile extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;

  const _TotalTile({
    super.key,
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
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

/// Compact filter chips matching the Items filter bar (radius 8, deep slate
/// ink when active, crisp white bordered at rest).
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        10,
      ),
      child: Row(
        children: [
          for (final option in options) ...[
            _PartyFilterChip(
              key: ValueKey('parties-filter-${option.$1 ?? 'all'}'),
              label: option.$2,
              active: value == option.$1,
              onTap: () => onChanged(option.$1),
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
              child: _PartyFilterChip(
                label: category ?? 'Category',
                icon: Icons.sell_outlined,
                trailingIcon: Icons.keyboard_arrow_down_rounded,
                active: category != null,
              ),
            ),
        ],
      ),
    );
  }
}

class _PartyFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool active;
  final VoidCallback? onTap;

  const _PartyFilterChip({
    super.key,
    required this.label,
    required this.active,
    this.icon,
    this.trailingIcon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = active
        ? AppColors.onAccentOf(context)
        : AppColors.labelOf(context);
    final iconColor = active
        ? AppColors.onAccentOf(context)
        : AppColors.secondaryLabelOf(context);
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.subheadline.copyWith(
              color: fg,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 3),
            Icon(trailingIcon, size: 16, color: iconColor),
          ],
        ],
      ),
    );

    return Material(
      color: active ? AppColors.accentOf(context) : AppColors.surfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.smRadius,
        side: BorderSide(
          color: active
              ? AppColors.accentOf(context)
              : AppColors.cardBorderOf(context),
        ),
      ),
      child: onTap != null
          ? InkWell(
              borderRadius: AppRadius.smRadius,
              onTap: onTap,
              child: content,
            )
          : content,
    );
  }
}

/// One party in the list: avatar, name + meta on left, signed balance on right.
class _PartyRow extends StatelessWidget {
  final PartySummary summary;
  final VoidCallback onTap;

  const _PartyRow({required this.summary, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final party = summary.party;
    final tone = _balanceTone(context, summary.balance);
    final muted = AppColors.secondaryLabelOf(context);
    final large = AppText.isLarge(context);
    final balance = Column(
      crossAxisAlignment: large
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          rupees(summary.balance.abs()),
          style: AppText.headline.copyWith(
            color: tone.color,
            fontFeatures: AppText.tabular,
          ),
        ),
        const SizedBox(height: 1),
        Text(tone.label, style: AppText.footnote.copyWith(color: muted)),
      ],
    );
    return Material(
      color: AppColors.surfaceOf(context),
      child: InkWell(
        key: ValueKey('party-row-${party.uuid}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 11,
          ),
          child: Row(
            children: [
              _PartyAvatar(party: party),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      party.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.headline.copyWith(
                        color: AppColors.labelOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        PartyType.label(party.type),
                        ?party.category,
                        ?_displayPhone(party.phone),
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.subheadline.copyWith(color: muted),
                    ),
                    if (large) ...[
                      const SizedBox(height: AppSpacing.xs),
                      balance,
                    ],
                  ],
                ),
              ),
              if (!large) ...[const SizedBox(width: AppSpacing.md), balance],
            ],
          ),
        ),
      ),
    );
  }
}

class _PartyAvatar extends StatelessWidget {
  final Party party;

  const _PartyAvatar({required this.party});

  @override
  Widget build(BuildContext context) {
    final bg = party.isSupplier
        ? AppColors.iconSurfaceOf(context)
        : AppColors.accentSoftOf(context);
    final fg = party.isSupplier
        ? AppColors.iconGlyphOf(context)
        : AppColors.onAccentSoftOf(context);
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.mdRadius,
      ),
      child: Text(
        party.name.isEmpty ? '?' : party.name.characters.first.toUpperCase(),
        style: AppText.headline.copyWith(color: fg),
      ),
    );
  }
}

/// "+91 98765 43210" with non-breaking spaces so phone numbers never split
/// across lines mid-number.
String? _displayPhone(String? phone) {
  if (phone == null) return null;
  if (phone.length == 12 && phone.startsWith('91')) {
    return '+91\u00A0${phone.substring(2, 7)}\u00A0${phone.substring(7)}';
  }
  return phone.replaceAll(' ', '\u00A0');
}
