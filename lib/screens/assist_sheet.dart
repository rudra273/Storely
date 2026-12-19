import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../services/ai/assist_voice.dart';
import 'package:uuid/uuid.dart';
import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/product.dart';
import '../services/ai/assist.dart';
import '../services/api/api_client.dart';

import '../services/cloud_service.dart';

/// Map only recognized error codes. Never echo provider errors or input.
String assistFailure(AppLocalizations l, Object failure, {required bool bill}) {
  if (failure is ApiException) {
    if (failure.status == 422 && failure.code == 'ai_invalid_task') {
      return bill ? l.assistUnsupportedBill : l.assistUnsupportedHelp;
    }
    if (failure.code == 'ai_daily_limit') return l.assistLimit;
  }
  return bill ? l.assistUnavailableBill : l.assistManual;
}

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
  builder: (_) => _AssistSheet(session, scope, apply),
);

class _AssistSheet extends StatefulWidget {
  final AssistSession? session;
  final CheckoutScope? scope;
  final AssistApply? apply;
  const _AssistSheet(this.session, this.scope, this.apply);
  @override
  State<_AssistSheet> createState() => _AssistSheetState();
}

class _AssistSheetState extends State<_AssistSheet>
    with WidgetsBindingObserver {
  AssistVoice? _voice;
  bool get live => _voice != null && !_voice!.stopped;
  final _added = <String>[];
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
    FocusScope.of(context).unfocus();
    final l = context.l10n;
    final session = widget.session!;
    late AssistVoice voice;
    voice = AssistVoice(
      client,
      session,
      _check,
      (operations) async {
        final products = await DatabaseHelper.instance.listCheckoutProducts(
          widget.scope!,
          limit: null,
        );
        await _check();
        if (!mounted || voice.stopped || _voice != voice) return false;
        final candidates = {
          for (final op in operations) op: op.candidates(products),
        };
        final exact = <AssistAdd, Product>{};
        for (final row in candidates.entries) {
          if (row.value.length == 1 && row.key.exact(row.value.single)) {
            exact[row.key] = row.value.single;
          }
        }
        if (exact.length != operations.length) {
          setState(() {
            options.addAll(candidates);
            selected.addAll(exact);
          });
          return false;
        }
        setState(() => committing = true);
        try {
          late final (String, String) committed;
          try {
            committed = await widget.apply!(exact);
          } catch (_) {
            session.settle(session.localCart, session.revision, {
              for (final op in operations) op.id: 'stale',
            });
            await session.flush(client);
            rethrow;
          }
          final (cart, rev) = committed;
          session.settle(cart, rev, {
            for (final op in operations) op.id: 'applied',
          });
          if (mounted) {
            setState(() {
              for (final row in exact.entries) {
                _added.add(
                  '${row.value.name} · ${row.key.quantity} ${row.key.unit}',
                );
              }
            });
          }
          await session.flush(client);
          return true;
        } finally {
          if (mounted) setState(() => committing = false);
        }
      },
      () {
        if (mounted && _voice == voice) setState(() {});
      },
      (failure) {
        if (!mounted || _voice != voice) return;
        setState(() {
          error = failure is VoicePermissionDenied
              ? l.assistVoiceDenied
              : session.pendingAck != null
              ? l.assistPending
              : failure is ApiException && failure.code == 'ai_invalid_task'
              ? l.assistUnsupportedBill
              : l.assistVoiceStopped;
        });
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
        if (ModalRoute.of(context)?.isCurrent != true) {
          throw StateError('Route changed');
        }
        await _check();
      } catch (_) {
        if (mounted && voice == _voice) _stopVoice();
      }
    });
    unawaited(voice.run(Localizations.localeOf(context).languageCode));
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
    _guard?.cancel();
    _voice?.stop();
    WidgetsBinding.instance.removeObserver(this);
    input.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final scope = await DatabaseHelper.instance.captureCheckoutScope();
    if (!mounted ||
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
    if (mounted) setState(() => busy = false);
  }

  Future<void> _send() async {
    final prompt = input.text.trim();
    if (busy || prompt.isEmpty || !allowed) return;
    final locale = Localizations.localeOf(context).languageCode;
    final l = context.l10n;
    FocusScope.of(context).unfocus();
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
        for (final op in proposals) {
          final candidates = op.candidates(products);
          options[op] = candidates;
          if (candidates.length == 1) selected[op] = candidates.single;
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
    _stopVoice();
    if (committing || (bill && busy)) return;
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
    if (mounted) Navigator.pop(context);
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
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          error = saved ? l.assistPending : l.assistManual;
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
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
                if (_added.isNotEmpty) ...[
                  Text(
                    l.assistVoiceAdded,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final line in _added.reversed.take(4)) Text(line),
                ],
                if (bill &&
                    Platform.isAndroid &&
                    access?.voice == true &&
                    allowed &&
                    options.isEmpty) ...[
                  if (live) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(switch (_voice!.stage) {
                        VoiceStage.listening =>
                          _voice!.warning
                              ? l.assistVoiceWarning
                              : l.assistVoiceListening,
                        VoiceStage.replying => l.assistVoiceReply,
                        _ => l.assistVoiceWaiting,
                      }, style: Theme.of(context).textTheme.titleMedium),
                    ),
                    if (_voice!.transcript.isNotEmpty) Text(_voice!.transcript),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (_voice!.stage == VoiceStage.listening)
                          FilledButton(
                            onPressed: _voice!.finish,
                            child: Text(l.assistSend),
                          ),
                        if (_voice!.stage == VoiceStage.replying)
                          FilledButton(
                            onPressed: _voice!.interrupt,
                            child: Text(l.assistVoiceInterrupt),
                          ),
                        IconButton(
                          onPressed: _voice!.toggleMute,
                          tooltip: l.assistVoiceMute,
                          icon: Icon(
                            _voice!.muted ? Icons.volume_off : Icons.volume_up,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _stopVoice,
                          icon: const Icon(Icons.stop),
                          label: Text(l.assistVoiceStop),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(l.assistVoiceNotice),
                    OutlinedButton.icon(
                      onPressed: busy || committing ? null : _startVoice,
                      icon: const Icon(Icons.mic_none),
                      label: Text(l.assistVoiceStart),
                    ),
                  ],
                ],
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
                for (final entry in options.entries) ...[
                  Text(
                    '${entry.key.mention} · ${entry.key.quantity} ${entry.key.unit}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (entry.value.isEmpty) Text(l.assistMiss),
                  for (final product in entry.value.take(12))
                    CheckboxListTile(
                      value: selected[entry.key] == product,
                      title: Text(product.name),
                      subtitle: Text(
                        product.trackStock &&
                                exceedsStock(
                                  entry.key.quantity,
                                  product.quantity,
                                )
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
                    child: Text(
                      selected.isEmpty ? l.assistSkip : l.assistApply,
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
