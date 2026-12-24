import 'package:flutter_test/flutter_test.dart';
import 'package:storely/services/ai/party_match.dart';

/// The website runs the same table in `src/assist/partyMatch.test.ts`.
void main() {
  const saved = [
    'Rameshwar Traders',
    'Ravi',
    'Ravi Kumar',
    'Ravi Shah',
    'Suresh Kumar',
    'सुरेश',
  ];
  for (final (said, only, options, exact) in [
    ('suresh', 'Suresh Kumar', <String>[], false),
    ('Kumar, Suresh', 'Suresh Kumar', <String>[], false),
    ('Ravi Shah', 'Ravi Shah', <String>[], false),
    ('सुरेश', 'सुरेश', <String>[], false),
    ('Ravi', null, ['Ravi', 'Ravi Kumar', 'Ravi Shah'], true),
    ('Kumar', null, ['Ravi Kumar', 'Suresh Kumar'], false),
    ('Ramesh', null, ['Rameshwar Traders'], false),
    ('Ram', null, ['Rameshwar Traders'], false),
    ('Mohan', null, <String>[], false),
    ('Suresh Gupta', null, <String>[], false),
    ('...', null, <String>[], false),
  ]) {
    test('“$said”', () {
      final match = matchParty(said, saved, (name) => name);
      expect(match.only, only);
      expect(match.options, options);
      expect(match.exact, exact);
    });
  }
}
