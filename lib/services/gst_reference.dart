import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/cloud_defaults.dart';
import 'api/http_client_factory.dart';

/// One official HSN (goods) or SAC (services, chapter 99) code.
@immutable
class HsnCode {
  final String code;
  final String description;

  /// The nearest broader code with a meaningful description, shown beside
  /// vague entries such as "Other" (640399 sits under 6403 Footwear ...).
  final HsnCode? parent;

  const HsnCode(this.code, this.description, {this.parent});

  bool get isService => code.startsWith('99');

  /// True for entries that say little on their own ("Other", "Others:").
  bool get isVague => _vague(description);

  static bool _vague(String text) {
    final t = text.trim().toLowerCase();
    if (t.length < 3 || RegExp(r'^[^a-z]*$').hasMatch(t)) return true;
    // "Other", "Other, of cotton": short. "Other footwear with outer
    // soles of rubber ..." says enough on its own.
    return RegExp(r'^others?\b').hasMatch(t) &&
        t.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).length <= 4;
  }
}

/// One entry of a CBIC rate notification. A suggestion only: the wording and
/// condition decide whether it fits, so the user always picks.
@immutable
class GstRateRow {
  final String id;
  final bool isService;
  final List<String> prefixes;
  final String description;
  final double rate;
  final double? cess;
  final String condition;
  final String source;
  final String effectiveFrom;

  const GstRateRow({
    required this.id,
    required this.isService,
    required this.prefixes,
    required this.description,
    required this.rate,
    required this.cess,
    required this.condition,
    required this.source,
    required this.effectiveFrom,
  });

  /// Nil rows come from the exemption notification (10/2025-CT(R)): the item
  /// is Tax Exempt, not taxable at 0%.
  bool get isExempt => rate == 0;

  /// Length of the longest prefix covering [code], or 0 when none does.
  int matchLength(String code) {
    var best = 0;
    for (final p in prefixes) {
      if (code.startsWith(p) && p.length > best) best = p.length;
    }
    return best;
  }
}

/// The HSN/SAC list and GST rate suggestions. Downloaded from the Storely API
/// the first time it is needed and kept on the phone ([GstReferenceStore]).
class GstReference {
  static const _maxResults = 60;

  final String? asOf;
  final List<HsnCode> codes;
  final List<GstRateRow> rates;

  /// Each code's own words (description plus its search words), and those
  /// plus every broader heading's, as " word word ..." so a word start is a
  /// match on " $query".
  final List<String> _ownText;
  final List<String> _fullText;

  /// Each code's search words as whole phrases ("mobile", "chai patti"): a
  /// query that is exactly one of them ranks that code first.
  final List<Set<String>> _phrases;

  GstReference._(
    this.asOf,
    this.codes,
    this.rates,
    this._ownText,
    this._fullText,
    this._phrases,
  );

  static final _separators = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

  /// Lower case, punctuation to spaces. Hindi spellings are folded so फ़ोन
  /// matches फोन (nukta) and गेहूँ matches गेहूं (chandrabindu).
  static String _words(String text) {
    final t = text
        .toLowerCase()
        .replaceAll('\u093C', '')
        .replaceAll('\u0901', '\u0902')
        .replaceAll(_separators, ' ')
        .trim();
    return ' $t ';
  }

  /// What each query word may match: word starts (" shoe") or, for the
  /// "es" plural, a whole word (" box "), so "shoes" finds "shoe" and
  /// "boxes" finds "box" without "sho" matching "short".
  static List<List<String>> _queryWords(String query) => [
    for (final w in _words(query).trim().split(' '))
      if (w.isNotEmpty)
        [
          ' $w',
          if (w.length > 3 && w.endsWith('s') && !w.endsWith('ss')) ...[
            ' ${w.substring(0, w.length - 1)}',
            if (w.endsWith('es')) ' ${w.substring(0, w.length - 2)} ',
          ],
        ],
  ];

  bool get isEmpty => codes.isEmpty;

  /// Tests can supply their own list instead of the phone's copy.
  @visibleForTesting
  static Future<GstReference> Function()? testLoader;

  /// The phone's copy, downloading it once if needed. Throws
  /// [GstReferenceException] when it cannot be had right now.
  static Future<GstReference> load() =>
      (testLoader ?? GstReferenceStore.instance.load)();

