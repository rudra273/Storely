import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' show ClientException;
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../db/database_helper.dart';
import '../../l10n/l10n.dart';
import '../../models/product.dart';
import '../../models/purchase_composer_draft.dart';
import '../../services/ai/ai_speaker.dart';
import '../../services/ai/assist.dart';
import '../../services/ai/assist_tools.dart';
import '../../services/ai/assist_voice.dart';
import '../../services/ai/item_match.dart';
import '../../services/api/api_client.dart';
import '../../services/cloud_service.dart';
import '../../services/home_search.dart';
import '../../theme/app_theme.dart';
import '../../utils/money.dart';
import '../analytics_screen.dart';
import '../assist_sheet.dart' show voiceFailure;
import '../bills_screen.dart';
import '../premium/premium_promo_sheet.dart';
import '../products_screen.dart';
import '../scan_screen.dart';
import 'item_picker.dart';
import 'living_mic.dart';

part 'chat_widgets.dart';
part 'conversations.dart';
part 'shop_answers.dart';

enum AiStart { chat, voice, photo, week }

void openStorelyAi(BuildContext context, {AiStart start = AiStart.chat}) {
  if (CloudService.instance.accountApi?.user == null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.assistSignIn)));
    return;
  }
  Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => StorelyAiPage(start: start)),
  );
}

class StorelyAiPage extends StatefulWidget {
  final AiStart start;
  const StorelyAiPage({super.key, this.start = AiStart.chat});
  @override
  State<StorelyAiPage> createState() => _Chat();
}

typedef _Draft = ({AssistSession session, Map<AssistAdd, Product> lines});
const _languages = {
  'auto': 'Same language as my question',
  'en': 'English',
  'hi': 'हिंदी',
  'hinglish': 'Hinglish',
};
const _sales = 'Aaj kitni sale hui?',
    _dues = 'Who owes me money?',
    _stock = 'Which items are running low?',
    _week = 'Explain my week',
    _top = 'सबसे ज़्यादा क्या बिका?',
    _bill = 'Ramesh ka bill: 2 kg chini';
const _yellow = AppColors.yellow500, _ink = AppColors.ink900;
const _storage = FlutterSecureStorage();

/// The merchant tapped Stop while a question was being answered.
class _Stopped implements Exception {
  const _Stopped();
}

class _Chat extends State<StorelyAiPage> with WidgetsBindingObserver {
  final db = DatabaseHelper.instance;
  final input = TextEditingController();
  final scroll = ScrollController();
  final chats = <_Thread>[];
  final drafts = <String, _Draft>{};
  final choices = <String, BillItems>{};
  final speaker = AiSpeaker.instance;
  final photos = <String, Uint8List>{};

  /// The mic between and after voice turns: connecting, adding or not heard.
  MicMood? tail;
  Timer? _tailEnd;
  _Thread chat = _Thread();
  String shop = 'your shop', language = 'auto', key = '', step = '';
  late CheckoutScope scope;
  late AssistClient client;
  AssistAccess? access;
  AssistVoice? voice;
  bool loading = true, working = false, failed = false;
  bool get busy => working || voice != null;

  /// Set while a typed question is answered. Completing it stops the question.
  Completer<void>? asking;

