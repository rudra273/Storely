import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/product.dart';
import '../../models/sale_quantity.dart';
import '../app_log.dart';
import 'ai_messages.dart';
import 'ai_tools.dart';
import 'biller_memory.dart';
import 'biller_timing.dart';
import 'item_match.dart';

// Logs name only the kind of error: its text could hold what was said.

/// Why a spoken correction changed nothing.
enum VoiceRefusal { unknown, locked, tooMuch }

/// The open bill, as Storely Biller may change it. Quantities are thousandths.
abstract interface class BillerHost {
  Future<List<Product>> catalog();

  /// Loads today's price for products that may need a new line.
  Future<void> prepare(Iterable<int> productIds);

  /// Adds [delta] to the product's line, making or removing the line when
  /// needed. False, with nothing changed, when the line cannot take it.
  bool change(int productId, int delta);

  /// The product's quantity on the bill, or null without a line.
  int? lineQuantity(int productId);

  /// Saves the lines together with [BillerItems.toJson].
  Future<void> save();

  /// The merchant said who the bill is for.
  Future<void> customer(String name);

  /// These items went on the bill by voice.
  void added(List<VoiceItem> items);

  /// A spoken correction was made. It can be undone with [callId].
  void corrected(String callId, VoiceItem before, VoiceItem? after);

  /// A spoken correction was refused; the merchant has to fix it by touch.
  void refused(VoiceRefusal why);
}

String spokenName(String mention, List<String> names) =>
    names.firstWhere((n) => n.trim().isNotEmpty, orElse: () => mention).trim();

enum VoiceStatus {
  added('added'),
  needsChoice('needs_choice'),
  notFound('not_found'),
  locked('locked');

  final String wire;
  const VoiceStatus(this.wire);
}

String _quantity(int thousandths) => aiQuantity(thousandths / 1000);
int _thousandths(double v) => saleQuantityThousandths(aiQuantity(v))!.toInt();
String _cut(String text, int most) => text.runes.length <= most
    ? text
    : String.fromCharCodes(text.runes.take(most));

/// One spoken addition, not a bill line: two of them may share a line.
@immutable
class VoiceItem {
  final String ref;
  final VoiceStatus status;

  /// What was said.
  final String mention, unit;
  final List<String> names;
  final int thousandths;

  /// The item it became on the bill.
  final int? productId;
  final String? productName, productUnit;

  /// How many items may be meant. Not saved, so null on a reopened bill.
  final int? matches;

  /// The item was the only one that fits, or was chosen before among several.
  /// It is on the bill and counted; the merchant is asked to check it.
  final bool check;

  /// It was added because of an earlier choice.
  final bool recalled;

  /// The few items that fit an unclear one, to choose with one tap. Not saved.
  final List<Product> close;

  const VoiceItem({
    required this.ref,
    required this.status,
    required this.mention,
    required this.unit,
    required this.names,
    required this.thousandths,
    this.productId,
    this.productName,
    this.productUnit,
    this.matches,
    this.check = false,
    this.recalled = false,
    this.close = const [],
  });

  int get number => int.parse(ref.substring(1));
  String get quantity => _quantity(thousandths);
  String get name => productName ?? mention;
  String get shownUnit =>
      productId != null ? productUnit ?? '' : (unit == 'catalog' ? '' : unit);
  bool get unclear =>
      status == VoiceStatus.needsChoice || status == VoiceStatus.notFound;

  /// The item that was asked for. [mention] is raw speech and may hold only the
  /// quantity ("दो पैकेट"), so the model's name for the item comes first. The
  /// merchant sees this name, and choices are remembered by it.
  String get asked => spokenName(mention, names);

  SpokenItem get spoken =>
      SpokenItem(ref, asked, unit, thousandths / 1000, names: names);

