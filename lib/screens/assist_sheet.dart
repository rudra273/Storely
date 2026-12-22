import 'dart:async';
import 'package:flutter/material.dart';
import '../services/ai/assist_voice.dart';
import 'package:uuid/uuid.dart';
import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/product.dart';
import '../services/ai/ai_speaker.dart';
import 'ai/living_mic.dart';
import '../services/ai/assist.dart';
import '../services/ai/item_match.dart';
import 'ai/item_picker.dart';
import '../services/api/api_client.dart';

import '../services/cloud_service.dart';

/// Map only recognized error codes. Never echo provider errors or input.
String assistFailure(AppLocalizations l, Object failure, {required bool bill}) {
  if (failure is ApiException) {
    if (failure.status == 422 && failure.code == 'ai_invalid_task') {
      return bill ? l.assistUnsupportedBill : l.assistUnsupportedHelp;
    }
    if (failure.code == 'ai_daily_limit' || failure.code == 'ai_capacity') {
      return l.assistLimit;
    }
  }
  return bill ? l.assistUnavailableBill : l.assistManual;
}

class ChooseCustomer implements Exception {
  const ChooseCustomer();
}

/// Why listening ended, and what to do next.
String voiceFailure(AppLocalizations l, Object failure) => switch (failure) {
  VoicePermissionDenied() => l.assistVoiceDenied,
  NoSpeechHeard() => l.assistNoSpeech,
  ApiException(code: 'ai_invalid_task') => l.assistNotCaught,
  ApiException(code: 'ai_voice_ended') => l.assistVoiceEnded,
  ApiException(code: 'ai_daily_limit' || 'ai_capacity') => l.assistLimit,
  ApiException(code: 'ai_throttled' || 'ai_unavailable') => l.assistVoiceBusy,
  _ => l.assistVoiceStopped,
};

typedef AssistApply =
    Future<(String, String)> Function(Map<AssistAdd, Product>);

