import 'dart:math' as math;

import '../../models/product.dart';
import 'ai_messages.dart';

/// What the catalog holds for one requested item.
class ItemMatch {
  /// The only item with exactly this name (or code) and unit. It may be added
  /// without asking. Everything else is the merchant's choice.
  final Product? sure;

  /// Items to choose from, best first. Items sold in another unit are included.
  final List<Product> options;

  /// The options whose name holds every word that was said, in a fitting unit.
  /// Nothing here is a spelling guess.
  final List<Product> close;

  /// What to offer with one tap: [close], or else the best guesses.
  final List<Product> offer;

  /// The only item that fits, though its name says more ("Maggi" for "Maggi
  /// Noodles 70g"). Voice billing adds it and asks the merchant to check.
  final Product? likely;
  const ItemMatch(
    this.sure,
    this.options, {
    this.close = const [],
    this.offer = const [],
    this.likely,
  });
}

typedef _Entry = ({Product product, String name, List<String> words});

/// Finds spoken or typed items in the shop's catalog.
///
/// Meaning and translation come from the model (`names`); this only compares
/// spelling. Nothing here knows any product or language.
class ItemMatcher {
  ItemMatcher(Iterable<Product> products)
    : _entries = [
        for (final p in products)
          if (p.id != null)
            (product: p, name: itemName(p.name), words: _words(p.name)),
      ];

  final List<_Entry> _entries;

  Product? byUuid(String uuid) =>
      _entries.where((e) => e.product.uuid == uuid).firstOrNull?.product;

  /// Every word of the request is in the item name.
  static const _full = 2.0;

  /// Same words, so it competes with an exact name.
  static const _same = 2.95;

  ItemMatch find(SpokenItem op, {int limit = 20}) {
    final phrases = [
      for (final phrase in {op.mention, ...op.names})
        if (_words(phrase) case final words when words.isNotEmpty) words,
    ];
    if (phrases.isEmpty) return const ItemMatch(null, []);
    final cache = <String, Map<String, double>>{};
    double like(String asked, String word) =>
        (cache[asked] ??= {})[word] ??= _alike(asked, word);

    final code = op.mention.trim().toLowerCase();
    final ranked = <({Product product, double score, bool unit})>[];
    for (final e in _entries) {
      final p = e.product;
      final unit = op.sameUnit(p);
      if ([p.barcode, p.productCode].any((id) => id?.toLowerCase() == code)) {
        return ItemMatch(unit ? p : null, [p]);
      }
      var best = 0.0;
      for (final (i, words) in phrases.indexed) {
        final score = _score(words, e.words, like);
        // Later names are looser guesses.
        if (score > 0 && score - i * .01 > best) best = score - i * .01;
      }
      if (best > 0) ranked.add((product: p, score: best, unit: unit));
    }
    ranked.sort((a, b) {
      final full = (b.score >= _full ? 1 : 0) - (a.score >= _full ? 1 : 0);
      if (full != 0) return full;
      if (a.unit != b.unit) return a.unit ? -1 : 1;
      final score = b.score.compareTo(a.score);
      return score != 0 ? score : a.product.name.compareTo(b.product.name);
    });
    final rivals = ranked.where((r) => r.score >= _same).toList();
    final only = rivals.length == 1 ? rivals.single.product : null;
    final options = [for (final r in ranked.take(limit)) r.product];
    if (only != null && op.exact(only)) return ItemMatch(only, options);

    bool says(List<String> words, _Entry e) =>
        words.every(e.words.contains) &&
        // A pack size or a single letter alone says nothing about the item.
        words.any((w) => w.length > 2 && !_digit.hasMatch(w));
    // What was said and its likeliest name decide. The other names are looser
    // ("biscuit" for Parle-G) and only help when those two find nothing.
    final main = [
      _words(op.mention),
      if (op.names.isNotEmpty) _words(op.names.first),
    ];
    final loose = [for (final name in op.names.skip(1)) _words(name)];
    List<_Entry> fits(List<List<String>> said) => [
      for (final e in _entries)
        if (said.any((words) => says(words, e))) e,
    ];
    final full = fits(main);
    final single = full.length == 1 ? full.single : null;
    final ids = {
      for (final e in full.isEmpty ? fits(loose) : full) e.product.id,
    };
    final close = [
      for (final p in options)
        if (ids.contains(p.id) && op.nearUnit(p)) p,
    ];

    // "Parle-G 5 rs" fits no name fully, but the best guesses are still useful.
    List<Product> near(List<List<String>> said) => [
      for (final p in options)
        if (op.nearUnit(p) &&
            said.any((words) => _score(words, _words(p.name), like) > 0))
          p,
    ];
    var offer = close;
    if (offer.isEmpty) offer = near(main);
    if (offer.isEmpty) offer = near(loose);
    return ItemMatch(
      null,
      options,
      close: close,
      offer: offer,
      likely: single != null && op.nearUnit(single.product)
          ? single.product
          : null,
    );
  }