  VoiceItem _with({
    VoiceStatus? status,
    int? thousandths,
    Product? product,
    bool? check,
  }) => VoiceItem(
    ref: ref,
    status: status ?? this.status,
    mention: mention,
    unit: unit,
    names: names,
    thousandths: thousandths ?? this.thousandths,
    productId: product?.id ?? productId,
    productName: product?.name ?? productName,
    productUnit: product?.unit ?? productUnit,
    matches: matches,
    check: check ?? this.check,
    recalled: product == null && recalled,
    close: close,
  );

  /// `voice_item` of the contract. Never a price.
  Json get wire => {
    'ref': ref,
    'status': status.wire,
    'name': _cut(name, 200),
    'quantity': quantity,
    'unit': _cut(shownUnit, 40),
  };

  Json toJson() => {
    'ref': ref,
    'status': status.wire,
    'mention': mention,
    'unit': unit,
    'names': names,
    'quantity': thousandths,
    'product_id': ?productId,
    'product_name': ?productName,
    'product_unit': ?productUnit,
    if (check) 'check': true,
    if (recalled) 'recalled': true,
  };

  factory VoiceItem.fromJson(Json json) => VoiceItem(
    ref: json['ref'] as String,
    status: VoiceStatus.values.singleWhere((s) => s.wire == json['status']),
    mention: json['mention'] as String,
    unit: json['unit'] as String,
    names: (json['names'] as List).cast<String>(),
    thousandths: json['quantity'] as int,
    productId: json['product_id'] as int?,
    productName: json['product_name'] as String?,
    productUnit: json['product_unit'] as String?,
    check: json['check'] == true,
    recalled: json['recalled'] == true,
  );
}

/// What the shop has for the items of one call.
class _Found {
  final ops = <SpokenItem>[];
  final lines = <SpokenItem, Product>{};
  final check = <SpokenItem>{}, recalled = <SpokenItem>{};
  final matches = <SpokenItem, ItemMatch>{};

  /// For an unclear item: what fits, an earlier choice first.
  final offer = <SpokenItem, List<Product>>{};

  _Found(List<SpokenItem> said, ItemMatcher matcher, BillerMemory? memory) {
    for (final op in said) {
      final match = matcher.find(op);
      var product = match.sure;
      var ask = false, known = false;
      var offer = match.offer;
      if (product == null) {
        final before = memory?.recall(spokenName(op.mention, op.names));
        final chosen = before == null ? null : matcher.byUuid(before.uuid);
        if (chosen != null && op.nearUnit(chosen)) {
          // An earlier choice never decides between several items that fit: the
          // next customer may want another one. It is only offered first.
          final others = match.close.where((p) => p.id != chosen.id);
          if (others.isEmpty) {
            product = chosen;
            known = true;
            ask =
                match.close.isEmpty ||
                !(op.sameUnit(chosen) || before!.units.contains(op.unit));
          } else {
            offer = [chosen, ...others];
          }
        } else {
          product = match.likely;
          ask = product != null && !op.exact(product);
        }
      }
      // From here on a matched item has the quantity in its own unit.
      final item = product == null ? op : op.soldAs(product);
      ops.add(item);
      matches[item] = match;
      this.offer[item] = offer;
      if (product != null) lines[item] = product;
      if (ask) check.add(item);
      if (known) recalled.add(item);
    }
  }
}

class _Call {
  final int seq;
  final ToolCall call;
  final BillerLink link;

  /// Matching starts as soon as the call arrives.
  final Future<_Found?> match;
  final BillerTiming timing;
  _Call(this.seq, this.call, this.link, this.match, this.timing);
}

/// One live connection. Results of an older connection are never sent on a
/// newer one.
class BillerLink {
  final BillerItems _items;
  final void Function(Json) _send;
  BillerLink._(this._items, this._send);
  bool get _open => identical(_items._link, this);

  void receive(int seq, ToolCall call, [BillerTiming? timing]) {
    if (_open) _items._receive(seq, call, this, timing ?? BillerTiming());
  }

  void close() {
    if (_open) _items._link = null;
  }
}

