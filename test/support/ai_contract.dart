import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

typedef Json = Map<String, dynamic>;

/// The shared Storely AI contract v3, copied unchanged from docs/ai-contract.
Json aiFixture(String path) =>
    jsonDecode(File('test/fixtures/ai/v3/$path').readAsStringSync()) as Json;

List<Json> aiCases(String name) =>
    (aiFixture('cases/$name.json')['cases'] as List).cast<Json>();

final _messages = aiFixture('messages.schema.json');
final _tools = aiFixture('tools.json');

Json aiTool(String name) => (_tools['tools'] as List).cast<Json>().singleWhere(
  (t) => t['name'] == name,
);

/// What is wrong with [message], or null when it fits [schema] in
/// `messages.schema.json`.
String? messageProblem(String schema, Object? message) =>
    _problem((_messages[r'$defs'] as Json)[schema] as Json, message, _messages);

/// One entry of `tool_results`, as sent in a chat request.
String? toolResultProblem(Object? value) {
  final request = (_messages[r'$defs'] as Json)['chat_request'] as Json;
  final later = (request['oneOf'] as List)[1] as Json;
  final results = (later['properties'] as Json)['tool_results'] as Json;
  return _problem(results['items'] as Json, value, _messages);
}

String? argumentsProblem(String tool, Object? value) =>
    _problem(aiTool(tool)['arguments'] as Json, value, _tools);

String? resultProblem(String tool, Object? value) {
  final t = aiTool(tool);
  return _problem(
    (t['result'] ?? (t['results'] as Json)['analyst']) as Json,
    value,
    _tools,
  );
}

/// Only the JSON Schema words the contract uses. An unknown one fails loudly.
const _known = {
  r'$ref', 'type', 'const', 'enum', 'properties', 'required', 'pattern', //
  'additionalProperties', 'items', 'minItems', 'maxItems', 'minLength', //
  'uniqueItems',
  'maxLength', 'minimum', 'maximum', 'oneOf', 'dependentRequired', 'format',
  'default', 'description',
};

String? _problem(Json schema, Object? v, Json root, [String at = r'$']) {
  for (final word in schema.keys) {
    if (!_known.contains(word)) throw UnsupportedError('Schema word $word');
  }
  if (schema[r'$ref'] case final String ref) {
    final [file, path] = ref.split('#/');
    var from = file == 'messages.schema.json' ? _messages : root;
    final home = from;
    for (final part in path.split('/')) {
      from = from[part] as Json;
    }
    return _problem(from, v, home, at);
  }
  if (schema.containsKey('const') && schema['const'] != v) {
    return '$at must be ${schema['const']}';
  }
  if (schema['enum'] case final List<dynamic> values when !values.contains(v)) {
    return '$at must be one of $values';
  }
  if (schema['type'] case final Object type) {
    final types = type is List ? type : [type];
    if (!types.any(
      (t) => switch (t) {
        'object' => v is Map,
        'array' => v is List,
        'string' => v is String,
        'integer' => v is int,
        'boolean' => v is bool,
        'null' => v == null,
        _ => throw UnsupportedError('Type $t'),
      },
    )) {
      return '$at must be $type';
    }
  }
  if (schema['oneOf'] case final List<dynamic> options) {
    final problems = [
      for (final o in options) _problem(o as Json, v, root, at),
    ];
    if (problems.where((p) => p == null).length != 1) {
      return '$at fits none or several: $problems';
    }
  }
  if (v is String) {
    final length = v.runes.length;
    if (length < (schema['minLength'] as int? ?? 0) ||
        length > (schema['maxLength'] as int? ?? length)) {
      return '$at has a bad length';
    }
    if (schema['pattern'] case final String p when !RegExp(p).hasMatch(v)) {
      return '$at does not match $p';
    }
    if (schema['format'] == 'date-time' &&
        !RegExp(
          r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d+)?(Z|[+-]\d\d:\d\d)$',
        ).hasMatch(v)) {
      return '$at is not a date-time';
    }
  }
  if (v is int &&
      (v < (schema['minimum'] as int? ?? v) ||
          v > (schema['maximum'] as int? ?? v))) {
    return '$at is out of range';
  }
  if (v is List) {
    if (v.length < (schema['minItems'] as int? ?? 0) ||
        v.length > (schema['maxItems'] as int? ?? v.length)) {
      return '$at has a bad size';
    }
    if (schema['uniqueItems'] == true && v.toSet().length != v.length) {
      return '$at has the same entry twice';
    }
    if (schema['items'] case final Json items) {
      for (final (i, item) in v.indexed) {
        final p = _problem(items, item, root, '$at[$i]');
        if (p != null) return p;
      }
    }
  }
  if (v is Map) {
    final properties = schema['properties'] as Json? ?? const {};
    for (final key in schema['required'] as List? ?? const []) {
      if (!v.containsKey(key)) return '$at.$key is missing';
    }
    for (final e
        in (schema['dependentRequired'] as Json? ?? const {}).entries) {
      if (v.containsKey(e.key) && !(e.value as List).every(v.containsKey)) {
        return '$at.${e.key} needs ${e.value}';
      }
    }
    for (final e in v.entries) {
      final own = properties[e.key] ?? schema['additionalProperties'];
      if (own == false) return '$at.${e.key} is unknown';
      if (own is Json) {
        final p = _problem(own, e.value, root, '$at.${e.key}');
        if (p != null) return p;
      }
    }
  }
  return null;
}

/// The fields a case names, at every level. Others may be present.
Matcher fieldsOf(Object? value) => switch (value) {
  final Map<dynamic, dynamic> m => allOf([
    isA<Map<dynamic, dynamic>>(),
    for (final e in m.entries) containsPair(e.key, fieldsOf(e.value)),
  ]),
  final List<dynamic> l => equals([for (final i in l) fieldsOf(i)]),
  _ => equals(value),
};
