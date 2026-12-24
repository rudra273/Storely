part of '../store_screen.dart';

/// One row inside a grouped settings card: icon, title, an optional short
/// value on the right.
class _SettingsRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;

  const _SettingsRow({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    return CompactListRow(
      leading: _PanelIcon(icon: icon),
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null && value!.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 132),
              child: Text(
                value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppText.subheadline.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            ),
          const SizedBox(width: 2),
          Icon(
            Icons.chevron_right_rounded,
            color: AppColors.tertiaryLabelOf(context),
            size: 18,
          ),
        ],
      ),
    );
  }
}

class _PanelIcon extends StatelessWidget {
  final IconData icon;

  const _PanelIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return AppIconTile(icon: icon);
  }
}

class _SettingsSheetFrame extends StatelessWidget {
  final String title;
  final Widget child;

  const _SettingsSheetFrame({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevatedOf(context),
          borderRadius: AppRadius.xlRadius,
          border: isDark
              ? Border.all(color: AppColors.cardBorderOf(context))
              : Border.all(color: Colors.transparent),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.separatorOf(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: AppText.title3.copyWith(
                  color: AppColors.labelOf(context),
                ),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Top of More (design): one white card with the shop (yellow initial or
/// logo, name, who is signed in and their role, edit) and the plan inside a
/// light grey box: usage bars on Free, "Storely Premium · Active" on Premium.
class _MoreHero extends StatelessWidget {
  final ShopProfile? profile;
  final Uint8List? logo;
  final bool gstRegistered;
  final String? email;
  final String? roleLabel;
  final VoidCallback? onEdit;
  final CloudPlan? plan;
  final VoidCallback onPremium;

  const _MoreHero({
    required this.profile,
    required this.logo,
    required this.gstRegistered,
    required this.email,
    required this.roleLabel,
    required this.onEdit,
    required this.plan,
    required this.onPremium,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = profile?.name.trim() ?? '';
    final muted = AppColors.secondaryLabelOf(context);
    final scheme =
        profile?.gstScheme ??
        (gstRegistered ? GstScheme.regular : GstScheme.unregistered);
    final needsGstin =
        scheme != GstScheme.unregistered &&
        (profile?.gstin?.trim().isEmpty ?? true);
    final role = roleLabel;
    final edit = onEdit;
    return Container(
      key: const ValueKey('store-hero'),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              logo != null
                  ? StoreAvatar(name: name, logo: logo, size: 52)
                  : Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.yellow500,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        name.isEmpty
                            ? 'S'
                            : name.characters.first.toUpperCase(),
                        textScaler: TextScaler.noScaling,
                        style: AppText.title2.copyWith(
                          color: AppColors.ink900,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name.isEmpty ? l10n.storeNoShopName : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title3.copyWith(
                        color: AppColors.labelOf(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (email != null || role != null) ...[
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (email != null)
                            Text(
                              email!,
                              style: AppText.footnote.copyWith(color: muted),
                            ),
                          if (role != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.fillOf(context),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _storeRoleLabel(l10n, role),
                                style: AppText.caption.copyWith(
                                  color: AppColors.labelOf(context),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              edit != null
                  ? IconButton(
                      key: const ValueKey('store-edit-shop'),
                      tooltip: l10n.moreEditShop,
                      onPressed: edit,
                      icon: const Icon(Icons.edit_outlined, size: 20),
                    )
                  : Tooltip(
                      message: l10n.storeEditShopRestricted,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.lock_outline_rounded,
                          size: 20,
                          color: muted.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
            ],
          ),
          if (needsGstin)
            InkWell(
              key: const ValueKey('store-gstin-missing'),
              onTap: edit,
              borderRadius: BorderRadius.circular(8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, right: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: AppColors.warningOf(context),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.moreGstinMissing,
                          style: AppText.footnote.copyWith(
                            color: AppColors.warningOf(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            // "Active" only when the server said Premium; free or not yet
            // known shows the Free plan box (bars once usage is known).
            child: plan?.premium == true
                ? _HeroPremium(onTap: onPremium)
                : _HeroFreePlan(plan: plan, onPremium: onPremium),
          ),
        ],
      ),
    );
  }
}

/// Free plan inside the hero: usage bars, See Premium, the offline note.
class _HeroFreePlan extends StatelessWidget {
  final CloudPlan? plan;
  final VoidCallback onPremium;

  const _HeroFreePlan({required this.plan, required this.onPremium});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final usage = plan;
    return Container(
      key: const ValueKey('store-free-plan'),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  l10n.bizPlanFree,
                  style: AppText.headline.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
              ),
              TextButton.icon(
                key: const ValueKey('store-see-premium'),
                onPressed: onPremium,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.labelOf(context),
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                label: Text(l10n.moreSeePremium),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (usage != null) ...[
                  _UsageLine(
                    label: l10n.moreItemsBackedUp,
                    used: usage.productsUsed,
                    limit: usage.productLimit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _UsageLine(
                    label: l10n.moreBillsBackedUp,
                    used: usage.billsUsed,
                    limit: usage.billLimit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Text(
                  l10n.moreOfflineNote,
                  style: AppText.footnote.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Premium inside the hero: crown, "Storely Premium", Active; opens the
/// Premium page.
class _HeroPremium extends StatelessWidget {
  final VoidCallback onTap;

  const _HeroPremium({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: AppColors.backgroundOf(context),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('store-premium'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoftOf(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    size: 20,
                    color: AppColors.labelOf(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.storePremium,
                    style: AppText.headline.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                ),
                StatusPill(
                  label: l10n.morePremiumActive,
                  variant: PillVariant.success,
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.tertiaryLabelOf(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One "My business" shortcut: picture over a label, in a white card.
typedef _BusinessTile = ({
  String key,
  AppPictures picture,
  String label,
  Color color,
  VoidCallback onTap,
});

/// "My business" grid (design More): tools that help the shop grow, three per
/// row; two per row at large text.
class _BusinessGrid extends StatelessWidget {
  final List<_BusinessTile> tiles;

  const _BusinessGrid({required this.tiles});

  @override
  Widget build(BuildContext context) {
    final perRow = AppText.isLarge(context) ? 2 : 3;
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += perRow) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + perRow; j++) ...[
                  if (j > i) const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: j < tiles.length
                        ? _BusinessTileCard(tile: tiles[j])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// White card, name on top, picture standing on a coloured floor.
class _BusinessTileCard extends StatelessWidget {
  final _BusinessTile tile;

  const _BusinessTileCard({required this.tile});

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surfaceOf(context),
    shape: RoundedRectangleBorder(
      borderRadius: AppRadius.lgRadius,
      side: BorderSide(color: AppColors.cardBorderOf(context)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: ValueKey(tile.key),
      onTap: tile.onTap,
      child: Stack(
        children: [
          Positioned(
            left: -10,
            right: -10,
            bottom: -22,
            height: 64,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tile.color.withValues(alpha: 0.26),
                borderRadius: const BorderRadius.all(
                  Radius.elliptical(200, 64),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Column(
              children: [
                Text(
                  tile.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.labelOf(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Spacer(),
                AppPicture(tile.picture, size: 72),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// "Make your business card" with the shop's own details in every design.
class _BusinessCardBanner extends StatelessWidget {
  static const _cardWidth = 168.0;

  final ShopProfile shop;
  final ValueChanged<BusinessCardDesign> onOpen;

  const _BusinessCardBanner({required this.shop, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      key: const ValueKey('more-card-banner'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.accentSoftOf(context),
        borderRadius: AppRadius.xlRadius,
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.cardBannerTitle,
                  style: AppText.title3.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
                Text(
                  l10n.cardBannerHint,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: _cardWidth / BusinessCard.size.aspectRatio,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: BusinessCardDesign.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, i) {
                final design = BusinessCardDesign.values[i];
                return SizedBox(
                  width: _cardWidth,
                  child: BusinessCardChoice(
                    key: ValueKey('more-card-${design.name}'),
                    design: design,
                    shop: shop,
                    onTap: () => onOpen(design),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Storely mark and version at the bottom of More.
class _MoreFooter extends StatelessWidget {
  final String? version;

  const _MoreFooter({required this.version});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.yellow500,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'S',
              textScaler: TextScaler.noScaling,
              style: AppText.headline.copyWith(
                color: AppColors.ink900,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            [
              version == null ? 'Storely' : 'Storely $version',
              l10n.moreFooter,
            ].join(' · '),
            textAlign: TextAlign.center,
            style: AppText.footnote.copyWith(
              color: AppColors.tertiaryLabelOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
