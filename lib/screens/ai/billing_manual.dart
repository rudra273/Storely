import 'package:flutter/material.dart';

import '../../config/features.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_theme.dart';
import 'biller_avatar.dart';

/// How New Bill works, on three tabs. The voice tab is only there with AI.
class BillingManualScreen extends StatelessWidget {
  const BillingManualScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tabs = [
      if (storelyAiEnabled) (l.manualVoice, _voice(l)),
      (l.items, _items(l)),
      (l.bill, _bill(l)),
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: AppColors.backgroundOf(context),
        appBar: AppBar(
          title: Text(l.manual),
          bottom: TabBar(
            labelColor: AppColors.labelOf(context),
            unselectedLabelColor: AppColors.secondaryLabelOf(context),
            indicatorColor: AppColors.brandGold,
            tabs: [for (final (title, _) in tabs) Tab(text: title)],
          ),
        ),
        body: TabBarView(
          children: [
            for (final (title, parts) in tabs)
              ListView(
                key: PageStorageKey(title),
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xxxl + MediaQuery.paddingOf(context).bottom,
                ),
                children: parts,
              ),
          ],
        ),
      ),
    );
  }

  static String _menu(String name) => '⋮ → $name';

  List<Widget> _voice(AppLocalizations l) => [
    const _Hero(),
    _Steps(l.manualStart, [l.manualStart1, l.manualStart2, l.manualStart3]),
    _Part(l.manualSay, [
      _Row(
        '“2 kilo atta, 4 soap”',
        l.manualSayAdd,
        icon: Icons.check_rounded,
        color: AppColors.successDark,
      ),
      _Row(
        '“Atta 3 kilo kar do”',
        l.manualSayChange,
        icon: Icons.edit_rounded,
        color: AppColors.brandGold,
      ),
      _Row(
        '“1 kilo atta hata do”',
        l.manualSayReduce,
        icon: Icons.remove_rounded,
        color: AppColors.brandGold,
      ),
      _Row(
        '“Soap hata do”',
        l.manualSayRemove,
        icon: Icons.close_rounded,
        color: AppColors.dangerDark,
      ),
      _Row(
        '“Ramesh ke naam se”',
        l.manualSayParty,
        icon: Icons.person_outline_rounded,
        color: AppColors.successDark,
      ),
    ]),
    _Part(l.manualMic, [
      _Row(l.billerStateOff, l.manualMicOff, mood: BillerMood.off),
      _Row(
        l.billerStateListening,
        l.manualMicListening,
        mood: BillerMood.listening,
      ),
      _Row(l.billerStateWorking, l.manualMicWorking, mood: BillerMood.working),
      _Row(l.billerStateOffline, l.manualMicOffline, mood: BillerMood.offline),
    ]),
    _Part(l.manualGood, [
      _Row(l.manualNoSave, l.manualNoSaveHint, icon: Icons.check_rounded),
      _Row(
        l.manualUnclear,
        l.manualUnclearHint,
        icon: Icons.help_outline_rounded,
      ),
      _Row(l.manualWrong, l.manualWrongHint, icon: Icons.undo_rounded),
      _Row(l.manualAvatar, _menu(l.avatar), icon: Icons.face_rounded),
      _Row(l.manualDaily, l.manualDailyHint, icon: Icons.schedule_rounded),
      _Row(
        l.manualPrivacy,
        l.manualPrivacyHint,
        icon: Icons.lock_outline_rounded,
      ),
    ]),
    _Part(l.manualLanguage, [
      _Row(
        l.manualLanguageHint,
        _menu(l.billingSettings),
        icon: Icons.translate_rounded,
      ),
    ]),
  ];

  List<Widget> _items(AppLocalizations l) => [
    _Part(l.addItems, [
      if (storelyAiEnabled)
        _Row(l.manualSpeak, l.manualSpeakHint, icon: Icons.mic_rounded),
      _Row(l.search, l.billItemSearchHelp, icon: Icons.search_rounded),
      _Row(l.manualScan, l.manualScanHint, icon: Icons.qr_code_scanner_rounded),
    ]),
    _Part(l.manualChange, [
      _Row(l.manualQuantity, l.manualQuantityHint, icon: Icons.add_rounded),
      _Row(l.delete, l.manualDeleteHint, icon: Icons.delete_outline_rounded),
    ]),
    _Part(l.manualStock, [
      _Row(
        l.manualOversell,
        l.manualOversellHint,
        icon: Icons.inventory_2_outlined,
      ),
    ]),
  ];

  List<Widget> _bill(AppLocalizations l) => [
    _Steps(l.manualFinish, [l.manualFinish1, l.manualFinish2, l.manualFinish3]),
    _Part(l.manualBefore, [
      _Row(l.manualDraft, l.manualDraftHint, icon: Icons.check_rounded),
      _Row(
        l.holdBill,
        l.manualHoldHint(_menu(l.holdBill)),
        icon: Icons.pause_circle_outline_rounded,
      ),
    ]),
    _Part(l.manualAfter, [
      _Row(l.manualFixed, l.manualFixedHint, icon: Icons.lock_outline_rounded),
      _Row(l.manualMistake, l.manualMistakeHint, icon: Icons.undo_rounded),
    ]),
  ];
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.xl),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      borderRadius: AppRadius.heroRadius,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: AppColors.aiAvatar,
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Storely Biller',
                style: AppText.title2.copyWith(color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.l10n.manualVoiceIntro,
                style: AppText.body.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
        if (!AppText.isLarge(context))
          const Icon(Icons.graphic_eq_rounded, size: 48, color: Colors.white),
      ],
    ),
  );
}