Future<void> showAssist(
  BuildContext context, {
  AssistSession? session,
  CheckoutScope? scope,
  AssistApply? apply,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: false,
  enableDrag: false,
  builder: (_) => AssistPanel(session: session, scope: scope, apply: apply),
);

class AssistPanel extends StatefulWidget {
  final AssistSession? session;
  final CheckoutScope? scope;
  final AssistApply? apply;
  final VoidCallback? onDismiss;
  const AssistPanel({
    super.key,
    this.session,
    this.scope,
    this.apply,
    this.onDismiss,
  });
  @override
  State<AssistPanel> createState() => _AssistPanelState();
}

class _AssistPanelState extends State<AssistPanel> with WidgetsBindingObserver {
  AssistVoice? _voice;
  bool get live => _voice != null && !_voice!.stopped;
  bool get inline => widget.onDismiss != null;

  /// The item popup is open. It covers this page without leaving it.
  bool choosing = false;

  /// The last turn put items in the bill; nothing was understood.
  bool _added = false, _missed = false;
  Timer? _leave;
  void _dismiss() {
    if (!mounted) return;
    if (inline) {
      widget.onDismiss!();
    } else {
      Navigator.pop(context);
    }
  }

  void _finishInline([String? message]) {
    if (!mounted || !inline) return;
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
    _dismiss();
  }

  Timer? _guard;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    // The native permission prompt itself briefly takes focus.
    if (state == AppLifecycleState.inactive &&
        _voice?.stage == VoiceStage.connecting) {
      return;
    }
    _stopVoice();
    unawaited(AiSpeaker.instance.stop());
    if (!choosing && !committing) _finishInline();
  }

  void _stopVoice() {
    _guard?.cancel();
    if (!live) return;
    _voice?.stop();
    if (mounted) setState(() {});
  }

  void _startVoice() {
    if (busy ||
        committing ||
        !allowed ||
        live ||
        !bill ||
        access?.voice != true) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final l = context.l10n;
    final session = widget.session!;
    late AssistVoice voice;
    voice = AssistVoice(
      client,
      session,
      _check,
      (operations) async {
        try {
          return await _resolve(voice, operations) && !voice.stopped;
        } finally {
          // Stopped while choosing or saving: close only after the items are in.
          if (voice.stopped) _finishInline();
        }
      },
      () {
        if (!mounted || _voice != voice) return;
        if (voice.stopped && !choosing && !committing) {
          _finishInline();
        } else {
          setState(() {});
        }
      },
      (failure) {
        if (!mounted || _voice != voice) return;
        setState(() {
          error = failure is ChooseCustomer
              ? l.assistChooseCustomer
              : session.pendingAck != null
              ? l.assistPending
              : voiceFailure(l, failure);
          _missed = inline && !choosing && !committing;
        });
        if (!_missed) return _finishInline(error);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error!)));
        // The message is up at once. The mic shakes, then steps aside.
        _leave = Timer(LivingMic.hold, _dismiss);
      },
    );
    setState(() {
      error = null;
      _voice = voice;
    });
    _guard?.cancel();
    _guard = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted || voice.stopped || voice != _voice) {
        timer.cancel();
        return;
      }
      try {
        if (!choosing && ModalRoute.of(context)?.isCurrent != true) {
          throw StateError('Route changed');
        }
        await _check();
      } catch (_) {
        if (mounted && voice == _voice) {
          _stopVoice();
          _finishInline();
        }
      }
    });
    unawaited(voice.run(Localizations.localeOf(context).languageCode));
  }

  /// Adds the sure items, asks about the rest, and answers the server for all
  /// of them. Skipped items leave the bill alone.
  Future<bool> _resolve(AssistVoice voice, List<AssistAdd> operations) async {
    _added = false;
    final session = widget.session!;
    final l = context.l10n;
    final products = await DatabaseHelper.instance.listCheckoutProducts(
      widget.scope!,
      limit: null,
    );
    await _check();
    if (!mounted || voice.stopped || _voice != voice) return false;
    final matcher = ItemMatcher(products);
    final picked = <AssistAdd, Product>{
      for (final op in operations) op: ?matcher.find(op).sure,
    };
    final ask = [
      for (final op in operations)
        if (!picked.containsKey(op)) op,
    ];
    if (ask.isNotEmpty) {
      setState(() => choosing = true);
      try {
        picked.addAll(await chooseItems(context, matcher, ask));
      } finally {
        if (mounted) {
          setState(() => choosing = false);
        } else {
          choosing = false;
        }
      }
      await _check();
      if (!mounted || _voice != voice) return false;
    }
    final lines = {for (final op in operations) op: ?picked[op]};
    setState(() => committing = true);
    try {
      var cart = session.localCart, revision = session.revision;
      if (lines.isNotEmpty) {
        try {
          final (id, rev) = await widget.apply!(lines);
          cart = id;
          revision = rev;
          if (mounted) setState(() => _added = true);
        } catch (_) {
          session.settle(session.localCart, session.revision, {
            for (final op in operations) op.id: 'stale',
          });
          await session.flush(client);
          rethrow;
        }
      }
      session.settle(cart, revision, {
        for (final op in operations)
          op.id: lines.containsKey(op) ? 'applied' : 'needs_choice',
      });
      await session.flush(client);
    } finally {
      if (mounted) setState(() => committing = false);
    }
    // Listening starts again after this, so the mic never hears the reply.
    if (lines.isNotEmpty && !voice.stopped) {
      await AiSpeaker.instance.say(l.assistSayAdded(spokenItems(lines)));
    }
    return true;
  }

  final input = TextEditingController();
  late AssistClient client;
  AssistAccess? access;
  bool busy = true, committing = false;
  String? answer, error, lastPrompt, questionKey;
  final options = <AssistAdd, List<Product>>{};
  final selected = <AssistAdd, Product>{};
  bool get bill => widget.session != null;
  bool get allowed =>
      access?.features.contains(bill ? 'bill' : 'help') == true &&
      (access?.remaining != 0 || widget.session?.started == true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    _leave?.cancel();
    _guard?.cancel();
    _voice?.stop();
    unawaited(AiSpeaker.instance.stop());
    WidgetsBinding.instance.removeObserver(this);
    input.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final scope = await DatabaseHelper.instance.captureCheckoutScope();
    if (!mounted ||
        (inline && !choosing && ModalRoute.of(context)?.isCurrent != true) ||
        CloudService.instance.accountApi?.user?.id != client.actor ||
        scope.shopId != client.shop ||
        (widget.scope != null &&
            (scope.owner != widget.scope!.owner ||
                widget.session?.actor != client.actor)) ||
        widget.scope != null && scope.deviceId != widget.scope!.deviceId) {
      throw StateError('Session changed');
    }
  }

  Future<void> _load() async {
    try {
      final scope =
          widget.scope ?? await DatabaseHelper.instance.captureCheckoutScope();
      final api = CloudService.instance.accountApi!;
      client = AssistClient(api, api.user!.id, scope.shopId);
      await _check();
      await widget.session?.flush(client);
      access = await client.access();
      await _check();
    } catch (_) {
      access = null;
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (inline) {
      if (!allowed || access?.voice != true) {
        _finishInline(
          access?.remaining == 0
              ? context.l10n.assistLimit
              : context.l10n.assistManual,
        );
      } else if (ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _startVoice();
      } else {
        _finishInline();
      }
    }
  }

  Future<void> _send() async {
    final prompt = input.text.trim();
    if (busy || prompt.isEmpty || !allowed) return;
    final locale = Localizations.localeOf(context).languageCode;
    final l = context.l10n;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      answer = null;
      error = null;
    });
    try {
      await _check();
      final session = widget.session;
      if (session == null) {
        if (prompt != lastPrompt) {
          lastPrompt = prompt;
          questionKey = const Uuid().v4();
        }
        final response = await client.ask(locale, prompt, questionKey!);
        await _check();
        access = AssistAccess.fromJson(response['allowance'] as Json);
        final text = (response['answer'] as String).trim();
        if (text.isEmpty) throw const FormatException('Empty answer');
        answer = text;
        lastPrompt = null;
        input.clear();
      } else {
        final proposals = await session.propose(client, locale, prompt);
        final products = await DatabaseHelper.instance.listCheckoutProducts(
          widget.scope!,
          limit: null,
        );
        await _check();
        final matcher = ItemMatcher(products);
        for (final op in proposals) {
          final match = matcher.find(op);
          options[op] = match.options;
          if (match.sure case final product?) selected[op] = product;
        }
      }
    } catch (failure) {
      options.clear();
      selected.clear();
      error = assistFailure(l, failure, bill: bill);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _close() async {
    if (committing) return;
    _stopVoice();
    if (inline && busy) {
      _dismiss();
      return;
    }
    if (bill && busy) return;
    if (options.isNotEmpty) {
      final session = widget.session!;
      setState(() => committing = true);
      session.settle(session.localCart, session.revision, {
        for (final op in options.keys)
          op.id: options[op]!.isEmpty ? 'unavailable' : 'needs_choice',
      });
      try {
        await _check();
        await session.flush(client);
      } catch (_) {
        // Keep the receipt and event ID until the same cart is opened again.
      }
    }
    _dismiss();
  }

  Future<void> _apply() async {
    if (busy || committing) return;
    final session = widget.session!;
    final l = context.l10n;
    setState(() {
      busy = true;
      committing = true;
    });
    bool saved = false;
    try {
      final permission = await client.access();
      await _check();
      if (!permission.features.contains('bill')) {
        throw StateError('Unavailable');
      }
      final (cart, rev) = selected.isEmpty
          ? (session.localCart, session.revision)
          : await widget.apply!(selected);
      saved = selected.isNotEmpty;
      session.settle(cart, rev, {
        for (final op in options.keys)
          op.id: selected.containsKey(op)
              ? 'applied'
              : options[op]!.isEmpty
              ? 'unavailable'
              : 'needs_choice',
      });
      await session.flush(client);
      _dismiss();
    } catch (failure) {
      if (mounted) {
        setState(() {
          error = failure is ChooseCustomer
              ? l.assistChooseCustomer
              : saved
              ? l.assistPending
              : l.assistManual;
          busy = false;
          committing = false;
          if (session.pendingAck != null) {
            options.clear();
            access = null;
          }
        });
      }
    }
  }

  List<Widget> _choices(AppLocalizations l) => [
    for (final entry in options.entries) ...[
      Text(
        '${entry.key.mention} · ${entry.key.quantity} ${entry.key.unit == 'catalog' ? '' : entry.key.unit}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      if (entry.value.isEmpty) Text(l.assistMiss),
      for (final product in entry.value.take(12))
        CheckboxListTile(
          value: selected[entry.key] == product,
          title: Text(product.name),
          subtitle: Text(
            product.trackStock &&
                    exceedsStock(entry.key.quantity, product.quantity)
                ? l.assistStock
                : product.unit ?? '',
          ),
          onChanged: busy
              ? null
              : (yes) => setState(() {
                  if (yes == true) {
                    selected[entry.key] = product;
                  } else {
                    selected.remove(entry.key);
                  }
                }),
        ),
    ],
    if (options.isNotEmpty)
      FilledButton(
        onPressed: busy ? null : _apply,
        child: Text(selected.isEmpty ? l.assistSkip : l.assistApply),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (inline) {
      final stage = _voice?.stage ?? VoiceStage.connecting;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: LivingMic(
          mood: _missed
              ? MicMood.missed
              : choosing
              ? MicMood.choosing
              : _added && stage != VoiceStage.listening
              ? MicMood.adding
              : micMood(stage),
          level: _voice?.level,
          size: 56,
          spread: .8,
          tooltip: l.assistVoiceStop,
          // Once something was said, a tap means "done", not "forget it".
          onTap: () => live && stage == VoiceStage.listening && _voice!.heard
              ? _voice!.finish()
              : _close(),
        ),
      );
    }
    return PopScope(
      canPop: !committing && !(bill && busy) && options.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        bill ? l.assistBilling : l.assistHelp,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    CloseButton(onPressed: _close),
                  ],
                ),
                if (!bill) Text(l.assistHelpHint),
                if (access?.remaining case final remaining?)
                  Text('${l.assistAllowance} · $remaining · ${l.assistReset}'),
                if (busy) const LinearProgressIndicator(),
                if (error != null ||
                    (!busy && !allowed && access?.remaining != 0))
                  Text(error ?? l.assistManual),
                if (answer != null) SelectableText(answer!),
                if (allowed && options.isEmpty && !live && !committing) ...[
                  TextField(
                    controller: input,
                    enabled: !busy,
                    enableIMEPersonalizedLearning: false,
                    maxLength: 500,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: bill ? l.assistPrompt : l.assistHelp,
                    ),
                  ),
                  Text(
                    l.assistDisclosure,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: busy ? null : _send,
                    child: Text(l.assistSend),
                  ),
                ],
                ..._choices(l),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