  /// Items for text the merchant types while choosing.
  List<Product> search(String text) {
    final found = find(SpokenItem('search', text, 'catalog', 1)).options;
    if (found.isNotEmpty) return found;
    final part = itemName(text);
    return [
      for (final e in _entries)
        if (part.isNotEmpty && e.name.contains(part)) e.product,
    ].take(20).toList();
  }

  /// 2–3 when every requested word is found, 0–1 when only some are, 0 for none.
  static double _score(
    List<String> asked,
    List<String> words,
    double Function(String, String) like,
  ) {
    var sum = 0.0, found = 0, telling = false;
    for (final q in asked) {
      var top = 0.0;
      for (final w in words) {
        final s = like(q, w);
        if (s > top) top = s;
      }
      sum += top;
      if (top > 0) {
        found++;
        // A pack size or a single letter alone says nothing about the item.
        if (q.length > 2 && !_digit.hasMatch(q)) telling = true;
      }
    }
    if (found == asked.length && (telling || asked.length == words.length)) {
      // Among equals, the name with the fewest extra words comes first.
      return _full +
          .96 * sum / asked.length +
          .04 * math.min(1, asked.length / words.length);
    }
    // "tooth paste" and "toothpaste" are the same item.
    final joined = asked.join();
    if (joined.length > 4 && words.join().contains(joined)) return _full + .9;
    return telling ? sum / asked.length : 0;
  }
}

final _digit = RegExp(r'\d');
final _gaps = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);
final _sizes = RegExp(r'(?<=\d)(?=[a-z])', caseSensitive: false);

List<String> _words(String raw) => [
  for (final w in itemName(raw).replaceAll(_sizes, ' ').split(_gaps))
    if (w.isNotEmpty) _single(w),
];

/// "biscuits" and "biscuit" compare equal. Applied to both sides.
String _single(String w) => w.length > 3 && w.endsWith('s') && !w.endsWith('ss')
    ? w.substring(0, w.length - 1)
    : w;

double _alike(String asked, String word) {
  if (asked == word) return 1;
  if (_digit.hasMatch(asked) || _digit.hasMatch(word)) return 0;
  final a = asked.length, b = word.length;
  if (a >= 3 && word.startsWith(asked)) return .85;
  if (a < 4 || b < 4) return 0;
  final allowed = a > 6 || b > 6 ? 2 : 1;
  if ((a - b).abs() > allowed) return 0;
  final edits = _edits(asked, word);
  return edits > allowed ? 0 : .85 - .1 * edits;
}

/// Edit distance where swapping two neighbouring letters counts once.
int _edits(String a, String b) {
  var before = List.filled(b.length + 1, 0);
  var last = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final row = List.filled(b.length + 1, i);
    for (var j = 1; j <= b.length; j++) {
      final same = a[i - 1] == b[j - 1];
      var n = last[j - 1] + (same ? 0 : 1);
      if (last[j] + 1 < n) n = last[j] + 1;
      if (row[j - 1] + 1 < n) n = row[j - 1] + 1;
      if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
        if (before[j - 2] + 1 < n) n = before[j - 2] + 1;
      }
      row[j] = n;
    }
    before = last;
    last = row;
  }
  return last[b.length];
}
