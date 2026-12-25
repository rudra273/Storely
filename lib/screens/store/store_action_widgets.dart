part of '../store_screen.dart';

/// One row inside a grouped settings card: icon, title, an optional short
/// value on the right.
class _SettingsRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;

  const _SettingsRow({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.subtitleColor,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    return CompactListRow(
      leading: _PanelIcon(icon: icon),
      title: title,
      subtitle: subtitle,
      subtitleColor: subtitleColor,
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

/// Top of More: a yellow card of soft waves with the owner's greeting and the
/// shop, how complete the shop profile is (until it is), and the plan below.
class _MoreHero extends StatelessWidget {
  final ShopProfile? profile;
  final bool hasLogo;
  final bool gstRegistered;
  final String? ownerName;
  final String? roleLabel;
  final VoidCallback? onEdit;
  final CloudPlan? plan;
  final VoidCallback onPremium;

  const _MoreHero({
    required this.profile,
    required this.hasLogo,
    required this.gstRegistered,
    required this.ownerName,
    required this.roleLabel,
    required this.onEdit,
    required this.plan,
    required this.onPremium,
  });

  /// The profile details that count, in the order to ask for them. GSTIN
  /// only counts for a GST-registered shop.
  List<(bool, String, Key?)> _details(AppLocalizations l10n) {
    bool filled(String? value) => value != null && value.trim().isNotEmpty;
    final shop = profile;
    final scheme =
        shop?.gstScheme ??
        (gstRegistered ? GstScheme.regular : GstScheme.unregistered);
    return [
      if (scheme != GstScheme.unregistered)
        (
          filled(shop?.gstin),
          l10n.moreAddGstin,
          const ValueKey('store-gstin-missing'),
        ),
      (filled(shop?.name), l10n.moreEditShop, null),
      (filled(shop?.phone), l10n.moreAddPhone, null),
      (filled(shop?.address), l10n.moreAddAddress, null),
      (shop?.businessTypes.isNotEmpty ?? false, l10n.moreAddType, null),
      (hasLogo, l10n.moreAddLogo, null),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = profile?.name.trim() ?? '';
    final greeting = ownerName?.trim().split(RegExp(r'\s+')).first ?? '';
    final city = profile?.city?.trim() ?? '';
    final role = roleLabel;
    final about = [
      if (role != null) _storeRoleLabel(l10n, role),
      if (city.isNotEmpty) city,
    ].join(' · ');
    final edit = onEdit;
    final details = _details(l10n);
    final missing = details.where((d) => !d.$1).firstOrNull;
    final percent = (details.where((d) => d.$1).length * 100 / details.length)
        .round();
    // On yellow in both themes, so always ink.
    const ink = AppColors.ink900;
    return Container(
      key: const ValueKey('store-hero'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: AppRadius.xlRadius,
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomPaint(
            painter: const _WavesPainter(),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (greeting.isNotEmpty)
                    Text(
                      l10n.moreHi(greeting),
                      style: AppText.subheadline.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  Text(
                    name.isEmpty ? l10n.storeNoShopName : name,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title1.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (about.isNotEmpty)
                    Text(
                      about,
                      style: AppText.subheadline.copyWith(color: ink),
                    ),
                  if (edit != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        FilledButton.icon(
                          key: const ValueKey('store-edit-shop'),
                          onPressed: edit,
                          style: FilledButton.styleFrom(
                            backgroundColor: ink,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            textStyle: AppText.subheadline.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: Text(l10n.moreEditShop),
                        ),
                        if (missing != null)
                          _ProfileProgress(
                            percent: percent,
                            next: missing.$2,
                            nextKey: missing.$3,
                            onTap: edit,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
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

/// How complete the shop profile is and the next detail to add.
class _ProfileProgress extends StatelessWidget {
  final int percent;
  final String next;
  final Key? nextKey;
  final VoidCallback onTap;

  const _ProfileProgress({
    required this.percent,
    required this.next,
    required this.nextKey,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: AppRadius.mdRadius,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: const ValueKey('store-profile-progress'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(
                  value: percent / 100,
                  strokeWidth: 4,
                  strokeCap: StrokeCap.round,
                  color: AppColors.ink900,
                  backgroundColor: AppColors.yellow100,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.moreProfileDone(percent),
                      style: AppText.footnote.copyWith(
                        color: AppColors.ink900,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      next,
                      key: nextKey,
                      style: AppText.caption.copyWith(color: AppColors.ink700),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Soft layers of yellow, light at the top and deeper at the bottom.
class _WavesPainter extends CustomPainter {
  const _WavesPainter();

  static const _top = Color(0xFFFFDC78);
  static const _layers = [
    Color(0xFFFFCB3A),
    Color(0xFFFFD45C),
    Color(0xFFFFCD40),
    Color(0xFFFFBF12),
    Color(0xFFFFB300),
    Color(0xFFF7A600),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(_top, BlendMode.src);
    // Drawn for a 360 x 176 card and stretched to the real one.
    canvas.scale(size.width / 360, size.height / 176);
    for (final (i, color) in _layers.indexed) {
      final phase = i * 0.85;
      final wave = Path()..moveTo(0, 176);
      for (var x = 0.0; x <= 360; x += 6) {
        wave.lineTo(
          x,
          26 +
              i * 27 +
              13 * math.sin(x / 62 + phase) +
              6 * math.sin(x / 27 + phase * 2),
        );
      }
      wave
        ..lineTo(360, 176)
        ..close();
      canvas.drawPath(wave, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_WavesPainter oldDelegate) => false;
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
