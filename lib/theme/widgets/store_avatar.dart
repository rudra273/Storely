import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_radius.dart';
import '../app_text.dart';

/// The shop's logo, or the first letter of its name on logo gold (a shop
/// icon when there is no name). Square-ish on the Store card, round in the
/// Home header.
class StoreAvatar extends StatelessWidget {
  final String name;
  final Uint8List? logo;
  final double size;
  final bool round;

  const StoreAvatar({
    super.key,
    required this.name,
    required this.logo,
    this.size = 44,
    this.round = false,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty
        ? null
        : trimmed.characters.first.toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.accentOf(context),
        shape: round ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: round ? null : AppRadius.mdRadius,
      ),
      child: initial == null
          ? Icon(
              Icons.storefront_rounded,
              size: size / 2,
              color: AppColors.onAccentOf(context),
            )
          : Text(
              initial,
              textScaler: TextScaler.noScaling,
              style: AppText.title3.copyWith(
                fontSize: size * 17 / 44, // 17 on the 44 dp Store card
                height: 1,
                color: AppColors.onAccentOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
    );
    final bytes = logo;
    if (bytes == null) return fallback;
    final image = Image.memory(
      bytes,
      width: size,
      height: size,
      fit: BoxFit.cover,
      cacheWidth: (size * 3).round(),
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => fallback,
    );
    return round
        ? ClipOval(child: image)
        : ClipRRect(borderRadius: AppRadius.mdRadius, child: image);
  }
}
