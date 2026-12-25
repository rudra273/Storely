import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/screens/ai/stocker.dart';

import 'ai_contract.dart';

final testPhoto = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// A reply of the contract for one of its cases.
Json stockerReply(String job, String id) {
  final found = aiCases('stocker_$job').singleWhere((c) => c['id'] == id);
  return jsonDecode(
        jsonEncode({
          'v': 3,
          'job': job,
          'status':
              found['status'] ??
              (found['reply'] == null ? 'not_a_bill' : 'read'),
          ...?found['reply'] as Json?,
          'reads_left': 1,
        }),
      )
      as Json;
}

/// Answers in turn. Every request must fit the contract.
class FakeStocker implements Stocker {
  final answers = <Object>[];
  final requests = <Json>[];
  String? problem;
  bool agrees = true;
  List<Uint8List> photos = [testPhoto];

  @override
  Future<({int left, String? problem})> access() async =>
      (left: problem == null ? 2 : 0, problem: problem);
  @override
  Future<bool> agree(BuildContext context) async => agrees;
  @override
  Future<List<Uint8List>> pick(String from) async => photos;
  @override
  Future<Json> read(Json request) async {
    expect(messageProblem('stocker_request', request), isNull);
    requests.add(request);
    final answer = answers.removeAt(0);
    if (answer is! Json) throw answer;
    expect(messageProblem('stocker_reply', answer), isNull);
    return answer;
  }
}
