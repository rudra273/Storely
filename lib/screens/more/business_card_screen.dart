import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/l10n.dart';
import '../../models/shop_profile.dart';
import '../../services/app_log.dart';
import '../../theme/app_theme.dart';
import 'business_card.dart';

/// Pick one of the card designs and share it as a picture.
class BusinessCardScreen extends StatefulWidget {
  final ShopProfile shop;
  final BusinessCardDesign initial;

  const BusinessCardScreen({
    super.key,
    required this.shop,
    this.initial = BusinessCardDesign.classic,
  });

  @override
  State<BusinessCardScreen> createState() => _BusinessCardScreenState();
}

class _BusinessCardScreenState extends State<BusinessCardScreen> {
  final _card = GlobalKey();
  late BusinessCardDesign _design = widget.initial;
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // 1400 px wide, whatever the size on screen: sharp enough to print.
      final image = await boundary.toImage(
        pixelRatio: 1400 / boundary.size.width,
      );
      final ByteData? data;
      try {
        data = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      final file = File(
        p.join((await getTemporaryDirectory()).path, 'business-card.png'),
      );
      await file.writeAsBytes(data!.buffer.asUint8List(), flush: true);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path, mimeType: 'image/png')]),
      );
    } catch (error, stack) {
      AppLog.error('Share business card', error, stack);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.cardShareFailed)));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shop = widget.shop;
    return Scaffold(
      appBar: navyAppBar(title: l10n.cardTitle),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          AspectRatio(
            aspectRatio: BusinessCard.size.aspectRatio,
            child: RepaintBoundary(
              key: _card,
              child: BusinessCard(design: _design, shop: shop),
            ),
          ),
          if (shop.phone == null || shop.fullAddress == null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.cardMissingDetails,
              style: AppText.subheadline.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text(l10n.cardChoose, style: AppText.headline),
          const SizedBox(height: AppSpacing.md),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: BusinessCard.size.aspectRatio,
            children: [
              for (final design in BusinessCardDesign.values)
                BusinessCardChoice(
                  key: ValueKey('card-${design.name}'),
                  design: design,
                  shop: shop,
                  selected: design == _design,
                  onTap: () => setState(() => _design = design),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.lg),
        child: FilledButton.icon(
          key: const ValueKey('card-share'),
          onPressed: _sharing ? null : _share,
          icon: const Icon(Icons.share_outlined, size: 20),
          label: Text(l10n.cardShare),
        ),
      ),
    );
  }
}

/// A small card that can be tapped, outlined when [selected].
class BusinessCardChoice extends StatelessWidget {
  final BusinessCardDesign design;
  final ShopProfile shop;
  final bool selected;
  final VoidCallback onTap;

  const BusinessCardChoice({
    super.key,
    required this.design,
    required this.shop,
    this.selected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: context.l10n.cardDesign(design.index + 1),
    child: InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdRadius,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: AppRadius.mdRadius,
          border: Border.all(
            width: 2,
            color: selected
                ? AppColors.labelOf(context)
                : AppColors.cardBorderOf(context),
          ),
        ),
        child: ExcludeSemantics(
          child: BusinessCard(design: design, shop: shop),
        ),
      ),
    ),
  );
}
