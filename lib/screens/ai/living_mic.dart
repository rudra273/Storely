import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../services/ai/assist_voice.dart';
import '../../theme/app_colors.dart';

/// What the microphone shows. There are no words on screen; screen readers
/// still hear each step.
enum MicMood { waiting, listening, searching, adding, choosing, missed }

MicMood micMood(VoiceStage stage) => switch (stage) {
  VoiceStage.listening => MicMood.listening,
  VoiceStage.processing => MicMood.searching,
  _ => MicMood.waiting,
};

/// One microphone for chat and New Bill: rings follow the voice, items circle
/// while searching, drop in when added, fan out to choose, and it turns grey
/// and shakes when nothing was understood.
class LivingMic extends StatefulWidget {
  final MicMood mood;

  /// Loudness from 0 to 1. Repaints the rings only.
  final ValueListenable<double>? level;
  final double size;

  /// How far items travel around the mic; smaller near a screen edge.
  final double spread;
  final VoidCallback? onTap;
  final String? tooltip;
  const LivingMic({
    super.key,
    required this.mood,
    this.level,
    this.size = 72,
    this.spread = 1,
    this.onTap,
    this.tooltip,
  });

  /// Long enough to see that an item went in or was not understood.
  static const hold = Duration(milliseconds: 1000);

  @override
  State<LivingMic> createState() => _LivingMicState();
}

class _LivingMicState extends State<LivingMic>
    with SingleTickerProviderStateMixin {
  late final AnimationController clock = AnimationController.unbounded(
    vsync: this,
  );
  late MicMood mood = widget.mood;
  Timer? _next;
  double _since = 0, _voice = 0;
  bool _still = false;

  double get _t => _still ? 1.2 : clock.value - _since;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      clock.stop();
    } else if (!clock.isAnimating) {
      _run();
    }
  }

  // Counts seconds for as long as the mic is on screen.
  void _run() => unawaited(
    clock.animateTo(clock.value + 3600, duration: const Duration(hours: 1)),
  );

  @override
  void didUpdateWidget(LivingMic old) {
    super.didUpdateWidget(old);
    if (widget.mood == old.mood) return;
    _next?.cancel();
    final wait = mood == MicMood.adding && !_still
        ? LivingMic.hold.inMilliseconds - (_t * 1000).round()
        : 0;
    if (wait > 0) {
      _next = Timer(Duration(milliseconds: wait), () => setState(_show));
    } else {
      _show();
    }
  }

  void _show() {
    mood = widget.mood;
    _since = clock.value;
  }

  @override
  void dispose() {
    _next?.cancel();
    clock.dispose();
    super.dispose();
  }

  static double _ease(double v) =>
      1 - math.pow(1 - v.clamp(0.0, 1.0), 3).toDouble();

  Widget _place(double x, double y, double scale, double opacity, Widget w) =>
      Transform.translate(
        offset: Offset(x, y),
        child: Transform.scale(
          scale: scale,
          child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: w),
        ),
      );

  Widget _ring(double scale, double opacity) => _place(
    0,
    0,
    scale,
    1,
    DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.brandGold.withValues(alpha: opacity.clamp(0.0, 1.0)),
      ),
      child: SizedBox.square(dimension: widget.size),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final reach = widget.size / 72 * widget.spread;
    final item = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.labelOf(context),
      ),
      child: SizedBox.square(
        dimension: 30 * reach,
        child: Icon(
          Icons.inventory_2_outlined,
          size: 16 * reach,
          color: AppColors.surfaceOf(context),
        ),
      ),
    );
    return Semantics(
      container: true,
      liveRegion: true,
      label: switch (widget.mood) {
        MicMood.waiting => l.assistVoiceWaiting,
        MicMood.listening => l.assistVoiceListening,
        MicMood.searching => l.assistMicSearching,
        MicMood.adding => l.assistVoiceAdded,
        MicMood.choosing => l.assistMicChoose,
        MicMood.missed => l.assistNotCaught,
      },
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: clock,
          builder: (context, _) => _frame(reach, item),
        ),
      ),
    );
  }

  Widget _frame(double reach, Widget item) {
    final t = _t;
    final loud = mood == MicMood.listening && !_still
        ? widget.level?.value ?? 0
        : 0.0;
    // Rise quickly with the voice and fall softly after it.
    _voice += (loud - _voice) * (loud > _voice ? .45 : .12);
    var scale = 1.0, dx = 0.0, dy = 0.0;
    var icon = Icons.mic_rounded, color = AppColors.brandGold;
    final around = <Widget>[];
    switch (mood) {
      case MicMood.waiting:
        scale = 1 + .02 * math.sin(t * 2);
        around.add(_ring(1.12 + .06 * math.sin(t * 2), .22));
      case MicMood.listening:
        scale = 1 + _voice * .1;
        final calm = .05 * math.sin(t * 2);
        around
          ..add(_ring(1.16 + calm + _voice * .85, .16))
          ..add(_ring(1.08 + calm + _voice * .42, .3));
      case MicMood.searching:
        icon = Icons.search_rounded;
        dx = 4 * math.sin(t * 4);
        for (var i = 0; i < 3; i++) {
          final a = t * 2.6 + i * 2 * math.pi / 3;
          around.add(
            _place(
              60 * reach * math.cos(a),
              52 * reach * math.sin(a),
              .8,
              .35 + .65 * (math.sin(a) + 1) / 2,
              item,
            ),
          );
        }
      case MicMood.adding:
        final landed = t > .45;
        icon = landed ? Icons.check_rounded : Icons.receipt_long_rounded;
        if (landed) {
          final u = ((t - .45) / .5).clamp(0.0, 1.0);
          scale = 1 + .16 * (1 - u);
          around.add(_ring(1 + _ease(u) * .8, .35 * (1 - u)));
        }
      case MicMood.choosing:
        icon = Icons.touch_app_rounded;
        scale = .86;
        dy = 12 * reach;
        for (var i = 0; i < 3; i++) {
          final u = _ease((t - i * .1) / .45);
          final beat = 1 + .1 * math.max(0, math.sin(t * 3 - i * 1.1));
          around.add(
            _place(
              (i - 1) * 46 * reach * u,
              (i == 1 ? -62 : -54) * reach * u,
              beat,
              u,
              item,
            ),
          );
        }
      case MicMood.missed:
        icon = Icons.mic_off_rounded;
        color = AppColors.line;
        if (t < .6) dx = 9 * math.sin(t * 32) * (1 - t / .6);
    }
    final core = Material(
      shape: const CircleBorder(),
      color: color,
      child: IconButton(
        key: const ValueKey('voice-bill-mic'),
        tooltip: widget.tooltip,
        constraints: BoxConstraints.tight(Size.square(widget.size)),
        onPressed: widget.onTap,
        disabledColor: AppColors.onBrandGold,
        color: AppColors.onBrandGold,
        icon: Icon(icon, size: widget.size * .5),
      ),
    );
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          for (final w in around) IgnorePointer(child: w),
          _place(dx, dy, scale, 1, core),
          // The new item falls into the bill, in front of it.
          if (mood == MicMood.adding && t < .45)
            IgnorePointer(
              child: _place(
                0,
                -70 * reach * (1 - _ease(t / .45)),
                1 - .4 * _ease(t / .45),
                1,
                item,
              ),
            ),
        ],
      ),
    );
  }
}
