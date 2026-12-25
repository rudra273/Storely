import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';

/// Who listens on New Bill. The name is saved, so never rename a value.
enum BillerAvatar {
  round,
  billBot,
  foldedBill,
  dot,
  paperBag;

  static const _key = 'storely_biller_avatar';

  /// The avatar chosen on this phone.
  static final current = ValueNotifier(round);

  static Future<void> load() async {
    final saved = (await SharedPreferences.getInstance()).getString(_key);
    current.value = values.asNameMap()[saved] ?? round;
  }

  static Future<void> choose(BillerAvatar avatar) async {
    current.value = avatar;
    await (await SharedPreferences.getInstance()).setString(_key, avatar.name);
  }

  String label(AppLocalizations l) => switch (this) {
    round => l.avatarDefault,
    billBot => l.avatarBillBot,
    foldedBill => l.avatarFoldedBill,
    dot => l.avatarDot,
    paperBag => l.avatarPaperBag,
  };

  /// Size on the bill page.
  double get size => this == round ? 60 : 68;
}

/// What the avatar shows.
enum BillerMood { off, listening, working, happy, asking, offline }

/// Draws one avatar. All movement is inside it: it follows the voice while
/// listening and looks around while the AI works.
class BillerAvatarView extends StatefulWidget {
  final BillerAvatar avatar;
  final BillerMood mood;

  /// Loudness from 0 to 1. Without it the avatar shows a sample voice.
  final ValueListenable<double>? level;
  final double size;

  /// Leaves out badges, side waves and shadow.
  final bool plain;

  const BillerAvatarView({
    super.key,
    required this.avatar,
    required this.mood,
    required this.size,
    this.level,
    this.plain = false,
  });

  @override
  State<BillerAvatarView> createState() => _BillerAvatarViewState();
}