  @visibleForTesting
  static GstReference parse(String text) {
    final body = jsonDecode(text) as Map<String, dynamic>;
    if (body['version'] != 1) {
      throw const FormatException('Unknown GST reference version');
    }
    final raw = <String, String>{
      for (final row in body['codes'] as List)
        (row as List)[0] as String: row[1] as String,
    };
    // Everyday and Hindi words ("chappal", "चावल") count as part of the
    // listed codes' descriptions. Optional: older lists have none.
    final extra = <String, StringBuffer>{};
    final phrases = <String, Set<String>>{};
    for (final row in (body['words'] as List?) ?? const []) {
      final words = [for (final w in (row as List)[1] as List) w as String];
      for (final code in row[0] as List) {
        (extra[code as String] ??= StringBuffer()).write(' ${words.join(' ')}');
        (phrases[code] ??= {}).addAll(words.map((w) => _words(w).trim()));
      }
    }
    String own(String code, String text) => '$text${extra[code] ?? ''}';
    // Broader headings are the code's shorter prefixes (2, 4, 6 digits).
    final byCode = <String, HsnCode>{};
    final codes = <HsnCode>[];
    final ownText = <String>[];
    final fullText = <String>[];
    for (final entry in raw.entries) {
      final code = entry.key;
      HsnCode? parent;
      final heading = StringBuffer();
      for (var n = code.length - 2; n >= 2; n -= 2) {
        final up = code.substring(0, n);
        final text = raw[up];
        if (text == null) continue;
        heading.write(' ${own(up, text)}');
        if (parent == null && !HsnCode._vague(text)) {
          parent = byCode[up] ?? HsnCode(up, text);
        }
      }
      final item = HsnCode(code, entry.value, parent: parent);
      byCode[code] = item;
      codes.add(item);
      final mine = own(code, entry.value);
      ownText.add(_words(mine));
      fullText.add(_words('$mine$heading'));
    }
    final rates = [
      for (final row in body['rates'] as List)
        GstRateRow(
          id: (row as List)[0] as String,
          isService: row[1] == 'services',
          prefixes: [for (final p in row[2] as List) p as String],
          description: row[3] as String,
          rate: (row[4] as num).toDouble(),
          cess: (row[5] as num?)?.toDouble(),
          condition: row[6] as String,
          source: row[7] as String,
          effectiveFrom: row[8] as String,
        ),
    ];
    return GstReference._(
      body['as_of'] as String?,
      codes,
      rates,
      ownText,
      fullText,
      [for (final c in codes) phrases[c.code] ?? const {}],
    );
  }

  /// Codes for a search. Digits match the start of a code. Words match the
  /// start of words in the code's description or in its broader headings
  /// (so "footwear" finds 640399 "Other" under 6403 Footwear). Order: codes
  /// with the query as one of their search words ("mobile" -> 8517), then
  /// codes whose own description matches, then the rest; within each,
  /// shorter (broader) codes first.
  List<HsnCode> search(String query) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final digits = RegExp(r'^[0-9]+$').hasMatch(q);
    final words = digits ? const <List<String>>[] : _queryWords(q);
    if (!digits && words.isEmpty) return const [];
    bool all(String text) => words.every((forms) => forms.any(text.contains));
    final phrase = _words(q).trim();
    final hits = <(int, HsnCode)>[];
    for (var i = 0; i < codes.length; i++) {
      final code = codes[i];
      if (digits) {
        if (code.code.startsWith(q)) hits.add((0, code));
      } else if (_phrases[i].contains(phrase)) {
        hits.add((0, code));
      } else if (all(_ownText[i])) {
        hits.add((1, code));
      } else if (all(_fullText[i])) {
        hits.add((2, code));
      }
    }
    hits.sort((a, b) {
      final byTier = a.$1.compareTo(b.$1);
      if (byTier != 0) return byTier;
      final byLength = a.$2.code.length.compareTo(b.$2.code.length);
      return byLength != 0 ? byLength : a.$2.code.compareTo(b.$2.code);
    });
    return [for (final h in hits.take(_maxResults)) h.$2];
  }

  HsnCode? codeOf(String code) {
    for (final c in codes) {
      if (c.code == code) return c;
    }
    return null;
  }

  /// Rate rows covering [code], most specific first (same order as the server).
  List<GstRateRow> ratesFor(String code) {
    final hits = [
      for (final r in rates)
        if (r.matchLength(code) > 0) r,
    ];
    hits.sort((a, b) {
      final byLength = b.matchLength(code).compareTo(a.matchLength(code));
      if (byLength != 0) return byLength;
      final byRate = a.rate.compareTo(b.rate);
      return byRate != 0 ? byRate : a.id.compareTo(b.id);
    });
    return hits;
  }
}

enum GstReferenceProblem {
  /// No copy on the phone yet and the server could not be reached.
  offline,

  /// No server in this build, or it answered with something unusable.
  unavailable,
}

