part of 'storely_ai.dart';

Widget _tile(IconData icon) => Container(
  width: 28,
  height: 28,
  decoration: BoxDecoration(
    color: const Color(0xfffff2bb),
    borderRadius: BorderRadius.circular(9),
  ),
  child: Icon(icon, color: _ink, size: 17),
);
Widget _card(
  BuildContext context,
  Widget child, {
  double padding = 12,
  VoidCallback? tap,
  Color? color,
}) => Material(
  color: color ?? AppColors.surfaceOf(context),
  clipBehavior: Clip.antiAlias,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
    side: BorderSide(color: AppColors.cardBorderOf(context)),
  ),
  child: InkWell(
    onTap: tap,
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  ),
);
const _strong = TextStyle(
  fontSize: 13.5,
  fontWeight: FontWeight.w600,
  height: 1.28,
);
const _gap = SizedBox(height: 9);

/// Choices of an answer's Feedback menu. [_helpful] is saved with the message.
const _helpful = 'This was helpful', _report = 'report';

extension _ChatUi on _Chat {
  void menu() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Reply in', style: _strong)),
            for (final e in _languages.entries)
              ListTile(
                title: Text(e.value),
                trailing: language == e.key ? const Icon(Icons.check) : null,
                onTap: () {
                  update(() => language = e.key);
                  save();
                  Navigator.pop(ctx);
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.shield_outlined),
              title: const Text('What Storely AI can see'),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: AiNoticeText([
                  ...aiNoticeText(context.l10n),
                  ...stockerNoticeText(context.l10n),
                ]),
              ),
            ),
            if (access?.questionsLeft case final left?)
              ListTile(
                title: Text(
                  '${_questions(left, free: !access!.premium)} left today',
                ),
                subtitle: access!.premium
                    ? const Text('Shared by the owner and staff')
                    : null,
                onTap: access!.premium
                    ? null
                    : () {
                        Navigator.pop(ctx);
                        premium();
                      },
              ),
          ],
        ),
      ),
    ),
  );
  void premium() => showPremiumPromo(context, promo: PremiumPromoContext.ai);
  Widget chips(List<String> labels, {bool camera = false}) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            if (camera)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  labelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.photo_camera_outlined, size: 17),
                  label: const Text('Read a supplier bill'),
                  onPressed: busy ? null : attach,
                  shape: const StadiumBorder(),
                ),
              ),
            for (final q in labels)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  labelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                  visualDensity: VisualDensity.compact,
                  label: Text(q),
                  onPressed: busy ? null : () => ask(q),
                  shape: const StadiumBorder(),
                ),
              ),
          ],
        ),
      );
  Widget welcome() {
    final wide =
        MediaQuery.textScalerOf(context).scale(16) > 20 ||
        MediaQuery.sizeOf(context).width < 345;
    final suggestions = [
      (Icons.trending_up_rounded, _sales, 'SALES'),
      (Icons.inventory_2_outlined, _stock, 'STOCK'),
      (Icons.account_balance_wallet_outlined, _dues, 'DUES'),
      (Icons.receipt_long_outlined, _bill, 'MAKE A BILL'),
    ];
    Widget suggestion((IconData, String, String) s) => _card(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _tile(s.$1),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.$3,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .45,
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(s.$2, style: _strong),
        ],
      ),
      padding: 11,
      tap: () => ask(s.$2),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      children: [
        Row(
          children: [
            AnalystFace(
              mood: dictation == null
                  ? AnalystMood.ready
                  : AnalystMood.listening,
              size: 52,
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Text(
                'Namaste! How can I help today?',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                  height: 1.2,
                  letterSpacing: -.45,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'I know $shop’s sales, stock, customers and bills.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.3,
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
        _gap,
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in _languages.entries.skip(1))
              Material(
                shape: StadiumBorder(
                  side: BorderSide(color: AppColors.cardBorderOf(context)),
                ),
                color: language == e.key
                    ? _yellow
                    : AppColors.surfaceOf(context),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () {
                    update(() => language = language == e.key ? 'auto' : e.key);
                    save();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: language == e.key ? _ink : null,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < 4; i += wide ? 1 : 2) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: suggestion(suggestions[i])),
                if (!wide) ...[
                  const SizedBox(width: 8),
                  Expanded(child: suggestion(suggestions[i + 1])),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        chips([_top, _week], camera: true),
        const SizedBox(height: 2),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Recent',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(onPressed: history, child: const Text('See all  ›')),
          ],
        ),
        if (chats.isEmpty)
          Text(
            'Your recent conversations will appear here.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.secondaryLabelOf(context),
            ),
          )
        else
          _card(
            context,
            Column(
              children: [
                for (final c in chats.take(2)) _threadRow(c, () => select(c)),
              ],
            ),
            padding: 0,
          ),
      ],
    );
  }

  Widget composer() {
    final speaking = dictation;
    final l = context.l10n;
    final last = chat.messages.lastOrNull;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border(top: BorderSide(color: AppColors.cardBorderOf(context))),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...[
              if (last != null &&
                  !working &&
                  last['answer'] != null &&
                  last['kind'] != 'error')
                chips(switch (chipLanguage(last['q'])) {
                  'hi' => [
                    'आज की बिक्री',
                    'कौन सा स्टॉक कम है?',
                    'किसका उधार बाकी है?',
                  ],
                  'hinglish' => [
                    'Aaj ki sale kitni hui?',
                    'Stock kam hai kya?',
                    'Udhaar kiska baaki hai?',
                  ],
                  _ => [
                    for (final q in [_week, _stock, _dues])
                      if (q != last['q']) q,
                  ],
                }),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Read a supplier bill',
                    onPressed: busy ? null : attach,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.backgroundOf(context),
                      minimumSize: const Size.square(48),
                    ),
                    icon: const Icon(Icons.photo_camera_outlined),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: input,
                      style: const TextStyle(fontSize: 14),
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 1000,
                      enabled: !busy || speaking != null,
                      readOnly: speaking != null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: ask,
                      decoration: InputDecoration(
                        hintText: speaking != null
                            ? l.aiMicListening
                            : 'Ask anything',
                        counterText: '',
                        fillColor: AppColors.backgroundOf(context),
                        filled: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder(
                    valueListenable: input,
                    builder: (_, value, child) => asking != null
                        ? _circle(Icons.stop_rounded, 'Stop', stop, ink: true)
                        : speaking != null
                        ? _circle(
                            Icons.check_rounded,
                            l.aiMicFinish,
                            speaking.finish,
                          )
                        : hears && value.text.trim().isEmpty
                        ? _circle(
                            Icons.mic_rounded,
                            l.aiMicSpeak,
                            busy ? null : dictate,
                          )
                        : _circle(
                            Icons.arrow_upward,
                            'Send',
                            busy || value.text.trim().isEmpty
                                ? null
                                : () => ask(value.text),
                            ink: true,
                          ),
                  ),
                ],
              ),
              if (access case AiAccess(
                premium: false,
                questionsLeft: final left,
              ))
                TextButton(
                  onPressed: premium,
                  child: Text(
                    '${_questions(left, free: true)} left today · Premium',
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _circle(
    IconData icon,
    String tooltip,
    VoidCallback? tap, {
    bool ink = false,
  }) => IconButton.filled(
    tooltip: tooltip,
    onPressed: tap,
    style: IconButton.styleFrom(
      minimumSize: const Size.square(48),
      backgroundColor: ink ? _ink : _yellow,
      foregroundColor: ink ? _yellow : _ink,
    ),
    icon: Icon(icon),
  );

  Widget message(Json m) {
    final kind = m['kind'];
    final cards = [
      for (final c in m['cards'] as List? ?? const [])
        (c as Map).cast<String, dynamic>(),
    ];
    // Actions follow the cards the answer shows (or a voice/photo result).
    final kinds = {kind, for (final c in cards) c['kind']};
    final draftId = [
      m['id'],
      for (final c in cards) c['draft'],
    ].where(drafts.containsKey).firstOrNull;
    final draft = draftId == null ? null : drafts[draftId];
    final choiceId = [
      for (final c in cards) c['draft'],
    ].whereType<String>().where(choices.containsKey).firstOrNull;
    final unpaid = cards.any((c) => c['unpaid'] == true);
    final limit = kind == 'limit', offline = kind == 'offline';
    final answer = m['answer'] as String?;
    final early = m['early'] as List<Json>? ?? const <Json>[];
    final text = [
      answer,
      for (final c in [m, ...cards]) ...[
        c['title'],
        for (final r in c['rows'] ?? []) "${r['name']}  ${r['value']}",
        c['total'],
      ],
      m['ocr'],
    ].whereType<String>().join('\n');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xfffff2bb),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                        bottomRight: Radius.circular(6),
                        bottomLeft: Radius.circular(20),
                      ),
                    ),
                    child: Text(
                      m['q'],
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: _ink,
                      ),
                    ),
                  ),
                  if (m['spoken'] == true)
                    Text(
                      '🎤 Spoken · ${_languages[m['lang']] ?? _languages['hinglish']}',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
          if (limit || offline || answer != null || early.isNotEmpty) ...[
            const SizedBox(height: 14),
            _AnalystName(
              limit
                  ? AnalystMood.limit
                  : offline
                  ? AnalystMood.offline
                  : answer == null
                  ? AnalystMood.thinking
                  : choiceId != null
                  ? AnalystMood.asking
                  : identical(m, answered)
                  ? AnalystMood.happy
                  : AnalystMood.ready,
              animate: identical(m, chat.messages.last),
            ),
            _gap,
          ],
          if (limit || offline)
            _card(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    limit
                        ? switch (m['limit']) {
                            'voice' => 'Today’s voice turns are used',
                            'chat' => 'Today’s free AI chat is used',
                            _ => 'Today’s AI questions are used',
                          }
                        : 'No internet right now',
                    style: _strong,
                  ),
                  _gap,
                  Text(
                    limit
                        ? switch (m['limit']) {
                            'chat' =>
                              'Free includes a few new AI chats a day. You can continue today’s chats until midnight IST.',
                            _ =>
                              'They reset at midnight IST. Billing, items and reports keep working.',
                          }
                        : 'Storely AI needs internet. Bills, items and parties still work offline.',
                  ),
                  if (!limit || m['premium'] != true) ...[
                    _gap,
                    FilledButton(
                      onPressed: busy
                          ? null
                          : limit
                          ? premium
                          : () => retry(m),
                      child: Text(limit ? 'See Premium' : 'Try again'),
                    ),
                  ],
                ],
              ),
              color: limit && Theme.of(context).brightness == Brightness.light
                  ? const Color(0xfffffae6)
                  : null,
            ),
          for (final c in early) resultCard(c),
          if (answer != null) ...[
            SelectableText(
              answer,
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
            _gap,
            if (m.containsKey('title') || m['ocr'] != null) resultCard(m),
            for (final c in cards) resultCard(c),
            Wrap(
              spacing: 8,
              children: [
                if (kind == 'error' || kind == 'stopped')
                  OutlinedButton(
                    onPressed: busy ? null : () => retry(m),
                    child: const Text('Try again'),
                  ),
                if (kinds.contains('week') || kinds.contains('sales'))
                  OutlinedButton(
                    onPressed: () => go(const AnalyticsScreen()),
                    child: const Text('Open Reports'),
                  ),
                if (kinds.contains('dues') ||
                    kinds.contains('sales') ||
                    kinds.contains('bills'))
                  OutlinedButton(
                    onPressed: () => go(
                      BillsScreen(
                        initialUnpaidOnly: kinds.contains('dues') || unpaid,
                      ),
                    ),
                    child: Text(
                      kinds.contains('dues') || unpaid
                          ? 'Open unpaid bills'
                          : 'Bills',
                    ),
                  ),
                if (kinds.contains('stock'))
                  OutlinedButton(
                    onPressed: () =>
                        go(const ProductsScreen(initialLowStockOnly: true)),
                    child: const Text('See in Items'),
                  ),
                if (kind == 'photo')
                  OutlinedButton(
                    onPressed: busy ? null : attach,
                    child: const Text('Read a supplier bill'),
                  ),
                if (choiceId != null)
                  FilledButton(
                    onPressed: busy ? null : () => choose(choiceId),
                    child: const Text('Choose items'),
                  ),
                if (draft != null)
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            update(() => drafts.remove(draftId));
                            await go(ScanScreen(aiDraft: draft));
                            unawaited(refresh());
                          },
                    child: const Text('Open in New Bill'),
                  )
                else if (choiceId == null && kinds.contains('bill'))
                  OutlinedButton(
                    onPressed: busy ? null : () => go(const ScanScreen()),
                    child: const Text('New Bill'),
                  ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Copy answer',
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: text));
                    toast('Copied');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 19),
                ),
                AiListenButton(
                  id: '${m['id']}',
                  text: answer,
                  language: language,
                ),
                PopupMenuButton<String>(
                  tooltip: 'Feedback',
                  onSelected: (s) {
                    if (s == _report) {
                      unawaited(report(m, text));
                      return;
                    }
                    update(() => m['feedback'] = s);
                    save();
                    toast('Feedback saved on this device');
                  },
                  itemBuilder: (_) => [
                    CheckedPopupMenuItem(
                      value: _helpful,
                      checked: m['feedback'] == _helpful,
                      child: const Text(_helpful),
                    ),
                    PopupMenuItem(
                      value: _report,
                      enabled: canReport(m),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        enabled: canReport(m),
                        leading: const Icon(Icons.flag_outlined),
                        titleTextStyle: Theme.of(context).textTheme.labelLarge,
                        title: Text(context.l10n.aiReportTitle),
                      ),
                    ),
                  ],
                ),
                if (m['reported'] == true)
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.flag_rounded,
                          size: 16,
                          color: AppColors.secondaryLabelOf(context),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            context.l10n.aiReported,
                            style: AppText.footnote.copyWith(
                              color: AppColors.secondaryLabelOf(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  bool canReport(Json m) => m['reported'] != true && !reporting.contains(m);

  /// Opens the report sheet for the answer [text] of [m].
  Future<void> report(Json m, String text) async {
    if (!mounted || !canReport(m)) return;
    unawaited(speaker.stop());
    await showReportSheet(
      context,
      send: (reason, note) async {
        if (!canReport(m)) return;
        reporting.add(m);
        try {
          await check();
          await client.report(
            reason: reason,
            note: note,
            question: '${m['q'] ?? ''}',
            answer: text,
          );
        } finally {
          reporting.remove(m);
        }
        if (!mounted) return;
        update(() => m['reported'] = true);
        save();
        toast(context.l10n.aiReportThanks);
      },
    );
  }

  Future<void> go(Widget page) async {
    if (busy) return;
    unawaited(speaker.stop());
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  void retry(Json m) {
    // Voice bills now start in New Bill. Older chats may still hold one.
    if (m['voice_failed'] == true || m['q'] == 'Voice bill') {
      unawaited(go(const ScanScreen()));
      return;
    }
    if (m['q'] == 'Photo of a paper bill') {
      attach();
    } else {
      ask(m['q']);
    }
  }

  Widget resultCard(Json m) {
    final hours = (m['hours'] as List?)?.cast<num>();
    final peak = hours?.reduce(math.max) ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _card(
        context,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (m['kind'] == 'bill')
              const Text(
                'DRAFT  ·  NOT SAVED',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            if (m['title'] != null)
              Text(
                m['title'],
                style: TextStyle(
                  fontSize: hours == null ? 15 : 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (hours != null) ...[
              Text(m['change']),
              _gap,
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final n in hours)
                    Expanded(
                      child: Container(
                        height: 4 + (peak > 0 ? n / peak * 60 : 0),
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: n == peak && peak > 0
                              ? _yellow
                              : const Color(0xffffe89d),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
              if (peak > 0) Text('Peak sales at ${hours.indexOf(peak)}:00'),
              _gap,
            ],
            if (m['payments'] case final List<dynamic> payments
                when payments.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Row(
                  children: [
                    for (final (index, amount) in payments.indexed)
                      Expanded(
                        flex: math.max(1, ((amount as num) * 100).round()),
                        child: Container(
                          height: 9,
                          color: const [
                            _yellow,
                            Color(0xff138573),
                            Color(0xff6673cc),
                            Color(0xff78808b),
                          ][index % 4],
                        ),
                      ),
                  ],
                ),
              ),
            if (m['ocr'] != null && (m['rows'] as List?) == null)
              SelectableText(m['ocr']),
            for (final r in m['rows'] ?? []) ...[
              const Divider(height: 22),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                children: [
                  Text(r['name'], style: _strong),
                  Text(
                    r['value'],
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: r['warn'] == true ? Colors.deepOrange : null,
                    ),
                  ),
                ],
              ),
              if (r['detail'] != null)
                Text(
                  r['detail'],
                  style: TextStyle(
                    color: AppColors.secondaryLabelOf(context),
                    fontSize: 13,
                  ),
                ),
            ],
            if (m['total'] != null) ...[
              const Divider(),
              Text("Estimated total   ${m['total']}", style: _strong),
            ],
            if (m['due'] != null)
              Text("Not yet paid  ${m['due']}", style: _strong),
          ],
        ),
      ),
    );
  }
}

String _questions(int n, {required bool free}) =>
    '$n ${free ? 'free ' : ''}question${n == 1 ? '' : 's'}';

/// Star and its name, above an answer.
class _AnalystName extends StatelessWidget {
  final AnalystMood mood;
  final bool animate;
  const _AnalystName(this.mood, {this.animate = true});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      AnalystFace(mood: mood, size: 32, animate: animate),
      const SizedBox(width: 10),
      const Expanded(child: Text('Storely Analyst', style: _strong)),
    ],
  );
}

class _Thinking extends StatelessWidget {
  final String step;

  /// False when the cards above already show Star.
  final bool face;
  const _Thinking(this.step, {required this.face});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (face) ...[const _AnalystName(AnalystMood.thinking), _gap],
      Row(
        children: [
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(step)),
        ],
      ),
      for (final size in [1.0, .82, .56])
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: FractionallySizedBox(
            widthFactor: size,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: MediaQuery.disableAnimationsOf(context) ? 1 : null,
                color: const Color(0xffffe797),
                backgroundColor: const Color(0xfffff6d6),
                minHeight: 9,
              ),
            ),
          ),
        ),
    ],
  );
}