class _BillerAvatarViewState extends State<BillerAvatarView>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController.unbounded(vsync: this);
  double _voice = 0;
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _run();
  }

  @override
  void didUpdateWidget(BillerAvatarView old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood || old.avatar != widget.avatar) _run();
  }

  /// Starts the seconds of this mood. A mood that ends stops the clock, so an
  /// idle bill page draws nothing.
  void _run() {
    _clock.stop();
    _clock.value = 0;
    if (_still) return;
    final seconds = switch (widget.mood) {
      BillerMood.offline => 1,
      BillerMood.off => widget.avatar == BillerAvatar.round ? 1 : 11,
      BillerMood.happy when widget.avatar != BillerAvatar.round => 2,
      _ => 3600,
    };
    unawaited(
      _clock.animateTo(
        seconds.toDouble(),
        duration: Duration(seconds: seconds),
      ),
    );
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _Colors(
      body: AppColors.aiAvatarOf(context),
      line: AppColors.aiVioletOf(context),
      soft: AppColors.warningSoftOf(context),
      warning: AppColors.warningOf(context),
    );
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _clock,
          builder: (context, _) {
            final t = _still ? 1.2 : _clock.value;
            if (widget.mood != BillerMood.off &&
                widget.mood != BillerMood.offline) {
              final loud = _still
                  ? .4
                  : widget.level?.value ??
                        .45 + .3 * math.sin(t * 7) * math.sin(t * 2.3);
              // Rise quickly with the voice and fall softly after it.
              _voice += (loud - _voice) * (loud > _voice ? .45 : .12);
            }
            return CustomPaint(
              size: Size.square(widget.size),
              painter: _AvatarPainter(
                avatar: widget.avatar,
                mood: widget.mood,
                plain: widget.plain,
                still: _still,
                colors: colors,
                t: t,
                voice: _voice,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Colors {
  final List<Color> body;
  final Color line, soft, warning;
  const _Colors({
    required this.body,
    required this.line,
    required this.soft,
    required this.warning,
  });
}

enum _Eye { pill, page, dome, square }

/// Where the face of a character sits, in a 72 × 72 picture.
class _Face {
  final _Eye eye;
  final double y, gap;

  /// Height of the mouth; none when null.
  final double? mouth;
  final bool sharp;
  const _Face(this.eye, this.y, this.gap, {this.mouth, this.sharp = false});

  static const of = {
    BillerAvatar.billBot: _Face(_Eye.pill, 26, 10, mouth: 42),
    BillerAvatar.foldedBill: _Face(_Eye.page, 36, 10.5, sharp: true),
    BillerAvatar.dot: _Face(_Eye.dome, 33, 11.5),
    BillerAvatar.paperBag: _Face(_Eye.square, 30, 10.5, mouth: 47),
  };
}

class _AvatarPainter extends CustomPainter {
  final BillerAvatar avatar;
  final BillerMood mood;
  final bool plain, still;
  final _Colors colors;
  final double t, voice;

  const _AvatarPainter({
    required this.avatar,
    required this.mood,
    required this.plain,
    required this.still,
    required this.colors,
    required this.t,
    required this.voice,
  });

  static const _gold = AppColors.brandGold;
  static const _lilac = Color(0xFFC9BEFF);
  static const _alert = AppColors.warning;

  @override
  bool shouldRepaint(_AvatarPainter old) => true;

  /// 0 → 1 → 0 once every [seconds].
  double _beat(double seconds) =>
      still ? 0 : (1 - math.cos(2 * math.pi * t / seconds)) / 2;

  static double _ease(double v) =>
      1 - math.pow(1 - v.clamp(0.0, 1.0), 3).toDouble();

  Paint _body(Rect bounds) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors.body,
    ).createShader(bounds);

  void _text(
    Canvas canvas,
    String text,
    Offset center,
    double size,
    Color color, {
    String? family,
    String? package,
  }) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          package: package,
          fontSize: size,
          height: 1,
          fontWeight: family == null ? FontWeight.w700 : null,
          color: color,
        ),
      ),
    )..layout();
    painter.paint(canvas, center - painter.size.center(Offset.zero));
    painter.dispose();
  }

  void _icon(Canvas canvas, IconData icon, Offset at, double size, Color c) =>
      _text(
        canvas,
        String.fromCharCode(icon.codePoint),
        at,
        size,
        c,
        family: icon.fontFamily,
        package: icon.fontPackage,
      );

  @override
  void paint(Canvas canvas, Size size) {
    final face = _Face.of[avatar];
    canvas.save();
    if (face == null) {
      canvas.scale(size.width / 60);
      _round(canvas);
    } else {
      canvas.scale(size.width / 72);
      _character(canvas, face);
    }
    canvas.restore();
  }

  // ── The round mic, 60 × 60 ──

  void _round(Canvas canvas) {
    const c = Offset(30, 30);
    final bounds = Rect.fromCircle(center: c, radius: 30);
    if (mood == BillerMood.offline) {
      canvas
        ..drawCircle(c, 30, Paint()..color = colors.soft)
        ..drawCircle(
          c,
          29,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = colors.warning,
        );
      _icon(canvas, Icons.wifi_off_rounded, c, 27, colors.warning);
      return;
    }
    if (!plain) {
      canvas.drawCircle(
        c + const Offset(0, 4),
        29,
        Paint()
          ..color = AppColors.aiAvatar.last.withValues(alpha: .3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    final working = mood == BillerMood.working;
    if (mood != BillerMood.off && !working && !plain) {
      final ring = Paint()..color = colors.line.withValues(alpha: .16);
      canvas
        ..drawCircle(c, 34 + voice * 11, ring)
        ..drawCircle(c, 32 + voice * 5, ring);
    }
    canvas.drawCircle(c, 30, _body(bounds));
    if (working) {
      // A light runs round the edge.
      canvas
        ..drawCircle(
          c,
          30,
          Paint()
            ..shader = SweepGradient(
              colors: [
                _lilac.withValues(alpha: 0),
                _lilac.withValues(alpha: 0),
                _lilac,
                Colors.white,
                _gold,
                _gold.withValues(alpha: 0),
              ],
              stops: const [0, .45, .72, .88, .96, 1],
              transform: GradientRotation(2 * math.pi * t / 1.3),
            ).createShader(bounds),
        )
        ..drawCircle(c, 27, _body(bounds));
    }
    // What is inside grows in when it changes.
    canvas
      ..save()
      ..translate(30, 30)
      ..scale(still ? 1 : .5 + .5 * _ease(t / .26));
    if (mood == BillerMood.off) {
      _icon(canvas, Icons.mic_rounded, Offset.zero, 27, Colors.white);
    } else if (working) {
      final turn = still ? 0.0 : t / 1.3 % 1;
      _star(
        canvas,
        const Offset(-3.5, 2.5),
        25 * (1 - .28 * _beat(1.3)),
        turn * math.pi / 2,
      );
      _star(canvas, const Offset(11, -11), 12 * (.4 + .75 * _beat(1.3)), 0);
    } else {
      final bar = Paint()..color = Colors.white;
      for (var i = 0; i < 5; i++) {
        final own = still ? .8 : .7 + .3 * math.sin(t * (9 + i * 2.3) + i * 2);
        final height = 28 * math.max<double>(.2, voice * own);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset((i - 2) * 7, 0),
              width: 4,
              height: height,
            ),
            const Radius.circular(2),
          ),
          bar,
        );
      }
    }
    canvas.restore();
  }

  static final _starPath = Path()
    ..moveTo(0, -12)
    ..cubicTo(.9, -4.5, 4.5, -.9, 12, 0)
    ..cubicTo(4.5, .9, .9, 4.5, 0, 12)
    ..cubicTo(-.9, 4.5, -4.5, .9, -12, 0)
    ..cubicTo(-4.5, -.9, -.9, -4.5, 0, -12)
    ..close();

  void _star(Canvas canvas, Offset at, double size, double angle) => canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(angle)
    ..scale(size / 24)
    ..drawPath(_starPath, Paint()..color = Colors.white)
    ..restore();

  // ── The characters, 72 × 72 ──

  /// A paper edge: [steps] lines going down and up by [rise].
  static void _zigzag(Path path, int steps, double dx, double rise) {
    for (var i = 0; i < steps; i++) {
      path.relativeLineTo(dx, i.isEven ? rise : -rise);
    }
  }

  static final _bodies = {
    BillerAvatar.billBot: () {
      final p = Path()..moveTo(9, 10);
      _zigzag(p, 12, 4.5, -4);
      p.relativeLineTo(0, 52);
      _zigzag(p, 12, -4.5, 4);
      return p..close();
    }(),
    BillerAvatar.foldedBill: () {
      final p = Path()
        ..moveTo(12, 15)
        ..arcToPoint(const Offset(21, 6), radius: const Radius.circular(9))
        ..lineTo(46, 6)
        ..lineTo(61, 21)
        ..lineTo(61, 62);
      _zigzag(p, 8, -6.125, 5);
      return p..close();
    }(),
    BillerAvatar.dot: Path()
      ..moveTo(37, 5)
      ..cubicTo(54, 4, 67, 16, 68, 34)
      ..cubicTo(69, 53, 56, 67, 37, 67)
      ..cubicTo(17, 67, 4, 55, 4, 37)
      ..cubicTo(4, 19, 18, 6, 37, 5)
      ..close(),
    BillerAvatar.paperBag: () {
      final p = Path()..moveTo(12, 12);
      _zigzag(p, 8, 6, -5);
      return p
        ..lineTo(60, 61)
        ..arcToPoint(const Offset(54, 67), radius: const Radius.circular(6))
        ..lineTo(18, 67)
        ..arcToPoint(const Offset(12, 61), radius: const Radius.circular(6))
        ..close();
    }(),
  };

  static final _fold = Path()
    ..moveTo(46, 6)
    ..lineTo(46, 15)
    ..arcToPoint(
      const Offset(52, 21),
      radius: const Radius.circular(6),
      clockwise: false,
    )
    ..lineTo(61, 21)
    ..close();

  static final _bagBase = Path()
    ..moveTo(12, 56)
    ..lineTo(60, 56)
    ..lineTo(60, 61)
    ..arcToPoint(const Offset(54, 67), radius: const Radius.circular(6))
    ..lineTo(18, 67)
    ..arcToPoint(const Offset(12, 61), radius: const Radius.circular(6))
    ..close();

  static final _eyes = {
    _Eye.pill: Path()
      ..addRRect(
        RRect.fromLTRBR(-3.4, -7.5, 3.4, 7.5, const Radius.circular(3.4)),
      ),
    _Eye.square: Path()
      ..addRRect(RRect.fromLTRBR(-5, -5, 5, 5, const Radius.circular(3))),
    _Eye.page: Path()
      ..moveTo(-4.8, -6.5)
      ..lineTo(1.3, -6.5)
      ..lineTo(4.8, -3)
      ..lineTo(4.8, 6.5)
      ..lineTo(-4.8, 6.5)
      ..close(),
    _Eye.dome: Path()
      ..addRRect(
        RRect.fromLTRBAndCorners(
          -6,
          -7.5,
          6,
          7,
          topLeft: const Radius.elliptical(6, 7.5),
          topRight: const Radius.elliptical(6, 7.5),
          bottomLeft: const Radius.circular(1.5),
          bottomRight: const Radius.circular(1.5),
        ),
      ),
  };

  /// Moves the whole character around its feet.
  void _pose(Canvas canvas) {
    var dy = 0.0, sx = 1.0, sy = 1.0, turn = 0.0;
    switch (mood) {
      case BillerMood.off:
        sx = 1 + .02 * _beat(3.6);
        sy = 1 - .035 * _beat(3.6);
      case BillerMood.listening:
        turn = still ? 0 : 6 * _beat(2.8) - 3;
      case BillerMood.working:
        dy = -2.5 * _beat(.7);
      case BillerMood.happy:
        // Two small hops: squeeze, jump, land.
        final u = still || t >= 1.5 ? 0.0 : t / .75 % 1;
        double at(double squeezed, double up) => u < .2
            ? squeezed * u / .2
            : u < .55
            ? squeezed + (up - squeezed) * (u - .2) / .35
            : up * (1 - (u - .55) / .45);
        dy = at(0, -9);
        sx = 1 + at(.08, -.04);
        sy = 1 + at(-.12, .05);
      case BillerMood.asking:
        turn = 7 + 3 * _beat(2.4);
        dy = -2 * _beat(2.4);
      case BillerMood.offline:
        dy = 2;
        sy = .96;
    }
    canvas
      ..translate(36, 60 + dy)
      ..rotate(turn * math.pi / 180)
      ..scale(sx, sy)
      ..translate(-36, -60);
  }

  void _character(Canvas canvas, _Face face) {
    if (mood == BillerMood.listening && !plain) _waves(canvas);
    canvas.save();
    _pose(canvas);
    _drawBody(canvas);
    _drawEyes(canvas, face);
    if (face.mouth case final y?) _drawMouth(canvas, y);
    canvas.restore();
    if (plain) return;
    if (mood == BillerMood.off) {
      final u = still ? .5 : t / 3.6 % 1;
      final alpha = u < .4 ? u / .4 : (u < .7 ? 1.0 : (1 - u) / .3);
      _text(
        canvas,
        'z',
        Offset(71 + 3 * math.max(0, u - .5), 3 + 6 - 11 * u),
        11,
        colors.line.withValues(alpha: t >= 10.8 ? 0 : alpha.clamp(0, 1)),
      );
      _badge(canvas, Colors.white, AppColors.aiViolet, icon: Icons.mic_rounded);
    } else if (mood == BillerMood.asking) {
      _badge(canvas, _alert, Colors.white);
    } else if (mood == BillerMood.offline) {
      _badge(canvas, _alert, Colors.white, icon: Icons.wifi_off_rounded);
    }
  }

  void _waves(Canvas canvas) {
    Paint line(double alpha) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = colors.line.withValues(alpha: alpha.clamp(0.0, 1.0));
    void pair(double x, double y, double bend, double height, Paint paint) {
      for (final (at, side) in [(-x, -1.0), (72 + x, 1.0)]) {
        canvas.drawPath(
          Path()
            ..moveTo(at, y)
            ..relativeQuadraticBezierTo(side * bend, height / 2, 0, height),
          paint,
        );
      }
    }

    pair(1, 28, 4, 16, line(.25 + voice * .75));
    pair(7, 23, 6, 26, line(voice * 1.4 - .5));
  }

  void _drawBody(Canvas canvas) {
    final path = _bodies[avatar]!;
    final fill = _body(path.getBounds());
    Paint edge(Paint from) => Paint()
      ..shader = from.shader
      ..color = from.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round;
    final gold = Paint()..color = _gold;
    final sways = avatar == BillerAvatar.dot || avatar == BillerAvatar.paperBag;
    canvas.save();
    if (sways && mood == BillerMood.working && !still) {
      final swing = 2 * _beat(1.4) - 1;
      canvas
        ..translate(36, 36)
        ..rotate(5 * swing * math.pi / 180)
        ..scale(1 - .03 * swing, 1 + .03 * swing)
        ..translate(-36, -36);
    }
    canvas.drawPath(path, fill);
    if (avatar != BillerAvatar.dot) canvas.drawPath(path, edge(fill));
    switch (avatar) {
      case BillerAvatar.billBot:
        final line = Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = _lilac;
        canvas
          ..drawLine(const Offset(17, 55), const Offset(37, 55), line)
          ..drawLine(
            const Offset(47, 55),
            const Offset(55, 55),
            line
              ..color = _gold
              ..strokeWidth = 3.5,
          );
      case BillerAvatar.foldedBill:
        canvas
          ..drawPath(_fold, gold)
          ..drawPath(_fold, edge(gold));
      case BillerAvatar.paperBag:
        canvas
          ..drawPath(_bagBase, gold)
          ..drawPath(_bagBase, edge(gold));
      case BillerAvatar.dot || BillerAvatar.round:
        break;
    }
    canvas.restore();
  }

  Paint _line(bool sharp) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.6
    ..strokeCap = sharp ? StrokeCap.butt : StrokeCap.round
    ..strokeJoin = sharp ? StrokeJoin.miter : StrokeJoin.round
    ..color = Colors.white;

  void _drawEyes(Canvas canvas, _Face face) {
    final line = _line(face.sharp);
    final y = face.y;
    void eye(double x, double sx, double sy) => canvas
      ..save()
      ..translate(x, y)
      ..scale(sx, sy)
      ..drawPath(_eyes[face.eye]!, Paint()..color = Colors.white)
      ..restore();
    for (final x in [36 - face.gap, 36 + face.gap]) {
      final left = x < 36;
      switch (mood) {
        case BillerMood.off:
          canvas.drawPath(
            face.sharp
                ? (Path()
                    ..moveTo(x - 6, y - 1)
                    ..relativeLineTo(0, 3.5)
                    ..relativeLineTo(12, 0)
                    ..relativeLineTo(0, -3.5))
                : (Path()
                    ..moveTo(x - 6, y - 1.5)
                    ..relativeQuadraticBezierTo(6, 8, 12, 0)),
            line,
          );
        case BillerMood.happy:
          canvas.drawPath(
            face.sharp
                ? (Path()
                    ..moveTo(x - 6, y + 3.5)
                    ..relativeLineTo(6, -7)
                    ..relativeLineTo(6, 7))
                : (Path()
                    ..moveTo(x - 6, y + 3)
                    ..relativeQuadraticBezierTo(6, -10, 12, 0)),
            line,
          );
        case BillerMood.offline:
          canvas.drawLine(Offset(x - 6, y), Offset(x + 6, y), line);
        case BillerMood.asking:
          eye(x, left ? 1.15 : .72, left ? 1.15 : .72);
        case BillerMood.working:
          final look = still ? 0.0 : 6 * _beat(1.5) - 3;
          canvas.save();
          canvas.translate(look, 1);
          eye(x, 1, 1);
          canvas.restore();
        case BillerMood.listening:
          final u = still ? 0.0 : t % 3.4 / 3.4;
          final blink = u < .92 ? 1.0 : .1 + .9 * ((u - .96).abs() / .04);
          eye(x, 1, blink * (.72 + voice * .45));
      }
    }
  }

  void _drawMouth(Canvas canvas, double y) {
    final fill = Paint()..color = Colors.white;
    final line = _line(false);
    Path open(double half, double depth) => Path()
      ..moveTo(-half, -3)
      ..lineTo(half, -3)
      ..quadraticBezierTo(half, depth - 3, 0, depth - 3)
      ..quadraticBezierTo(-half, depth - 3, -half, -3)
      ..close();
    canvas.save();
    canvas.translate(36, y);
    switch (mood) {
      case BillerMood.off:
        canvas.drawPath(
          Path()
            ..moveTo(-4, -1)
            ..relativeQuadraticBezierTo(4, 4, 8, 0),
          line,
        );
      case BillerMood.listening:
        // Opens with the voice.
        canvas
          ..scale(.85 + voice * .15, .3 + voice * .8)
          ..drawPath(open(6.5, 8), fill);
      case BillerMood.working:
        for (var i = 0; i < 3; i++) {
          final u = still ? .3 : (t - i * .15) / .9 % 1;
          final lit = u < .6 ? 1 - (u - .3).abs() / .3 : 0.0;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset((i - 1) * 6, 0),
                width: 3,
                height: 3,
              ),
              const Radius.circular(.8),
            ),
            Paint()..color = Colors.white.withValues(alpha: .35 + .65 * lit),
          );
        }
      case BillerMood.happy:
        canvas.drawPath(open(7, 8), fill);
      case BillerMood.asking:
        canvas.drawLine(const Offset(-3, 0), const Offset(4, 0), line);
      case BillerMood.offline:
        canvas.drawPath(
          Path()
            ..moveTo(-5, 2)
            ..relativeQuadraticBezierTo(5, -5, 10, 0),
          line,
        );
    }
    canvas.restore();
  }

  /// A small sign at the bottom right: an icon, or "?".
  void _badge(Canvas canvas, Color back, Color front, {IconData? icon}) {
    const at = Offset(62, 59);
    canvas
      ..drawCircle(
        at + const Offset(0, 1),
        13,
        Paint()
          ..color = AppColors.ink900.withValues(alpha: .25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..drawCircle(at, 13, Paint()..color = back);
    if (icon == null) {
      _text(canvas, '?', at, 17, front);
    } else {
      _icon(canvas, icon, at, 17, front);
    }
  }
}
