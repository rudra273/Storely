import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_theme.dart';
import 'biller_avatar.dart';

/// Lets the merchant choose who listens on New Bill. A tap saves the choice.
Future<void> showAvatarSheet(BuildContext context) => showAppOptionSheet<void>(
  context,
  title: context.l10n.avatarTitle,
  builder: (_) => const _AvatarChoice(),
);

class _AvatarChoice extends StatefulWidget {
  const _AvatarChoice();

  @override
  State<_AvatarChoice> createState() => _AvatarChoiceState();
}

class _AvatarChoiceState extends State<_AvatarChoice> {
  static const _moods = [
    BillerMood.listening,
    BillerMood.working,
    BillerMood.happy,
  ];
  int _turn = 0;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    // The big picture goes through its moods by itself.
    _timer = Timer.periodic(const Duration(milliseconds: 1900), (_) {
      if (!MediaQuery.disableAnimationsOf(context)) setState(() => _turn++);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _choose(BillerAvatar avatar) {
    setState(() => _turn = 2);
    unawaited(BillerAvatar.choose(avatar));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: BillerAvatar.current,
    builder: (context, chosen, _) {
      final l = context.l10n;
      final columns = AppText.isLarge(context) ? 1 : 3;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.avatarHint,
            style: AppText.body.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            height: 132,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.aiSoftOf(context),
              borderRadius: AppRadius.xlRadius,
            ),
            child: BillerAvatarView(
              avatar: chosen,
              mood: _moods[_turn % _moods.length],
              size: chosen == BillerAvatar.round ? 84 : 96,
              plain: true,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final avatar in BillerAvatar.values)
                  SizedBox(
                    width:
                        ((box.maxWidth - AppSpacing.sm * (columns - 1)) /
                                columns)
                            .floorToDouble(),
                    child: _Tile(
                      avatar: avatar,
                      chosen: avatar == chosen,
                      onTap: () => _choose(avatar),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const ValueKey('avatar-done'),
            onPressed: () => Navigator.pop(context),
            child: Text(l.done),
          ),
        ],
      );
    },
  );
}

class _Tile extends StatelessWidget {
  final BillerAvatar avatar;
  final bool chosen;
  final VoidCallback onTap;
  const _Tile({
    required this.avatar,
    required this.chosen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final violet = AppColors.aiVioletOf(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: chosen,
      child: Material(
        color: chosen ? AppColors.aiSoftOf(context) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.heroInsetRadius,
          side: BorderSide(
            width: 2,
            color: chosen ? violet : AppColors.cardBorderOf(context),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('avatar-${avatar.name}'),
          onTap: onTap,
          child: Stack(
            children: [
              Container(
                constraints: const BoxConstraints(minHeight: 104),
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    BillerAvatarView(
                      avatar: avatar,
                      // The round mic at rest is a mic; a character is awake.
                      mood: avatar == BillerAvatar.round
                          ? BillerMood.off
                          : BillerMood.listening,
                      size: 52,
                      plain: true,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      avatar.label(context.l10n),
                      textAlign: TextAlign.center,
                      style: AppText.callout.copyWith(
                        color: AppColors.labelOf(context),
                        fontWeight: chosen ? FontWeight.w700 : null,
                      ),
                    ),
                  ],
                ),
              ),
              if (chosen)
                PositionedDirectional(
                  end: 6,
                  top: 6,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 22,
                    color: violet,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