class GstReferenceException implements Exception {
  final GstReferenceProblem problem;
  const GstReferenceException(this.problem);

  @override
  String toString() => 'GstReferenceException($problem)';
}

/// Keeps the downloaded list in the app's private storage: one download, then
/// offline use. A copy older than a day is re-checked in the background with
/// its ETag, so an unchanged list costs only an empty 304 answer.
class GstReferenceStore {
  GstReferenceStore({
    required this.endpoint,
    required Future<Directory> Function() folder,
    required http.Client Function() client,
    DateTime Function()? now,
  }) : _folder = folder,
       _client = client,
       _now = now ?? DateTime.now;

  static final instance = GstReferenceStore(
    endpoint: CloudDefaults.apiAvailable
        ? Uri.parse(CloudDefaults.apiUrl).resolve('/v1/reference/gst')
        : null,
    folder: getApplicationSupportDirectory,
    client: createApiHttpClient,
  );

  static const _staleAfter = Duration(days: 1);
  static const _timeout = Duration(seconds: 30);

  /// Null when this build has no Storely API.
  final Uri? endpoint;
  final Future<Directory> Function() _folder;
  final http.Client Function() _client;
  final DateTime Function() _now;

  GstReference? _memory;
  Future<GstReference>? _loading;
  Future<void>? _refreshing;

  Future<GstReference> load() {
    final ready = _memory;
    if (ready != null) return Future.value(ready);
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  Future<(File, File)> _files() async {
    final dir = Directory('${(await _folder()).path}/gst');
    await dir.create(recursive: true);
    return (
      File('${dir.path}/gst_reference.json'),
      File('${dir.path}/gst_reference.etag'),
    );
  }

  Future<GstReference> _load() async {
    final (data, tag) = await _files();
    if (await data.exists() && await tag.exists()) {
      try {
        final ref = await compute(
          GstReference.parse,
          await data.readAsString(),
        );
        _memory = ref;
        final checked = await tag.lastModified();
        if (_now().difference(checked) > _staleAfter) unawaited(refresh());
        return ref;
      } on FormatException {
        // A damaged copy: fetch a fresh one below.
      }
    }
    final fresh = await _download(etag: null);
    if (fresh == null) {
      throw const GstReferenceException(GstReferenceProblem.unavailable);
    }
    return fresh;
  }

  /// Asks the server whether a newer list exists; quiet on any failure.
  /// A second call while one is running waits for that one.
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    try {
      final (_, tag) = await _files();
      final etag = await tag.exists() ? await tag.readAsString() : null;
      await _download(etag: etag);
    } on GstReferenceException {
      // Keep using the copy we have.
    } on FileSystemException {
      // Storage trouble: try again next time.
    }
  }

  /// Downloads and stores the list. Null when the server says ours is current.
  Future<GstReference?> _download({required String? etag}) async {
    final url = endpoint;
    if (url == null) {
      throw const GstReferenceException(GstReferenceProblem.unavailable);
    }
    final client = _client();
    final http.Response response;
    try {
      response = await client
          .get(
            url,
            headers: {
              'Accept': 'application/json',
              'Accept-Encoding': 'gzip',
              'If-None-Match': ?etag,
            },
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const GstReferenceException(GstReferenceProblem.offline);
    } on SocketException {
      throw const GstReferenceException(GstReferenceProblem.offline);
    } on http.ClientException {
      throw const GstReferenceException(GstReferenceProblem.offline);
    } finally {
      client.close();
    }
    final (data, tag) = await _files();
    if (response.statusCode == 304 && etag != null) {
      await tag.setLastModified(_now());
      return null;
    }
    final served = response.headers['etag'];
    final normalizedServed = served?.replaceFirst(RegExp(r'^W/'), '');
    final body = response.bodyBytes;
    // The ETag is the SHA-256 of the exact bytes (allowing weak proxy ETags):
    // a cut-off or altered body never replaces a good copy.
    if (response.statusCode != 200 ||
        normalizedServed == null ||
        normalizedServed != '"${sha256.convert(body)}"') {
      throw const GstReferenceException(GstReferenceProblem.unavailable);
    }
    final GstReference ref;
    try {
      ref = await compute(GstReference.parse, utf8.decode(body));
    } on FormatException {
      throw const GstReferenceException(GstReferenceProblem.unavailable);
    }
    final temp = File('${data.path}.tmp');
    await temp.writeAsBytes(body, flush: true);
    await temp.rename(data.path);
    await tag.writeAsString(normalizedServed, flush: true);
    _memory = ref;
    return ref;
  }
}
