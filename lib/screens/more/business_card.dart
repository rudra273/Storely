import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/shop_profile.dart';

/// The picture designs need Premium to share; the drawn ones are free.
enum BusinessCardDesign {
  jaipur(Color(0xFFFFF8EE), Color(0xFF8E1F43), Color(0xFF3A3034)),
  emerald(Color(0xFF02493A), Color(0xFFF2CF7A), Colors.white),
  sunrise(Color(0xFFFFF7E0), Color(0xFF17181C), Color(0xFF3B3423)),
  indigo(Color(0xFFFAF7F0), Color(0xFF1F2F6B), Color(0xFF33384A)),
  lotus(Color(0xFF151517), Color(0xFFEBC670), Colors.white),
  bandhani(Color(0xFF5B1238), Color(0xFFFFD25A), Colors.white),
  rangoli(Color(0xFFFFC21A), Color(0xFF17181C), Color(0xFF2B2C31)),
  ikat(Colors.white, Color(0xFF0B5F5B), Color(0xFF2F3B3B)),
  scallop(Color(0xFF14213D), Color(0xFFFFC94D), Colors.white);

  /// The plain part behind the words.
  final Color paper;

  /// The shop name and the small icons.
  final Color strong;

  /// The phone, email, address and GSTIN.
  final Color soft;

  const BusinessCardDesign(this.paper, this.strong, this.soft);

  /// The background picture (source: UI/image-style/build_cards.py), or null
  /// for a design drawn by [_CardPainter].
  String? get picture => switch (this) {
    jaipur ||
    emerald ||
    indigo ||
    lotus ||
    rangoli => 'assets/pictures/cards/$name.webp',
    sunrise || bandhani || ikat || scallop => null,
  };

  bool get premium => picture != null;
}

/// The shop's visiting card, always drawn at [size] and scaled to fit, so the
/// shared picture matches what is on screen at any text size. The artwork is
/// on the right; the words keep to the plain left side.
class BusinessCard extends StatelessWidget {
  static const size = Size(350, 200);
  static const _wordsWidth = 192.0;

  final BusinessCardDesign design;
  final ShopProfile shop;

  const BusinessCard({super.key, required this.design, required this.shop});

