import 'package:flutter/material.dart';

import '../../models/shop_profile.dart';
import '../../theme/app_theme.dart';

enum BusinessCardDesign { classic, night, side, simple, gold }

/// The shop's visiting card, always drawn at [size] and scaled to fit, so the
/// shared picture matches what is on screen at any text size.
class BusinessCard extends StatelessWidget {
  static const size = Size(350, 200);

  final BusinessCardDesign design;
  final ShopProfile shop;

  const BusinessCard({super.key, required this.design, required this.shop});

  @override
  Widget build(BuildContext context) => FittedBox(
    child: MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(size: size, child: _design()),
    ),
  );

  Widget _design() => switch (design) {
    BusinessCardDesign.classic => _box(
      color: Colors.white,
      child: Stack(
        children: [
          const Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 12,
              width: double.infinity,
              child: ColoredBox(color: AppColors.yellow500),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 26),
            child: _details(AppColors.ink900, AppColors.ink700, badge: true),
          ),
        ],
      ),
    ),
    BusinessCardDesign.night => _box(
      color: AppColors.ink900,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: _details(AppColors.yellow500, Colors.white, badge: true),
      ),
    ),
    BusinessCardDesign.side => _box(
      color: Colors.white,
      child: Row(
        children: [
          SizedBox(
            width: 92,
            height: double.infinity,
            child: ColoredBox(
              color: AppColors.yellow500,
              child: Center(child: _initial(AppColors.ink900, 54)),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: _details(AppColors.ink900, AppColors.ink700),
            ),
          ),
        ],
      ),
    ),
    BusinessCardDesign.simple => _box(
      color: AppColors.yellow50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.ink900, width: 1.5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: _details(AppColors.ink900, AppColors.ink700, centered: true),
          ),
        ),
      ),
    ),
    BusinessCardDesign.gold => _box(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.yellow100, AppColors.yellow500],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -34,
            top: -40,
            child: Container(
              width: 150,
              height: 150,
              alignment: const Alignment(-0.2, 0.25),
              decoration: const BoxDecoration(
                color: AppColors.ink900,
                shape: BoxShape.circle,
              ),
              child: _initial(AppColors.yellow500, 46),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
            child: _details(AppColors.ink900, AppColors.ink900, nameInset: 90),
          ),
        ],
      ),
    ),
  };

  Widget _box({Color? color, Gradient? gradient, required Widget child}) =>
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: color,
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      );

  Widget _initial(Color color, double fontSize) => Text(
    shop.name.trim().isEmpty
        ? 'S'
        : shop.name.trim().characters.first.toUpperCase(),
    style: TextStyle(
      fontSize: fontSize,
      height: 1,
      fontWeight: FontWeight.w800,
      color: color,
    ),
  );

  Widget _details(
    Color strong,
    Color soft, {
    bool badge = false,
    bool centered = false,
    double nameInset = 0,
  }) {
    final lines = [
      (Icons.call_rounded, shop.phone),
      (Icons.mail_outline_rounded, shop.email),
      (Icons.location_on_outlined, shop.fullAddress),
      if (shop.hasGstRegistration) (Icons.verified_outlined, shop.gstin),
    ];
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: nameInset),
                child: Text(
                  shop.name.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: centered ? TextAlign.center : TextAlign.start,
                  style: TextStyle(
                    fontSize: 23,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    color: strong,
                  ),
                ),
              ),
            ),
            if (badge)
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.yellow500,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _initial(AppColors.ink900, 24),
              ),
          ],
        ),
        const Spacer(),
        for (final (icon, text) in lines)
          if (text != null && text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                mainAxisSize: centered ? MainAxisSize.min : MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 14, color: soft),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, height: 1.25, color: soft),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