class _Title extends StatelessWidget {
  final String text;
  const _Title(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: AppText.title3.copyWith(color: AppColors.labelOf(context)),
      ),
    ),
  );
}

/// Numbered steps: side by side, or one below the other with large text.
class _Steps extends StatelessWidget {
  final String title;
  final List<String> steps;
  const _Steps(this.title, this.steps);

  @override
  Widget build(BuildContext context) {
    final large = AppText.isLarge(context);
    Widget number(int n) => CircleAvatar(
      radius: 14,
      backgroundColor: AppColors.aiSoftOf(context),
      child: Text(
        '$n',
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
        style: AppText.callout.copyWith(
          color: AppColors.aiVioletOf(context),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final style = AppText.callout.copyWith(color: AppColors.labelOf(context));
    final cards = [
      for (final (i, step) in steps.indexed)
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: large
              ? Row(
                  children: [
                    number(i + 1),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(step, style: style)),
                  ],
                )
              : Column(
                  children: [
                    number(i + 1),
                    const SizedBox(height: AppSpacing.sm),
                    Text(step, style: style, textAlign: TextAlign.center),
                  ],
                ),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Title(title),
          if (large)
            for (final card in cards)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: card,
              )
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, card) in cards.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(child: card),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Part extends StatelessWidget {
  final String title;
  final List<_Row> rows;
  const _Part(this.title, this.rows);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(title),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0)
                  Divider(height: 1, color: AppColors.separatorOf(context)),
                row,
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// One line of help, led by the chosen avatar, a coloured sign or an icon.
class _Row extends StatelessWidget {
  final String title, detail;
  final IconData? icon;
  final Color? color;
  final BillerMood? mood;
  const _Row(this.title, this.detail, {this.icon, this.color, this.mood});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 60),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          if (mood case final mood?)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: ValueListenableBuilder(
                valueListenable: BillerAvatar.current,
                builder: (_, avatar, _) => BillerAvatarView(
                  avatar: avatar,
                  mood: mood,
                  size: 44,
                  plain: avatar == BillerAvatar.round,
                ),
              ),
            )
          else if (color case final color?)
            CircleAvatar(
              radius: 16,
              backgroundColor: color,
              child: Icon(icon, size: 19, color: AppColors.ink900),
            )
          else
            Icon(icon, size: 22, color: AppColors.secondaryLabelOf(context)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.headline.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
                Text(
                  detail,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
