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