  /// Ends when the last question has left the server, also after Stop. The
  /// server refuses a second question in a conversation until then.
  Future<void> running = Future.value();
  Future<void> writes = Future.value();
  bool get admin => CloudService.instance.state.value.isAdmin;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    try {
      final api = CloudService.instance.accountApi!;
      scope = await db.captureCheckoutScope();
      client = AssistClient(api, api.user!.id, scope.shopId);
      key =
          'storely.ai.1.${client.actor}.${scope.shopId}.${admin ? 'admin' : 'staff'}';
      shop = await db.getShopName() ?? shop;
      final value = await _storage.read(key: key);
      if (value != null) {
        final data = jsonDecode(value) as Json;
        language = data['language'] as String;
        chats.addAll((data['chats'] as List).cast<Json>().map(_Thread.read));
      }
      await check();
      setState(() => loading = false);
      unawaited(refresh());
      switch (widget.start) {
        case AiStart.chat:
          break;
        case AiStart.week:
          await ask(_week);
        case AiStart.photo:
          await attach();
        case AiStart.voice:
          await listen();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> check() async {
    if (!mounted ||
        CloudService.instance.accountApi?.user?.id != client.actor ||
        !await isCurrentHomeSearchScope(scope) ||
        !mounted ||
        !key.endsWith(admin ? '.admin' : '.staff')) {
      throw StateError('Shop changed');
    }
  }

  Future<void> refresh() async {
    try {
      final a = await client.access();
      await check();
      setState(() => access = a);
    } catch (_) {}
  }

  void update(VoidCallback f) {
    if (mounted) setState(f);
  }

  void toast(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void save() {
    final value = jsonEncode({
      'language': language,
      // Model memory is kept for recent conversations only, so secure
      // storage stays small. Older chats keep their messages.
      'chats': [for (final (i, c) in chats.indexed) c.json(memory: i < 10)],
    });
    writes = writes
        .then((_) => _storage.write(key: key, value: value))
        .catchError((Object _) {
          toast('Could not save conversations on this device.');
        });
  }

  void bottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && scroll.hasClients) {
      scroll.jumpTo(scroll.position.maxScrollExtent);
    }
  });
  @override
  void dispose() {
    _tailEnd?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    voice?.stop();
    unawaited(speaker.stop());
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      cancel();
    }
  }

  void cancel() {
    unawaited(speaker.stop());
    voice?.stop();
    _tailEnd?.cancel();
    if (voice != null || tail != null) {
      update(() {
        voice = null;
        tail = null;
      });
    }
  }

  /// Ends the wait for a typed question. Its late answer is ignored.
  void stop() {
    final halt = asking;
    if (halt != null && !halt.isCompleted) halt.complete();
  }

  /// Shows how the voice turn ended, then gives the text field back.
  void rest(MicMood? mood) {
    if (!mounted || tail == null) return;
    _tailEnd?.cancel();
    update(() => tail = mood);
    if (mood == null) return;
    _tailEnd = Timer(LivingMic.hold, () {
      if (mounted) update(() => tail = null);
    });
  }

  void select(_Thread c) {
    cancel();
    input.clear();
    update(() => chat = c);
    bottom();
  }

  Future<void> history() async {
    final c = await Navigator.push<_Thread>(
      context,
      MaterialPageRoute(builder: (_) => _History(chats, save)),
    );
    if (!mounted) return;
    if (c != null) {
      select(c);
    } else if (!chats.contains(chat)) {
      select(_Thread());
    } else {
      setState(() {});
    }
  }

  Json begin(String text, String kind) {
    unawaited(speaker.stop());
    final m = <String, dynamic>{
      'id': const Uuid().v4(),
      'q': text,
      'kind': kind,
    };
    update(() {
      if (chat.messages.isEmpty) chat.title = text;
      chat.date = DateTime.now();
      chat.messages.add(m);
      chats.remove(chat);
      chats.insert(0, chat);
      working = true;
      step = switch (kind) {
        'bill' => 'Matching your items…',
        'photo' => 'Reading the paper bill…',
        _ => 'Thinking…',
      };
    });
    bottom();
    return m;
  }

  void finish(Json m, Json result) {
    if (!mounted) return;
    update(() {
      m
        ..remove('early')
        ..addAll(result);
      working = false;
      asking = null;
    });
    save();
    bottom();
    unawaited(refresh());
  }

  /// Language for suggestion chips only. Replies follow [language] on the
  /// server; `auto` answers in the language of the question.
  String chipLanguage(String q) => language != 'auto'
      ? language
      : RegExp(r'[\u0900-\u097f]').hasMatch(q)
      ? 'hi'
      : 'en';

  /// Chat skips the zero-remaining check: a conversation that already holds
  /// today's task may continue, and the server decides.
  Future<void> permit(String feature, {bool precheck = true}) async {
    await check();
    access = await client.access();
    await check();
    if (precheck && access!.remaining == 0) {
      throw const ApiException(429, 'ai_daily_limit', '');
    }
    if (!access!.features.contains(feature)) throw StateError('Unavailable');
  }

  Json problem(Object e) {
    if (e is ApiException && e.code == 'ai_daily_limit') {
      final a = access;
      return {
        'kind': 'limit',
        'premium': a?.premium ?? false,
        'limit': a?.voiceLeft == 0 && (a?.questionsLeft ?? 0) > 0
            ? 'voice'
            : (a?.questionsLeft ?? 0) > 0
            ? 'chat'
            : 'questions',
      };
    }
    if (e is SocketException ||
        e is ClientException ||
        e is TimeoutException ||
        e is ApiException && e.status == 0) {
      return {'kind': 'offline'};
    }
    return {
      'kind': 'error',
      'answer': e is VoicePermissionDenied || e is NoSpeechHeard
          ? voiceFailure(context.l10n, e)
          : e is ApiException && e.code == 'ai_invalid_task'
          ? 'I could not finish that. Please ask again in other words.'
          : e is ApiException && e.code == 'ai_capacity'
          ? 'Storely AI has reached today’s limit for all shops. It resets at midnight IST. Billing, items and reports keep working.'
          : e is ApiException && e.code == 'ai_throttled'
          ? 'Storely AI is busy. Please try again in a minute.'
          : 'Could not complete this request. Please try again.',
    };
  }

  Future<AssistSession> session() async {
    final cart = await db.loadCheckoutCart(scope);
    return AssistSession(
      cart?.cart.uuid,
      (cart?.revision ?? 0).toString(),
      client.actor,
      scope.shopId,
      scope.deviceId,
    );
  }

  Future<Json> preview(
    Json m,
    AssistSession session,
    List<AssistAdd> ops,
  ) async {
    final matcher = ItemMatcher(
      await db.listCheckoutProducts(scope, limit: null),
    );
    await check();
    var bill = BillItems.match(ops, matcher);
    if (bill.ask.isNotEmpty && mounted) {
      if (tail != null) update(() => tail = MicMood.choosing);
      bill = bill.pick(
        await chooseItems(context, matcher, bill.ask, speak: false),
      );
      if (tail != null && mounted) update(() => tail = MicMood.searching);
      await check();
    }
    final skipped = bill.ask;
    if (bill.lines.isEmpty) {
      session.settle(session.localCart, session.revision, {
        for (final op in ops) op.id: 'needs_choice',
      });
      await session.flush(client);
    } else {
      // The receipt covers every item once the draft opens in New Bill.
      session.skipped.addAll([for (final op in skipped) op.id]);
      drafts[m['id']] = (session: session, lines: bill.lines);
    }
    return {
      ...bill.card(),
      'answer': bill.lines.isEmpty
          ? 'No item chosen, so there is nothing to add. Tap the mic to try again.'
          : skipped.isEmpty
          ? 'Review this draft. I never save a bill on my own.'
          : 'Review this draft. Skipped: ${skipped.map((o) => o.mention).join(', ')}.',
    };
  }

  /// Lets the merchant pick the unclear items of a chat draft. What they pick
  /// can be opened in New Bill; skipped items can still be chosen later.
  Future<void> choose(String id) async {
    final bill = choices[id];
    if (bill == null || busy) return;
    try {
      await check();
      final matcher = ItemMatcher(
        await db.listCheckoutProducts(scope, limit: null),
      );
      if (!mounted) return;
      final picked = await chooseItems(
        context,
        matcher,
        bill.ask,
        speak: false,
      );
      if (picked.isEmpty) return;
      await check();
      final next = bill.pick(picked);
      final s = await session();
      await check();
      update(() {
        drafts[id] = (session: s, lines: next.lines);
        if (next.ask.isEmpty) {
          choices.remove(id);
        } else {
          choices[id] = next;
        }
        for (final m in chat.messages) {
          for (final c in (m['cards'] as List? ?? const []).cast<Json>()) {
            if (c['draft'] == id) c.addAll(next.card());
          }
        }
      });
      save();
      bottom();
    } catch (_) {
      toast('Could not add that item. Please try again.');
    }
  }

  /// Every message, typed or a suggestion, goes through the same model loop:
  /// send the message, run the requested read-only tools on this phone, send
  /// their results, and stop when the model answers.
  Future<void> ask(String value) async {
    final q = value.trim();
    if (q.isEmpty || busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    input.clear();
    final thread = chat;
    final halt = asking = Completer<void>();
    final m = begin(q, 'chat');
    // Nothing more is read, sent or shown for this question once it is stopped.
    Future<void> live() async {
      if (halt.isCompleted) throw const _Stopped();
      await check();
      if (halt.isCompleted) throw const _Stopped();
    }

    final previous = running;
    Future<ChatTurnResult> answer() async {
      await previous;
      await live();
      await permit('chat', precheck: false);
      await live();
      return runChatTurn(
        client: client,
        tools: AssistTools(db, scope, admin: admin, check: live),
        conversationId: thread.id,
        locale: language,
        message: q,
        history: thread.history,
        onStep: (label) {
          if (!halt.isCompleted) update(() => step = label);
        },
        onCards: (cards) {
          if (halt.isCompleted) return;
          update(() {
            m['early'] = cards;
            step = 'Writing the answer…';
          });
          bottom();
        },
      );
    }

    final turn = answer();
    running = turn.then<void>((_) {}, onError: (Object _) {});
    try {
      final result = await Future.any([
        turn,
        halt.future.then<ChatTurnResult>((_) => throw const _Stopped()),
      ]);
      await live();
      if (result.allowance case final a?) update(() => access = a);
      if (result.bills.isNotEmpty) {
        final s = await session();
        await live();
        for (final e in result.bills.entries) {
          final bill = e.value;
          if (bill.ask.isNotEmpty) choices[e.key] = bill;
          if (bill.lines.isNotEmpty) {
            drafts[e.key] = (session: s, lines: bill.lines);
          }
        }
      }
      thread.history = result.history;
      finish(m, {'answer': result.answer, 'cards': result.cards});
      final unclear = result.bills.keys.where(choices.containsKey).firstOrNull;
      if (unclear != null &&
          mounted &&
          ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        await choose(unclear);
      }
    } catch (e) {
      // A history the server refuses would fail every later turn.
      if (e is ApiException && e.code == 'ai_invalid_task') {
        thread.history = [];
      }
      // Figures already read from this phone stay valid without the summary.
      final read = [
        for (final c in m['early'] as List<Json>? ?? const <Json>[])
          if (!c.containsKey('draft')) c,
      ];
      if (mounted) {
        finish(m, {
          if (e is _Stopped) ...{
            'kind': 'stopped',
            'answer': 'You stopped this answer.',
          } else
            ...problem(e),
          if (read.isNotEmpty) 'cards': read,
        });
      }
    }
  }

  Future<void> listen() async {
    if (busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(speaker.stop());
    update(() {
      _tailEnd?.cancel();
      tail = MicMood.waiting;
      working = true;
      step = 'Connecting to voice billing…';
    });
    try {
      await permit('bill');
      if (!access!.voice) throw StateError('No voice');
      final s = await session();
      await check();
      if (!mounted) return;
      final spoken = language == 'auto' ? 'hinglish' : language;
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          ModalRoute.of(context)?.isCurrent != true) {
        update(() {
          working = false;
          tail = null;
        });
        return;
      }
      late AssistVoice v;
      v = AssistVoice(
        client,
        s,
        check,
        (ops) async {
          if (!mounted || voice != v) return false;
          final q = v.transcript.trim();
          update(() {
            voice = null;
            tail = MicMood.searching;
          });
          final m = begin(q.isEmpty ? 'Voice bill' : q, 'bill')
            ..['spoken'] = true
            ..['lang'] = spoken;
          try {
            final result = await preview(m, s, ops);
            await check();
            finish(m, result);
            rest(drafts.containsKey(m['id']) ? MicMood.adding : null);
          } catch (e) {
            if (mounted) finish(m, problem(e));
            rest(null);
          }
          return false;
        },
        () {
          if (voice == v) {
            update(() {
              if (v.stopped) voice = null;
            });
          }
        },
        (e) {
          if (!mounted || voice != v) return;
          update(() {
            voice = null;
            tail = MicMood.missed;
          });
          final m = begin(
            v.transcript.isEmpty ? 'Voice bill' : v.transcript,
            'bill',
          );
          final failed = problem(e);
          finish(m, {
            ...failed,
            // Say what happened to the voice, not to a typed question.
            if (failed['kind'] == 'error') ...{
              'answer': voiceFailure(context.l10n, e),
              'voice_failed': true,
            },
          });
          rest(MicMood.missed);
        },
      );
      update(() {
        working = false;
        voice = v;
        tail = null;
      });
      await v.run(spoken);
    } catch (e) {
      if (mounted) finish(begin('Voice bill', 'bill'), problem(e));
      rest(null);
    }
  }

  Future<void> attach() async {
    if (busy) return;
    final mode = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'A paper bill, a supplier bill or an item pack. I’ll show you the text before anything is saved.',
              ),
            ),
            for (final (id, label, icon) in [
              ('camera', 'Take a photo', Icons.photo_camera_outlined),
              ('gallery', 'Choose from gallery', Icons.photo_library_outlined),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: () => Navigator.pop(ctx, id),
              ),
          ],
        ),
      ),
    );
    if (!mounted || mode == null) return;
    final m = begin('Photo of a paper bill', 'photo');
    try {
      await permit('help');
      final result = await const MethodChannel(
        'storely/ai/photo',
      ).invokeMapMethod<String, dynamic>(mode);
      await check();
      if (result == null) {
        update(() {
          chat.messages.remove(m);
          if (chat.messages.isEmpty) chats.remove(chat);
          working = false;
        });
        return;
      }
      if (result['preview'] case final Uint8List bytes) photos[m['id']] = bytes;
      final text = (result['text'] as String).trim();
      finish(m, {
        'answer': text.isEmpty
            ? 'No text found. Try a clearer photo.'
            : 'Check the text and prices before entering the purchase.',
        ...paperBillPreview(text),
      });
    } catch (e) {
      if (mounted) finish(m, problem(e));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: voice == null,
    onPopInvokedWithResult: (did, _) {
      if (!did) cancel();
    },
    child: Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.surfaceOf(context),
        toolbarHeight: 48,
        leadingWidth: 48,
        titleSpacing: 0,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: StorelyAiWordmark(size: 22),
        ),
        actions: [
          IconButton(
            tooltip: 'Conversations',
            icon: const Icon(Icons.history, size: 21),
            onPressed: loading || failed || busy ? null : history,
          ),
          IconButton(
            tooltip: 'New chat',
            icon: const Icon(Icons.edit_square, size: 20),
            onPressed: loading || failed || busy
                ? null
                : () {
                    if (chat.messages.isNotEmpty) {
                      toast('Previous chat saved in Conversations');
                    }
                    select(_Thread());
                  },
          ),
          IconButton(
            tooltip: 'More options',
            icon: const Icon(Icons.more_vert),
            onPressed: loading || failed || busy ? null : menu,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : failed
            ? const Center(
                child: Text('Please reopen Storely AI from your shop.'),
              )
            : Column(
                children: [
                  Expanded(
                    child: chat.messages.isEmpty && !working
                        ? welcome()
                        : ListView(
                            controller: scroll,
                            padding: const EdgeInsets.all(16),
                            children: [
                              for (final m in chat.messages) message(m),
                              if (working) _Thinking(step),
                            ],
                          ),
                  ),
                  composer(),
                ],
              ),
      ),
    ),
  );
}
