part of '../home_screen.dart';

/// The design's four-point Assist spark (used only for AI features), drawn
/// around ([cx], [cy]) with half-height [r].
Path _sparkPath(double cx, double cy, double r) {
  const a = 0.074, b = 0.263, c = 0.474, d = 0.2;
  return Path()
    ..moveTo(cx, cy - r)
    ..cubicTo(cx + a * r, cy - c * r, cx + b * r, cy - d * r, cx + r, cy)
    ..cubicTo(cx + b * r, cy + d * r, cx + a * r, cy + c * r, cx, cy + r)
    ..cubicTo(cx - a * r, cy + c * r, cx - b * r, cy + d * r, cx - r, cy)
    ..cubicTo(cx - b * r, cy - d * r, cx - a * r, cy - c * r, cx, cy - r)
    ..close();
}

class _SparkIcon extends StatelessWidget {
  final double size;
  final Color color;

  const _SparkIcon({required this.size, required this.color});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _SparkPainter(color));
}

class _SparkPainter extends CustomPainter {
  final Color color;

  const _SparkPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(_sparkPath(12, 12, 9.5), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter oldDelegate) => oldDelegate.color != color;
}

/// Start a voice bill from Home.
class _AssistBar extends StatefulWidget {
  final VoidCallback onTap;

  const _AssistBar({required this.onTap});

  @override
  State<_AssistBar> createState() => _AssistBarState();
}

class _AssistBarState extends State<_AssistBar> {
  Timer? _timer;
  int _hint = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 3800), (_) {
      if (mounted) setState(() => _hint = (_hint + 1) % 3);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (verb, example) = switch (_hint) {
      0 => (l10n.homeAssistAsk, l10n.homeAssistExample1),
      1 => (l10n.homeAssistAsk, l10n.homeAssistExample2),
      _ => (l10n.homeAssistAsk, l10n.homeAssistExample3),
    };
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      label: storelyAiEnabled
          ? l10n.homeAssistLabel
          : l10n.homeAssistPreviewLabel,
      child: Material(
        color: AppColors.ink900,
        shape: const StadiumBorder(),
        child: InkWell(
          key: const ValueKey('home-assist-bar'),
          onTap: widget.onTap,
          customBorder: const StadiumBorder(),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                child: Row(
                  children: [
                    const _SparkIcon(size: 20, color: AppColors.yellow500),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 350),
                        switchInCurve: _heroEase,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, 0.25),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        layoutBuilder: (current, previous) => Stack(
                          alignment: AlignmentDirectional.centerStart,
                          children: [...previous, ?current],
                        ),
                        child: Text.rich(
                          key: ValueKey(_hint),
                          TextSpan(
                            text: '$verb · ',
                            children: [
                              TextSpan(
                                text: example,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body.copyWith(
                            height: 1.3,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.yellow500,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.mic_rounded,
                        size: 20,
                        color: AppColors.ink900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Storely AI banner: lavender gradient, violet label,
/// receipt-and-sparkles picture and a dismiss ×. Violet is used only here.
class _AiBanner extends StatelessWidget {
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _AiBanner({required this.onTap, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const violet = AppColors.aiViolet;
    final illustration = !AppText.isLarge(context);
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: AppRadius.xlRadius,
          gradient: const LinearGradient(
            begin: Alignment(-0.85, -1),
            end: Alignment(0.85, 1),
            colors: [AppColors.aiGradientStart, AppColors.aiGradientEnd],
          ),
        ),
        child: InkWell(
          key: const ValueKey('home-ai-banner'),
          onTap: onTap,
          borderRadius: AppRadius.xlRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 128),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 8, 18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: storelyAiEnabled
                              ? l10n.homeAiBannerLabel
                              : l10n.homeAiBannerPreviewLabel,
                          child: ExcludeSemantics(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const StorelyAiMark(size: 18),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        l10n.homeStorelyAi,
                                        style: AppText.label.copyWith(
                                          fontSize: 13,
                                          color: violet,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  storelyAiEnabled
                                      ? l10n.assistVoiceStart
                                      : l10n.homeBillByVoice,
                                  style: AppText.title2.copyWith(
                                    color: AppColors.ink900,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        storelyAiEnabled
                                            ? l10n.homeAssistExample1
                                            : l10n.homePreview,
                                        style: AppText.callout.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: violet,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                      color: violet,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (illustration) ...[
                        const SizedBox(width: AppSpacing.sm),
                        const Padding(
                          padding: EdgeInsets.only(right: 24),
                          child: ExcludeSemantics(
                            child: CustomPaint(
                              size: Size(132, 104),
                              painter: _AssistReceiptPainter(),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    key: const ValueKey('home-ai-banner-dismiss'),
                    onPressed: onDismiss,
                    tooltip: l10n.homeHideBanner,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: violet,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Flat receipt-and-sparkles picture from the design (132 × 104).
class _AssistReceiptPainter extends CustomPainter {
  const _AssistReceiptPainter();

  void _rotated(Canvas canvas, double degrees, Offset pivot, VoidCallback f) {
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(degrees * math.pi / 180);
    canvas.translate(-pivot.dx, -pivot.dy);
    f();
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 132, size.height / 104);
    Paint fill(int argb) => Paint()..color = Color(argb);

    canvas.drawCircle(const Offset(80, 56), 42, fill(0xFFDCD6FF));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(80, 96), width: 80, height: 10),
      fill(0xB3C9C1FA),
    );
    _rotated(canvas, 10, const Offset(86, 57), () {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(58, 22, 56, 70),
          const Radius.circular(8),
        ),
        fill(0xFF6C4CE0),
      );
    });
    _rotated(canvas, -8, const Offset(72, 50), () {
      final receipt = Path()
        ..moveTo(48, 14)
        ..lineTo(96, 14)
        ..arcToPoint(const Offset(100, 18), radius: const Radius.circular(4))
        ..lineTo(100, 80);
      var x = 100.0;
      for (var i = 0; i < 7; i++) {
        x -= 7;
        receipt.lineTo(x, i.isEven ? 85 : 80);
      }
      receipt
        ..lineTo(x, 18)
        ..arcToPoint(Offset(x + 4, 14), radius: const Radius.circular(4))
        ..close();
      canvas.drawPath(receipt, fill(0xFFFFFFFF));
      final ink = Paint()
        ..color = const Color(0xFF8D7BF0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(
        Path()
          ..moveTo(56, 26)
          ..lineTo(68, 26)
          ..moveTo(56, 32)
          ..lineTo(68, 32)
          ..moveTo(56, 26)
          ..lineTo(60, 26)
          ..arcToPoint(const Offset(60, 36), radius: const Radius.circular(5))
          ..lineTo(56, 36)
          ..lineTo(64, 44)
          ..moveTo(58, 56)
          ..lineTo(86, 56)
          ..moveTo(58, 66)
          ..lineTo(78, 66),
        ink,
      );
    });
    canvas.drawPath(_sparkPath(30, 38, 16), fill(0xFF6C4CE0));
    canvas.drawPath(_sparkPath(108, 12.5, 10.5), fill(0xFF8D7BF0));
    canvas.drawPath(_sparkPath(104, 69, 17), fill(0xFFFFC21A));
  }

  @override
  bool shouldRepaint(_AssistReceiptPainter oldDelegate) => false;
}
