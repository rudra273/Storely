part of '../home_screen.dart';

/// Faces of the 3D Biller (sources: UI/image-style/biller-3d.html).
enum _BillerFace { open, blink, listen, happy }

String _billerAsset(_BillerFace face) =>
    'assets/pictures/biller/${face.name}.webp';

/// Start a voice bill from Home: the 3D Biller says an example in a bubble.
class _AssistBar extends StatefulWidget {
  final VoidCallback onTap;

  const _AssistBar({required this.onTap});

  @override
  State<_AssistBar> createState() => _AssistBarState();
}

class _AssistBarState extends State<_AssistBar> {
  /// One example: the Biller says it, rests, blinks once and rests again.
  static const _steps = [
    (_BillerFace.listen, 180),
    (_BillerFace.open, 120),
    (_BillerFace.listen, 180),
    (_BillerFace.open, 120),
    (_BillerFace.listen, 180),
    (_BillerFace.open, 1300),
    (_BillerFace.blink, 130),
    (_BillerFace.open, 1600),
  ];
  static const _smileStep = 5;

  Timer? _timer;
  int _hint = 0;
  int _step = 5;
  bool _still = false;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    for (final face in _BillerFace.values) {
      precacheImage(AssetImage(_billerAsset(face)), context);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _wait() {
    _timer = Timer(Duration(milliseconds: _steps[_step].$2), () {
      if (!mounted) return;
      final next = (_step + 1) % _steps.length;
      setState(() {
        _step = next;
        if (next == 0) _hint = (_hint + 1) % 3;
      });
      _wait();
    });
  }

  /// Smiles after the last example.
  _BillerFace get _face => _still
      ? _BillerFace.open
      : _step == _smileStep && _hint == 2
      ? _BillerFace.happy
      : _steps[_step].$1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final example = switch (_hint) {
      0 => l10n.homeAssistExample1,
      1 => l10n.homeAssistExample2,
      _ => l10n.homeAssistExample3,
    };

    return Semantics(
      button: true,
      label: storelyAiEnabled
          ? l10n.homeAssistLabel
          : l10n.homeAssistPreviewLabel,
      child: Material(
        color: AppColors.aiSoftOf(context),
        borderRadius: AppRadius.heroInsetRadius,
        child: InkWell(
          key: const ValueKey('home-assist-bar'),
          onTap: widget.onTap,
          borderRadius: AppRadius.heroInsetRadius,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    // A little taller than the row, so it peeks out on top.
                    SizedBox(
                      width: 60,
                      height: 48,
                      child: OverflowBox(
                        maxHeight: 60,
                        alignment: Alignment.bottomCenter,
                        child: Image.asset(
                          _billerAsset(_face),
                          width: 60,
                          height: 60,
                          filterQuality: FilterQuality.medium,
                          gaplessPlayback: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _BillerBubble(
                        title: l10n.homeAssistTitle,
                        example: example,
                        hint: _hint,
                        still: _still,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: AppColors.aiAvatarOf(context),
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.mic_rounded,
                        size: 22,
                        color: Colors.white,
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

/// What the Biller says: a title and an example that changes.
class _BillerBubble extends StatelessWidget {
  final String title;
  final String example;
  final int hint;
  final bool still;

  const _BillerBubble({
    required this.title,
    required this.example,
    required this.hint,
    required this.still,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfaceOf(context),
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(AppRadius.lg),
        topRight: Radius.circular(AppRadius.lg),
        bottomRight: Radius.circular(AppRadius.lg),
        bottomLeft: Radius.circular(AppSpacing.xs),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.callout.copyWith(
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: AppColors.labelOf(context),
            ),
          ),
          AnimatedSwitcher(
            duration: still ? Duration.zero : const Duration(milliseconds: 350),
            switchInCurve: _heroEase,
            layoutBuilder: (current, previous) => Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [...previous, ?current],
            ),
            child: Text(
              example,
              key: ValueKey(hint),
              maxLines: AppText.isLarge(context) ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.footnote.copyWith(
                height: 1.3,
                color: AppColors.aiVioletOf(context),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
