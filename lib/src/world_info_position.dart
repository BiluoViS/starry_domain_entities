/// Canonical authored worldbook positions. Foreign spellings belong to codecs.
const List<String> kWorldInfoPositions = <String>[
  'before_char',
  'after_char',
  'before_example',
  'after_example',
  'before_author_note',
  'after_author_note',
  'at_depth',
  'outlet',
];

final class InvalidWorldInfoPositionException implements Exception {
  InvalidWorldInfoPositionException({required this.rawValue});

  final Object rawValue;
  List<String> get acceptedSpellings => kWorldInfoPositions;

  @override
  String toString() =>
      'InvalidWorldInfoPositionException: unrecognized world-info position '
      '"$rawValue". Accepted spellings: ${acceptedSpellings.join(', ')}.';
}

String canonicalWorldInfoPosition(Object? raw) {
  if (raw == null) return 'before_char';
  if (raw is String && kWorldInfoPositions.contains(raw)) return raw;
  throw InvalidWorldInfoPositionException(rawValue: raw);
}
