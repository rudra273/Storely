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

/// Customers / Suppliers toggle with counts: a white track with a hairline;
/// the open side is ink with white text. Each side is at least 48 dp tall.
class _PartySegment extends StatelessWidget {
  final String type;
  final int customers;
  final int suppliers;
  final ValueChanged<String> onChanged;

  const _PartySegment({
    required this.type,
    required this.customers,
    required this.suppliers,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget side(String value, String label, int count) {
      final on = type == value;
      final fg = on
          ? AppColors.onAccentOf(context)
          : AppColors.labelOf(context);
      // The whole half is the 48 dp touch area; the pill inside is 40 dp.
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: InkWell(
            key: ValueKey('parties-filter-$value'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => onChanged(value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: on ? AppColors.accentOf(context) : null,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: label),
                        TextSpan(
                          text: '  $count',
                          style: TextStyle(
                            color: fg.withValues(alpha: on ? 0.75 : 0.55),
                            fontWeight: FontWeight.w500,
                            fontFeatures: AppText.tabular,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: AppText.subheadline.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      child: Row(
        children: [
          side(PartyType.customer, l10n.partiesCustomers, customers),
          side(PartyType.supplier, l10n.partiesSuppliers, suppliers),
        ],
      ),
    );
  }
}

/// Tinted money summary for the open tab (design §7.3): "You will collect"
/// in coral for customers, "You will pay" in blue for suppliers, and a calm
/// green "All settled" when nothing is due.
class _PartySummaryCard extends StatelessWidget {
  final bool customers;
  final double amount;
  final int count;

  /// Owed on bills with no saved customer; not in [amount].
  final double walkIn;

  const _PartySummaryCard({
    super.key,
    required this.customers,
    required this.amount,
    required this.count,
    required this.walkIn,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasWalkIn = walkIn > 0.005;
    final settled = count == 0 && !hasWalkIn;
    final tone = settled
        ? AppColors.successOf(context)
        : customers
        ? AppColors.dangerOf(context)
        : AppColors.infoOf(context);
    final muted = AppColors.secondaryLabelOf(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: settled
            ? AppColors.successSoftOf(context)
            : customers
            ? AppColors.dangerSoftOf(context)
            : AppColors.infoSoftOf(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              settled
                  ? Icons.check_rounded
                  : customers
                  ? Icons.south_west_rounded
                  : Icons.north_east_rounded,
              color: tone,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!settled) ...[
                  Text(
                    customers
                        ? l10n.partiesYouWillCollect
                        : l10n.partiesYouWillPay,
                    style: AppText.footnote.copyWith(color: muted),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  settled
                      ? l10n.partiesAllSettled
                      : _wholeRupees(amount + walkIn),
                  style: AppText.title2.copyWith(
                    color: settled ? AppColors.labelOf(context) : tone,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppText.tabular,
                  ),
                ),
                const SizedBox(height: 2),
                if (count > 0 || settled)
                  Text(
                    customers
                        ? l10n.partiesFromCustomers(count)
                        : l10n.partiesToSuppliers(count),
                    style: AppText.footnote.copyWith(color: muted),
                  ),
                if (hasWalkIn)
                  Text(
                    l10n.partiesWalkInDues(_wholeRupees(walkIn)),
                    key: const ValueKey('parties-walk-in-dues'),
                    style: AppText.footnote.copyWith(color: muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One party in the list (design §7.4): a plain row on the canvas. Round
/// tinted initials, name and phone, then the amount in ink and one coloured
/// word: To collect, To pay or Settled. No age.
class _PartyRow extends StatelessWidget {
  final PartySummary summary;
  final VoidCallback onTap;

  const _PartyRow({required this.summary, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final party = summary.party;
    final balance = summary.balance;
    final (word, wordColor) = balance > 0.005
        ? (l10n.partiesToCollect, AppColors.dangerOf(context))
        : balance < -0.005
        ? (l10n.partiesToPay, AppColors.infoOf(context))
        : (l10n.partiesSettled, AppColors.successOf(context));
    final settled = balance.abs() <= 0.005;
    final large = AppText.isLarge(context);
    final phone = _displayPhone(party.phone);
    final amount = Column(
      crossAxisAlignment: large
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _wholeRupees(settled ? 0 : balance.abs()),
          style: AppText.headline.copyWith(
            color: AppColors.labelOf(context),
            fontWeight: FontWeight.w700,
            fontFeatures: AppText.tabular,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          word,
          style: AppText.footnote.copyWith(
            color: wordColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
    return InkWell(
      key: ValueKey('party-row-${party.uuid}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              _PartyInitials(name: party.name),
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
                    if (phone != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        phone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.subheadline.copyWith(
                          color: AppColors.secondaryLabelOf(context),
                          fontFeatures: AppText.tabular,
                        ),
                      ),
                    ],
                    if (large) ...[
                      const SizedBox(height: AppSpacing.xs),
                      amount,
                    ],
                  ],
                ),
              ),
              if (!large) ...[const SizedBox(width: AppSpacing.md), amount],
            ],
          ),
        ),
      ),
    );
  }
}

/// 40 dp round avatar: up to two initials on a tint taken from the name.
class _PartyInitials extends StatelessWidget {
  final String name;

  const _PartyInitials({required this.name});

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials = words.isEmpty
        ? '?'
        : words.take(2).map((w) => w.characters.first.toUpperCase()).join();
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.avatarTintOf(context, name.trim()),
      ),
      child: Text(
        initials,
        textScaler: TextScaler.noScaling,
        style: AppText.subheadline.copyWith(
          color: AppColors.labelOf(context),
          fontWeight: FontWeight.w700,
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
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.mdRadius),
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

/// ₹ with Indian grouping; paise only when the amount has them.
String _wholeRupees(double value) {
  final whole = (value - value.roundToDouble()).abs() < 0.005;
  return rupees(value, decimals: whole ? 0 : 2);
}