  @override
  Widget build(BuildContext context) => FittedBox(
    child: MediaQuery.withNoTextScaling(
      child: Container(
        width: size.width,
        height: size.height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: design.paper,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (design.picture case final picture?)
              Image.asset(
                picture,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                excludeFromSemantics: true,
              )
            else
              CustomPaint(painter: _CardPainter(design)),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 0, 18),
                child: SizedBox(width: _wordsWidth, child: _details()),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _details() {
    final gst = shop.hasGstRegistration;
    final lines = [
      (Icons.call_rounded, shop.phone, 1),
      (Icons.mail_outline_rounded, shop.email, 1),
      (Icons.location_on_outlined, shop.fullAddress, 3),
      if (gst) (Icons.verified_outlined, shop.gstin, 1),
    ];
    // A long name gets smaller letters, so it is not cut off.
    final name = shop.name.trim();
    final (nameSize, nameLines) = switch (name.length) {
      <= 26 => (23.0, 2),
      <= 40 => (18.0, 3),
      _ => (15.0, 3),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: nameLines,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: nameSize,
            height: 1.15,
            fontWeight: FontWeight.w800,
            color: design.strong,
          ),
        ),
        const Spacer(),
        for (final (icon, text, maxLines) in lines)
          if (text != null && text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 14, color: design.strong),
                  const SizedBox(width: 7),
                  Flexible(
                    child: _fit(
                      shrink: maxLines == 1,
                      Text(
                        text,
                        maxLines: maxLines,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: text.length > 70 ? 10.5 : 11.5,
                          height: 1.25,
                          color: design.soft,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// One line that must stay whole, such as an email, shrinks to fit.
Widget _fit(Widget text, {required bool shrink}) => shrink
    ? FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: text,
      )
    : text;

/// The free designs. Each keeps to the right of the words.
class _CardPainter extends CustomPainter {
  static const _yellow = Color(0xFFFFC21A);
  static const _cream = Color(0xFFFFF6DD);

  final BusinessCardDesign design;

  const _CardPainter(this.design);

  @override
  void paint(Canvas canvas, Size size) {
    switch (design) {
      case BusinessCardDesign.sunrise:
        _sunrise(canvas, size);
      case BusinessCardDesign.bandhani:
        _bandhani(canvas, size);
      case BusinessCardDesign.ikat:
        _ikat(canvas, size);
      case BusinessCardDesign.scallop:
        _scallop(canvas, size);
      default:
        break;
    }
  }

  /// A rising sun with rays, as painted on Indian trucks.
  void _sunrise(Canvas canvas, Size size) {
    final sun = Offset(size.width + 4, size.height + 4);
    const reach = 126.0;
    canvas.drawCircle(sun, reach + 8, _fill(const Color(0xFFFFE08A)));
    const rays = 9;
    const step = math.pi / 2 / rays;
    for (var i = 0; i < rays; i++) {
      final from = math.pi + i * step;
      canvas.drawArc(
        Rect.fromCircle(center: sun, radius: reach),
        from,
        step,
        true,
        _fill(i.isEven ? _yellow : const Color(0xFFF26B3A)),
      );
      final tip = from + step / 2;
      canvas.drawCircle(
        sun + Offset(math.cos(tip), math.sin(tip)) * (reach + 17),
        2.6,
        _fill(i.isEven ? const Color(0xFFF26B3A) : _yellow),
      );
    }
    canvas
      ..drawCircle(sun, 74, _fill(_cream))
      ..drawCircle(sun, 67, _fill(const Color(0xFFD9315B)))
      ..drawCircle(sun, 46, _fill(_yellow))
      ..drawCircle(sun, 26, _fill(const Color(0xFF17181C)));
  }

  /// Tie-dye dots of a bandhani dupatta, in rings that leave from the corner.
  void _bandhani(Canvas canvas, Size size) {
    final corner = Offset(size.width, 0);
    canvas.drawCircle(corner, 128, _fill(const Color(0xFF7A1B4B)));
    canvas.drawCircle(corner, 82, _fill(const Color(0xFFB3265E)));
    for (final (radius, count, dot, color) in const [
      (26.0, 4, 3.4, _yellow),
      (44.0, 7, 3.0, Colors.white),
      (62.0, 9, 3.4, _yellow),
      (94.0, 13, 3.0, Colors.white),
      (111.0, 15, 3.6, _yellow),
      (138.0, 21, 2.2, Colors.white),
    ]) {
      for (var i = 0; i < count; i++) {
        final angle = math.pi / 2 + (i + 0.5) * math.pi / 2 / count;
        final at = corner + Offset(math.cos(angle), math.sin(angle)) * radius;
        // Each tied dot is a ring with a small centre.
        canvas
          ..drawCircle(at, dot, _line(color, 1.3))
          ..drawCircle(at, dot * 0.3, _fill(color));
      }
    }
  }

  /// Woven ikat diamonds in a band down the right side.
  void _ikat(Canvas canvas, Size size) {
    const left = 238.0;
    canvas.drawRect(
      Rect.fromLTRB(left, 0, size.width, size.height),
      _fill(const Color(0xFF0E7C77)),
    );
    canvas.drawRect(
      Rect.fromLTRB(left - 7, 0, left - 3, size.height),
      _fill(_yellow),
    );
    const w = 28.0, h = 40.0;
    void diamond(Offset c, double scale, Color color) => canvas.drawPath(
      Path()..addPolygon([
        c + Offset(0, -h / 2 * scale),
        c + Offset(w / 2 * scale, 0),
        c + Offset(0, h / 2 * scale),
        c + Offset(-w / 2 * scale, 0),
      ], true),
      _fill(color),
    );
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(left, 0, size.width, size.height));
    for (var column = 0; column < 5; column++) {
      for (var row = -1; row < 6; row++) {
        final at = Offset(
          left + column * w,
          row * h + (column.isOdd ? h / 2 : 0) + h / 2,
        );
        final warm = (row + column) % 3 == 0;
        diamond(at, 0.92, _cream);
        diamond(at, 0.66, warm ? const Color(0xFFE2503F) : _yellow);
        diamond(at, 0.3, const Color(0xFF083F3D));
      }
    }
    canvas.restore();
  }

  /// Rows of scallops, like a carved palace wall.
  void _scallop(Canvas canvas, Size size) {
    const radius = 22.0;
    const tones = [Color(0xFF1F3A68), Color(0xFF2C5A8C), Color(0xFFE8705A)];
    canvas
      ..save()
      ..clipPath(
        Path()
          ..moveTo(size.width - 122, size.height)
          ..quadraticBezierTo(
            size.width - 112,
            size.height * 0.45,
            size.width - 40,
            0,
          )
          ..lineTo(size.width, 0)
          ..lineTo(size.width, size.height)
          ..close(),
      );
    // From the top, so each row covers the lower half of the one before.
    for (var row = -1; row < 11; row++) {
      for (var column = 0; column < 5; column++) {
        final at = Offset(
          size.width - column * radius * 2 + (row.isOdd ? radius : 0),
          row * radius + radius,
        );
        canvas
          ..drawCircle(at, radius, _fill(tones[(row + 1 + column) % 3]))
          ..drawCircle(at, radius - 1, _line(_yellow, 1.6))
          ..drawCircle(at, radius * 0.55, _line(_yellow, 1))
          ..drawCircle(at, 2.6, _fill(_cream));
      }
    }
    canvas.restore();
  }

  static Paint _fill(Color color) => Paint()..color = color;

  static Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  @override
  bool shouldRepaint(_CardPainter old) => old.design != design;
}
