import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// What Star, the face of Storely Analyst, shows.
enum AnalystMood { ready, listening, thinking, happy, asking, offline, limit }

/// Star: one yellow spark with eyes. Decorative: hidden from screen readers.
class AnalystFace extends StatefulWidget {
  final AnalystMood mood;
  final double size;

  /// False draws one still picture, for old answers and small buttons.
  final bool animate;

  const AnalystFace({
    super.key,
    this.mood = AnalystMood.ready,
    this.size = 28,
    this.animate = true,
  });

  @override
  State<AnalystFace> createState() => _AnalystFaceState();
}

class _AnalystFaceState extends State<AnalystFace>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController.unbounded(vsync: this);
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _run();
  }

  @override
  void didUpdateWidget(AnalystFace old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood || old.animate != widget.animate) _run();
  }

  /// Starts the seconds of this mood. Only listening and thinking go on; the
  /// others end at rest, so an idle page draws nothing.
  void _run() {
    _clock.stop();
    _clock.value = 0;
    if (_still || !widget.animate) return;
    final seconds = switch (widget.mood) {
      AnalystMood.listening || AnalystMood.thinking => 3600.0,
      AnalystMood.happy => 2.4,
      AnalystMood.asking => 4.8,
      AnalystMood.offline => 0.0,
      AnalystMood.ready || AnalystMood.limit => 14.4,
    };
    if (seconds == 0) return;
    unawaited(
      _clock.animateTo(
        seconds,
        duration: Duration(milliseconds: (seconds * 1000).round()),
      ),
    );
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _StarPainter(widget.mood, _clock),
      ),
    ),
  );
}

/// Paints Star in a 72-unit square.
class _StarPainter extends CustomPainter {
  final AnalystMood mood;
  final Animation<double> clock;

  _StarPainter(this.mood, this.clock) : super(repaint: clock);

  static const _center = Offset(36, 36);
  static const _waves = Color(0xFFF0AE00), _asleep = Color(0xFFC9CCD2);
  static final _shader = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFDC5C), Color(0xFFF7B000)],
  ).createShader(const Rect.fromLTWH(1, 1, 70, 70));

  static final _body = Path()
    ..moveTo(36, 7)
    ..cubicTo(40.4, 20.5, 51.5, 31.6, 65, 36)
    ..cubicTo(51.5, 40.4, 40.4, 51.5, 36, 65)
    ..cubicTo(31.6, 51.5, 20.5, 40.4, 7, 36)
    ..cubicTo(20.5, 31.6, 31.6, 20.5, 36, 7)
    ..close();

  /// 0 at the start, 1 half way through [period], then back to 0.
  double _swing(double period) =>
      (1 - math.cos(clock.value * 2 * math.pi / period)) / 2;

  static Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  void _eye(Canvas canvas, double x, double y, double height) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 6.2, height: height),
          const Radius.circular(3.1),
        ),
        Paint()..color = AppColors.ink900,
      );

  /// Two eyes drawn as curves: up for a smile, down for sleepy, flat for off.
  void _curves(Canvas canvas, double y, double width, double bend, double w) {
    final path = Path();
    for (final x in const [28.4, 43.6]) {
      path
        ..moveTo(x - width / 2, y)
        ..quadraticBezierTo(x, y + bend, x + width / 2, y);
    }
    canvas.drawPath(path, _line(AppColors.ink900, w));
  }

  void _transform(Canvas canvas) {
    var move = Offset.zero;
    var sx = 1.0, sy = 1.0, turn = 0.0;
    switch (mood) {
      case AnalystMood.ready || AnalystMood.limit:
        final s = _swing(3.6);
        sx += .03 * s;
        sy -= .03 * s;
      case AnalystMood.thinking:
        move = Offset(0, -3 * _swing(1.4));
      case AnalystMood.asking:
        turn = (7 + 4 * _swing(2.4)) * math.pi / 180;
      case AnalystMood.happy:
        // Crouch, hop, land, rest.
        final t = (clock.value / 2.4).clamp(0.0, 1.0);
        double bump(double from, double to) => t <= from || t >= to
            ? 0
            : math.sin((t - from) / (to - from) * math.pi);
        final squash = bump(0, .18) + .6 * bump(.4, .58), up = bump(.14, .44);
        move = Offset(0, -8 * up);
        sx += .08 * squash - .04 * up;
        sy += -.1 * squash + .05 * up;
      case AnalystMood.listening || AnalystMood.offline:
        break;
    }
    canvas
      ..translate(_center.dx + move.dx, _center.dy + move.dy)
      ..rotate(turn)
      ..scale(sx, sy)
      ..translate(-_center.dx, -_center.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 72);
    if (mood == AnalystMood.listening) {
      final waves = Path()
        ..moveTo(3, 17)
        ..relativeQuadraticBezierTo(-6, 7, -6, 15)
        ..moveTo(69, 17)
        ..relativeQuadraticBezierTo(6, 7, 6, 15);
      canvas.drawPath(
        waves,
        _line(_waves.withValues(alpha: 1 - .75 * _swing(.8)), 3.4),
      );
    }
    canvas.save();
    _transform(canvas);
    final fill = Paint();
    if (mood == AnalystMood.offline) {
      fill.color = _asleep;
    } else {
      fill.shader = _shader;
    }
    canvas.drawPath(_body, fill);
    canvas.drawPath(
      _body,
      fill
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeJoin = StrokeJoin.round,
    );
    switch (mood) {
      case AnalystMood.ready:
        // A quick blink every four seconds.
        final blink = (clock.value % 4 - 3.84).abs();
        final open = blink < .16 ? .1 + .9 * blink / .16 : 1.0;
        _eye(canvas, 28.4, 35.5, math.max(3, 14.5 * open));
        _eye(canvas, 43.6, 35.5, math.max(3, 14.5 * open));
      case AnalystMood.listening:
        _eye(canvas, 28.4, 35.5, 16);
        _eye(canvas, 43.6, 35.5, 16);
      case AnalystMood.thinking:
        final look = 2.5 * math.sin(clock.value * 2 * math.pi / 1.4);
        _eye(canvas, 28.4 + look, 32, 10);
        _eye(canvas, 43.6 + look, 32, 10);
      case AnalystMood.asking:
        _eye(canvas, 28.4, 35.5, 14.5);
        _eye(canvas, 43.6, 32.5, 9.5);
      case AnalystMood.happy:
        _curves(canvas, 37.5, 9.8, -8.5, 3.4);
      case AnalystMood.offline:
        _curves(canvas, 36, 6.8, 0, 3.6);
      case AnalystMood.limit:
        _curves(canvas, 34.5, 8.8, 4.6, 3.4);
    }
    canvas.restore();
    if (mood == AnalystMood.limit) {
      final z = Path()
        ..moveTo(62, 5)
        ..relativeLineTo(7, 0)
        ..relativeLineTo(-7, 8)
        ..relativeLineTo(7, 0);
      canvas.drawPath(z, _line(AppColors.ink500, 2.4));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.mood != mood;
}
