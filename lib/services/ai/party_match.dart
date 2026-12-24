/// Which saved parties a spoken name may mean. The website keeps the same
/// rule in `src/assist/partyMatch.ts`.
class PartyMatch<T> {
  /// The one party that is certain: added without asking.
  final T? only;

  /// Otherwise the parties to choose from, the exact name first.
  final List<T> options;

  /// One of [options] has exactly this name, so a new one cannot be made.
  final bool exact;

  const PartyMatch({this.only, this.options = const [], this.exact = false});
}

final _breaks = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

List<String> partyWords(String name) => [
  for (final word in name.toLowerCase().split(_breaks))
    if (word.isNotEmpty) word,
];

/// Every word of [said] is a whole word of [name]: "Ramesh" fits "Ramesh
/// Kumar", but "Ram" does not.
bool partyFits(String said, String name) {
  final words = partyWords(name).toSet();
  final spoken = partyWords(said);
  return spoken.isNotEmpty && spoken.every(words.contains);
}

/// The word to search saved parties with before [matchParty].
String partySearchWord(String said) => partyWords(
  said,
).fold('', (best, word) => word.length > best.length ? word : best);

PartyMatch<T> matchParty<T>(
  String said,
  Iterable<T> parties,
  String Function(T) nameOf,
) {
  final key = partyWords(said).join(' ');
  if (key.isEmpty) return const PartyMatch();
  String plain(T party) => partyWords(nameOf(party)).join(' ');
  final fits = [
    for (final party in parties)
      if (partyFits(said, nameOf(party))) party,
  ];
  if (fits.length == 1) return PartyMatch(only: fits.single);
  if (fits.isEmpty) {
    // Part of a word ("Rames"): never certain.
    return PartyMatch(
      options: [
        for (final party in parties)
          if (plain(party).contains(key)) party,
      ],
    );
  }
  final exact = [
    for (final party in fits)
      if (plain(party) == key) party,
  ];
  return PartyMatch(
    options: [
      ...exact,
      for (final party in fits)
        if (!exact.contains(party)) party,
    ],
    exact: exact.isNotEmpty,
  );
}
