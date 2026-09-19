import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

/// Position round-trip guard for `WorldInfoEntryModel`.
///
/// This package converts position in two directions with two different
/// defaults: the textual parser falls back to `0` and the numeric formatter
/// falls back to `'before_char'`. That pair is what turns a lossy conversion
/// into one that silently CHANGES a value — an entry authored at any position
/// this table does not recognize comes back as `before_char`.
///
/// Measured before the spelling alignment, via the public JSON surface:
///   ' after_char'  -> 0 -> 'before_char'
///   'After_Char'   -> 0 -> 'before_char'
///   'at_depth'     -> 0 -> 'before_char'
///   7 / 4 / 5 / -1 -> preserved as the int, but formatted 'before_char'
///
/// The whitespace and letter-case cases are fixed and asserted green below.
/// The out-of-range numeric cases are asserted as CHARACTERISED, not as
/// correct: the rule for unrecognized input is a contract decision reserved
/// for the user (tasks 4.3-4.5), so these tests pin today's behaviour so that
/// whichever rule is chosen, the change shows up as a test diff rather than
/// silently.
void main() {
  WorldInfoEntryModel parsePosition(Object? raw) =>
      WorldInfoEntryModel.fromJson(<String, dynamic>{
        'uid': 1,
        'key': <String>['k'],
        'content': 'c',
        'position': raw,
      });

  String roundTrip(Object? raw) =>
      parsePosition(raw).toJson()['position'] as String;

  group('textual position: canonical spellings round-trip', () {
    const canonical = <String>[
      'before_char',
      'after_char',
      'before_example',
      'after_example',
    ];

    for (final name in canonical) {
      test('"$name" survives a round trip unchanged', () {
        expect(roundTrip(name), name);
      });
    }
  });

  group('textual position: whitespace and case are normalized', () {
    // Each of these silently became 'before_char' before the alignment.
    const variants = <String, String>{
      ' after_char': 'after_char',
      'after_char ': 'after_char',
      '  after_char  ': 'after_char',
      'After_Char': 'after_char',
      'AFTER_CHAR': 'after_char',
      'Before_Example': 'before_example',
      'AFTER_EXAMPLE': 'after_example',
      '\tafter_char\n': 'after_char',
    };

    variants.forEach((input, expected) {
      test('${input.replaceAll('\n', r'\n').replaceAll('\t', r'\t')} '
          '-> $expected', () {
        expect(roundTrip(input), expected);
      });
    });
  });

  group('textual position: compiler spelling variants are accepted', () {
    // These are the aliases `worldInfoPositionFromString` accepts in
    // starry_prompt_compiler AND that this package's 0..3 scheme can
    // represent. Accepting them here removes a silent divergence between the
    // two packages for the same input string.
    const aliases = <String, String>{
      'after': 'after_char',
      'afterchardefs': 'after_char',
      'before': 'before_char',
      'beforechardefs': 'before_char',
      'emtop': 'before_example',
      'embottom': 'after_example',
    };

    aliases.forEach((input, expected) {
      test('"$input" maps to $expected', () {
        expect(roundTrip(input), expected);
      });
    });
  });

  group('positions the compiler knows but this scheme cannot encode', () {
    // Not a defect being asserted as correct — a boundary being recorded.
    // This package stores position as an int in 0..3 with no code for any of
    // these, so there is nothing to map them onto. They collapse to
    // before_char, and that is visible here rather than hidden.
    const unrepresentable = <String>[
      'at_depth',
      'atdepth',
      'outlet',
      'antop',
      'anbottom',
      'before_author_note',
      'after_author_note',
    ];

    for (final name in unrepresentable) {
      test('"$name" collapses to before_char (no numeric code exists)', () {
        expect(roundTrip(name), 'before_char');
      });
    }
  });

  group('numeric position: in-range values round-trip', () {
    const inRange = <int, String>{
      0: 'before_char',
      1: 'after_char',
      2: 'before_example',
      3: 'after_example',
    };

    inRange.forEach((input, expected) {
      test('$input -> $expected', () {
        expect(roundTrip(input), expected);
        expect(parsePosition(input).position, input);
      });
    });
  });

  group('numeric position: out-of-range is CHARACTERISED, not endorsed', () {
    // The int survives on the model, but the serialized form reports
    // before_char, so a reader of the JSON cannot tell 7 from 0. Pinned so the
    // eventual unknown-input decision cannot land silently.
    for (final value in <int>[4, 5, 7, -1, -5]) {
      test('$value keeps its int but serializes as before_char', () {
        expect(
          parsePosition(value).position,
          value,
          reason: 'the numeric field itself is preserved',
        );
        expect(
          roundTrip(value),
          'before_char',
          reason:
              'today every out-of-range int formats as before_char, making it '
              'indistinguishable from a deliberate 0; see tasks 4.3-4.5',
        );
      });
    }
  });
}
