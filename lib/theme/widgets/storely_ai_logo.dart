import 'package:flutter/material.dart';

import '../app_colors.dart';

/// The Storely AI mark (UI/claude-designs/storely-ai-logo.svg): a yellow tile
/// with a large ink four-point spark and a small white spark at the top right.
/// Yellow only, never violet. Decorative: hidden from screen readers.
class StorelyAiMark extends StatelessWidget {
  final double size;

  const StorelyAiMark({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: const StorelyAiMarkPainter(),
    ),
  );
}

/// Paints the mark into its square, in the SVG's 56-unit tile (x and y 4–60).
class StorelyAiMarkPainter extends CustomPainter {
  /// The tile behind the sparks; false draws only the sparks.
  final bool tile;

  const StorelyAiMarkPainter({this.tile = true});

  static const _tileTop = Color(0xFFFFD84D);

  /// The big spark: "M30 13c1.3 9.4 4.6 13.4 16 16 …".
  static Path bigSpark() => Path()
    ..moveTo(30, 13)
    ..relativeCubicTo(1.3, 9.4, 4.6, 13.4, 16, 16)
    ..relativeCubicTo(-11.4, 2.6, -14.7, 6.6, -16, 16)
    ..relativeCubicTo(-1.3, -9.4, -4.6, -13.4, -16, -16)
    ..relativeCubicTo(11.4, -2.6, 14.7, -6.6, 16, -16)
    ..close();

  /// The small spark: "M47 9c.5 3.6 1.8 5.2 6 6 …".
  static Path smallSpark() => Path()
    ..moveTo(47, 9)
    ..relativeCubicTo(.5, 3.6, 1.8, 5.2, 6, 6)
    ..relativeCubicTo(-4.2, .8, -5.5, 2.4, -6, 6)
    ..relativeCubicTo(-.5, -3.6, -1.8, -5.2, -6, -6)
    ..relativeCubicTo(4.2, -.8, 5.5, -2.4, 6, -6)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 56;
    canvas
      ..save()
      ..scale(scale)
      ..translate(-4, -4);
    if (tile) {
      const rect = Rect.fromLTWH(4, 4, 56, 56);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(18)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_tileTop, AppColors.yellow600],
          ).createShader(rect),
      );
    }
    canvas.drawPath(bigSpark(), Paint()..color = AppColors.ink900);
    final small = smallSpark();
    canvas
      ..drawPath(small, Paint()..color = Colors.white)
      ..drawPath(
        small,
        Paint()
          ..color = AppColors.ink900
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(StorelyAiMarkPainter old) => old.tile != tile;
}

/// The wordmark: the mark, "Storely" in ink, then "AI" in ink on a yellow
/// pill. Read by screen readers as "Storely AI".
class StorelyAiWordmark extends StatelessWidget {
  /// Height of the mark; the text scales with it and with the text scale.
  final double size;

  /// On an ink background: "Storely" in white ("AI" stays ink on yellow).
  final bool onDark;

  const StorelyAiWordmark({super.key, this.size = 22, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: size * 0.68,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.2,
      color: AppColors.ink900,
      height: 1.2,
    );
    return Semantics(
      label: 'Storely AI',
      excludeSemantics: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          StorelyAiMark(size: size),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Storely ',
                  style: onDark ? style.copyWith(color: Colors.white) : null,
                ),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: AppColors.yellow500,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('AI', style: style),
                  ),
                ),
              ],
            ),
            style: style,
          ),
        ],
      ),
    );
  }
}