/// What voice added to the open bill, and the only code that lets voice change
/// it. Calls are matched side by side and written one by one in spoken order.
class BillerItems extends ChangeNotifier {
  final BillerHost host;
  final BillerMemory? memory;
  BillerItems(this.host, {this.memory});

  static const _maxRef = 9999, _maxState = 100, _maxBatch = 20;

  /// Calls are only repeated soon after they were made.
  static const _maxApplied = 200;

  int _next = 1;
  final _items = <String, VoiceItem>{};
  final _applied = <String, ToolResult>{};
  final _undo = <String, ({VoiceItem before, VoiceItem? after})>{};
  final _queue = <_Call>[];

  /// Items changed by touch that the server has not been told about.
  final _touched = <String>{};
  BillerLink? _link;
  Future<void>? _pump;
  bool _writing = false, _disposed = false;

  List<VoiceItem> get items =>
      _items.values.toList()..sort((a, b) => a.number.compareTo(b.number));
  List<VoiceItem> get unclear => [
    for (final item in items)
      if (item.unclear) item,
  ];

  /// On the bill, but the merchant should look at them.
  List<VoiceItem> get toCheck => [
    for (final item in items)
      if (item.check && !item.unclear) item,
  ];

  /// Completes when every received call is written and saved.
  Future<void> get settled async {
    while (_pump != null) {
      await _pump;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _link = null;
    super.dispose();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  // ── Saved with the bill ──

  Json toJson() => _next == 1 && _applied.isEmpty
      ? const {}
      : {
          'version': 1,
          'next': _next,
          'items': [for (final item in items) item.toJson()],
          'applied': [
            for (final r in _applied.values)
              {
                'id': r.callId,
                'name': r.name,
                'result': r.result,
                if (r.isError) 'error': true,
              },
          ],
        };

  /// Opens the voice items saved with a bill; null for a bill without any.
  void load(Json? saved) {
    _items.clear();
    _applied.clear();
    _undo.clear();
    _touched.clear();
    _next = 1;
    try {
      if (saved != null && saved['version'] == 1) {
        _next = saved['next'] as int;
        for (final json in (saved['items'] as List).cast<Json>()) {
          final item = VoiceItem.fromJson(json);
          _items[item.ref] = item;
        }
        for (final json in (saved['applied'] as List).cast<Json>()) {
          final id = json['id'] as String;
          _applied[id] = ToolResult(
            id,
            json['name'] as String,
            json['result'] as Json,
            isError: json['error'] == true,
          );
        }
      }
    } catch (error, stack) {
      // The bill's own lines are saved separately and stay usable.
      AppLog.error('Read voice items', error.runtimeType, stack);
    }
    _changed();
  }

  // ── Voice ──

  /// Starts a connection. [send] gets `tool.result` and `bill.changed`.
  /// Everything before it is covered by [state].
  BillerLink open(void Function(Json) send) {
    _touched.clear();
    return _link = BillerLink._(this, send);
  }

  /// `bill.state`: voice items only, the newest hundred.
  Json get state {
    final all = items;
    return {
      'type': 'bill.state',
      'items': [
        for (final item in all.skip(
          all.length > _maxState ? all.length - _maxState : 0,
        ))
          item.wire,
      ],
    };
  }

  void _receive(int seq, ToolCall call, BillerLink link, BillerTiming timing) {
    final known =
        _applied.containsKey(call.callId) ||
        _queue.any((c) => c.call.callId == call.callId);
    final match = known || call.name != 'propose_bill'
        ? Future<_Found?>.value()
        : _match(call.arguments, timing);
    // The write below reports a failure; it must not surface before its turn.
    match.ignore();
    final at = _queue.indexWhere((c) => c.seq > seq);
    _queue.insert(
      at < 0 ? _queue.length : at,
      _Call(seq, call, link, match, timing),
    );
    _pump ??= _run().whenComplete(() => _pump = null);
  }

  Future<_Found> _match(Json arguments, BillerTiming timing) async {
    final ops = readSpokenItems(arguments);
    final watch = Stopwatch()..start();
    final catalog = await host.catalog();
    timing.add('catalog', watch.elapsedMilliseconds);
    await memory?.load();
    watch.reset();
    final found = _Found(ops, ItemMatcher(catalog), memory);
    timing.add('match', watch.elapsedMilliseconds);
    return found;
  }

  Future<void> _run() async {
    while (_queue.isNotEmpty) {
      final next = _queue.first;
      _Found? match;
      Object? failure;
      try {
        match = await next.match;
      } catch (error) {
        failure = error;
      }
      if (!identical(_queue.first, next)) continue;
      _writing = true;
      // Finding the item, and waiting for the calls before it.
      next.timing.step('until its turn');
      final id = next.call.callId;
      var result = _applied[id];
      try {
        if (failure != null) throw failure;
        result ??= await switch (next.call.name) {
          'propose_bill' => _propose(id, match!, next.timing),
          'set_bill_customer' => _customer(id, next.call.arguments),
          _ => _correct(id, next.call.arguments),
        };
      } on AiInputError catch (error) {
        result = _remember(
          ToolResult(id, next.call.name, {
            'error': _cut(error.reason, 200),
          }, isError: true),
        );
      } catch (error, stack) {
        AppLog.error('Voice billing', error.runtimeType, stack);
        // Not remembered: nothing was changed, so it may be tried again.
        result = ToolResult(id, next.call.name, const {
          'error': 'The phone could not change the bill',
        }, isError: true);
      } finally {
        _writing = false;
        _queue.remove(next);
      }
      next.timing.step('save');
      if (next.link._open) {
        next.link._send({'type': 'tool.result', ...result.json});
      }
      next.timing.log(_outcome(result));
      _tell();
    }
  }

  /// Counts only, for the timing log.
  String _outcome(ToolResult result) {
    if (result.isError) return '${result.name} failed';
    final items = result.result['items'];
    if (items is! List) return result.name;
    final added = items.where((i) => i['status'] == VoiceStatus.added.wire);
    final check = added.where((i) => _items[i['ref']]?.check == true);
    return '${result.name} added ${added.length} check ${check.length} '
        'unclear ${items.length - added.length}';
  }

  ToolResult _remember(ToolResult result) {
    _applied[result.callId] = result;
    while (_applied.length > _maxApplied) {
      _applied.remove(_applied.keys.first);
    }
    return result;
  }

  /// Saves, or takes everything back with [revert].
  Future<void> _save(String callId, void Function() revert) async {
    _changed();
    try {
      await host.save();
    } catch (_) {
      _applied.remove(callId);
      revert();
      _changed();
      rethrow;
    }
  }

  Future<ToolResult> _propose(
    String callId,
    _Found match,
    BillerTiming timing,
  ) async {
    if (_next + match.ops.length - 1 > _maxRef) {
      throw const AiInputError('This bill has too many voice items');
    }
    if (match.ops.first.customerName case final name?) {
      try {
        await host.customer(name);
      } catch (error, stack) {
        // The items are added either way.
        AppLog.error('Voice customer', error.runtimeType, stack);
      }
    }
    await host.prepare({for (final p in match.lines.values) p.id!});
    timing.step('prices');
    final now = <VoiceItem>[];
    for (final op in match.ops) {
      final amount = _thousandths(op.quantity);
      final product = match.lines[op];
      final onBill = product != null && host.change(product.id!, amount);
      final item = VoiceItem(
        ref: 'v${_next++}',
        status: onBill
            ? VoiceStatus.added
            : product != null || match.matches[op]!.options.isNotEmpty
            ? VoiceStatus.needsChoice
            : VoiceStatus.notFound,
        mention: op.mention,
        unit: op.unit,
        names: op.names,
        thousandths: amount,
        productId: onBill ? product.id : null,
        productName: onBill ? product.name : null,
        productUnit: onBill ? product.unit : null,
        matches: match.matches[op]!.options.length,
        check: onBill && match.check.contains(op),
        recalled: onBill && match.recalled.contains(op),
        close: onBill ? const [] : match.offer[op]!,
      );
      now.add(item);
      _items[item.ref] = item;
    }
    final result = _remember(
      ToolResult(callId, 'propose_bill', {
        'items': [for (final item in now) item.wire],
      }),
    );
    await _save(callId, () {
      for (final item in now) {
        // Changed by touch meanwhile: it is the merchant's now.
        if (!identical(_items[item.ref], item)) continue;
        if (!item.unclear) host.change(item.productId!, -item.thousandths);
        _items.remove(item.ref);
      }
    });
    final added = [
      for (final item in now)
        if (item.status == VoiceStatus.added) item,
    ];
    if (added.isNotEmpty) host.added(added);
    return result;
  }

  /// A name said without an item. The server is never told whether it is saved.
  Future<ToolResult> _customer(String callId, Json arguments) async {
    await host.customer(readSpokenCustomer(arguments));
    final result = _remember(
      ToolResult(callId, 'set_bill_customer', const {'status': 'noted'}),
    );
    // A name stays on the bill page even when this save fails; the next
    // change saves it.
    await _save(callId, () {});
    return result;
  }

  Future<ToolResult> _correct(String callId, Json arguments) async {
    final ask = BillCorrection.read(arguments);
    final before = _items[ask.ref];
    ToolResult answer(String status, [String? quantity]) => _remember(
      ToolResult(callId, 'correct_bill_item', {
        'ref': ask.ref,
        'status': status,
        'quantity': ?quantity,
      }),
    );
    if (before == null || before.status == VoiceStatus.locked) {
      host.refused(before == null ? VoiceRefusal.unknown : VoiceRefusal.locked);
      return answer(before == null ? 'unknown_item' : 'locked');
    }
    final asked = ask.quantity == null ? 0 : _thousandths(ask.quantity!);
    final amount = ask.reduce ? before.thousandths - asked : asked;
    if (amount < 0) {
      host.refused(VoiceRefusal.tooMuch);
      return answer('too_much');
    }
    final after = amount == 0 ? null : before._with(thousandths: amount);
    if (!_swap(before, after)) {
      throw const AiInputError('The bill cannot take this quantity');
    }
    final result = after == null
        ? answer('removed')
        : answer('changed', after.quantity);
    await _save(callId, () {
      if (identical(_items[before.ref], after)) _swap(after, before);
    });
    if (after == null) _forget(before);
    _undo[callId] = (before: before, after: after);
    host.corrected(callId, before, after);
    return result;
  }

  /// Replaces one voice item and moves its line by the difference.
  bool _swap(VoiceItem? from, VoiceItem? to) {
    final item = (from ?? to)!;
    final delta = (to?.thousandths ?? 0) - (from?.thousandths ?? 0);
    if (!item.unclear && delta != 0 && !host.change(item.productId!, delta)) {
      return false;
    }
    if (to == null) {
      _items.remove(item.ref);
    } else {
      _items[item.ref] = to;
    }
    return true;
  }

  // ── Touch ──

  /// Tells the server what was changed by touch, after any write in progress.
  void _tell() {
    final link = _link;
    if (_writing || link == null || _touched.isEmpty) return;
    final refs = _touched.toList();
    _touched.clear();
    for (var i = 0; i < refs.length; i += _maxBatch) {
      final batch = refs.skip(i).take(_maxBatch);
      link._send({
        'type': 'bill.changed',
        'changed': [for (final ref in batch) ?_items[ref]?.wire],
        'removed': [
          for (final ref in batch)
            if (!_items.containsKey(ref)) ref,
        ],
      });
    }
  }

  void _touch(Iterable<String> refs) {
    _touched.addAll(refs);
    _changed();
    _tell();
  }

  static bool _open(VoiceItem? item) =>
      item != null && (item.unclear || item.check);

  /// The merchant picked [product] for an unclear item, or instead of one to
  /// check. False when the bill cannot take it.
  Future<bool> choose(String ref, Product product) async {
    if (!_open(_items[ref])) return false;
    await host.prepare([product.id!]);
    final item = _items[ref];
    if (item == null || !_open(item)) return false;
    if (item.productId == product.id) {
      await confirm(ref);
      return true;
    }
    final amount = _thousandths(item.spoken.soldAs(product).quantity);
    if (!host.change(product.id!, amount)) return false;
    if (!item.unclear && !host.change(item.productId!, -item.thousandths)) {
      host.change(product.id!, -amount);
      return false;
    }
    _items[ref] = item._with(
      status: VoiceStatus.added,
      thousandths: amount,
      product: product,
      check: false,
    );
    _touch([ref]);
    await host.save();
    await _keep(item, product.uuid);
    return true;
  }

  /// The merchant says that the item to check is right.
  Future<void> confirm(String ref) async {
    final item = _items[ref];
    if (item == null || !item.check) return;
    _items[ref] = item._with(check: false);
    _changed();
    await host.save();
    final catalog = await host.catalog();
    await _keep(
      item,
      catalog.where((p) => p.id == item.productId).firstOrNull?.uuid,
    );
  }

  Future<void> _keep(VoiceItem item, String? uuid) async {
    try {
      await memory?.remember(item.asked, item.unit, uuid);
    } catch (error, stack) {
      // The bill is right either way.
      AppLog.error('Keep voice choice', error.runtimeType, stack);
    }
  }

  /// An item that was only there because of an earlier choice was taken off, so
  /// that choice may be wrong.
  void _forget(VoiceItem item) {
    if (item.recalled) memory?.forget(item.asked).ignore();
  }

  /// The merchant does not want an unclear item, or one to check.
  Future<void> remove(String ref) async {
    final item = _items[ref];
    if (item == null || !_open(item)) return;
    if (!item.unclear && !host.change(item.productId!, -item.thousandths)) {
      return;
    }
    _forget(item);
    _items.remove(ref);
    _touch([ref]);
    await host.save();
  }

  /// Takes back one spoken correction. False when the item changed since.
  Future<bool> undo(String callId) async {
    final change = _undo.remove(callId);
    if (change == null) return false;
    final (:before, :after) = change;
    bool same() => identical(_items[before.ref], after);
    if (!same()) return false;
    if (!_swap(after, before)) {
      if (before.productId case final id?) await host.prepare([id]);
      if (!same() || !_swap(after, before)) return false;
    }
    _touch([before.ref]);
    await host.save();
    return true;
  }

  /// The merchant changed or removed this product's line by hand. Its voice
  /// items can no longer be changed by voice.
  void lineEdited(int? productId) {
    if (productId == null) return;
    final line = host.lineQuantity(productId);
    final refs = <String>[];
    for (final item in items) {
      if (item.unclear || item.productId != productId) continue;
      if (line == null) {
        _forget(item);
        _items.remove(item.ref);
      } else {
        // The contract has room for six digits.
        final shown = line.clamp(1, 999999999);
        if (item.status == VoiceStatus.locked && item.thousandths == shown) {
          continue;
        }
        _items[item.ref] = item._with(
          status: VoiceStatus.locked,
          thousandths: shown,
          // The merchant has just looked at this line.
          check: false,
        );
      }
      refs.add(item.ref);
    }
    if (refs.isNotEmpty) _touch(refs);
  }

  /// The bill was cleared by hand. The numbering goes on, so no reference is
  /// used twice. Returns what [restore] needs to undo it.
  List<VoiceItem> clear() {
    final gone = items;
    _items.clear();
    if (gone.isNotEmpty) _touch([for (final item in gone) item.ref]);
    return gone;
  }

  void restore(List<VoiceItem> gone) {
    for (final item in gone) {
      _items[item.ref] = item;
    }
    if (gone.isNotEmpty) _touch([for (final item in gone) item.ref]);
  }
}
