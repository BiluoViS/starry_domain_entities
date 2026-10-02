import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

/// Position round-trip guard for `WorldInfoEntryModel`.
///
/// The user's authorized decision (change
/// `unify-instant-basis-and-position-parsing`, tasks 4.3-4.5) is: at the
/// parse/import boundary an unknown or unrecognized position string is
/// EXPLICITLY REJECTED with a diagnosable structured error
/// ([InvalidWorldInfoPositionException]). There is no silent fallback to
/// `before_char`, no sentinel, and no preservation of the raw token. The
/// adapter layer maps known aliases only; an unknown value still fails.
///
/// Measured before this change, via the public JSON surface:
///   'at_depth'     -> 0 -> 'before_char'   (silently collapsed)
///   7 / 4 / 5 / -1 -> kept as the int, but formatted 'before_char'
///
/// Both directions now follow the same rule: known input round-trips, unknown
/// input throws. These tests pin the positive path (canonical spellings,
/// aliases, whitespace/case normalization, in-range ints) and the negative path
/// (unknown strings and out-of-range ints raise the structured exception, never
/// a silent 0).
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
    // These silently became 'before_char' before the alignment; now they map
    // to the correct canonical spelling and round-trip.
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
    // represent. Accepting them here keeps the two packages in agreement for
    // the same input string.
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

  group('numeric position: absent field defaults to before_char', () {
    test('a missing `position` parses to 0 (before_char)', () {
      final model = WorldInfoEntryModel.fromJson(<String, dynamic>{
        'uid': 1,
        'key': <String>['k'],
        'content': 'c',
      });
      expect(model.position, 0);
      expect(model.toJson()['position'], 'before_char');
    });
  });

  group(
    'NEGATIVE: positions the compiler knows but this scheme cannot encode',
    () {
      // Previously these silently collapsed to 'before_char'. Under the
      // authorized reject rule they raise [InvalidWorldInfoPositionException] at
      // the parse boundary rather than being mistaken for a deliberate position.
      const unrepresentable = <String>[
        'at_depth',
        'atdepth',
        'outlet',
        'antop',
        'anbottom',
        'before_author_note',
        'after_author_note',
        'not_a_position',
        '',
        '   ',
      ];

      for (final name in unrepresentable) {
        test('"$name" rejects with InvalidWorldInfoPositionException', () {
          expect(
            () => parsePosition(name),
            throwsA(isA<InvalidWorldInfoPositionException>()),
          );
        });
      }
    },
  );

  group('NEGATIVE: out-of-range numeric positions are rejected', () {
    // The int no longer survives on the model as a silently-mis-positioned
    // value; the parse boundary throws instead.
    for (final value in <int>[4, 5, 7, -1, -5]) {
      test('$value rejects with InvalidWorldInfoPositionException', () {
        expect(
          () => parsePosition(value),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
      });
    }
  });

  group('NEGATIVE: non-position shapes are rejected loudly', () {
    // A bool used to stringify ("true" -> not parsed -> collapse to 0) and a
    // List/Map the same way. None of these is a position; they must raise
    // rather than land on the model as a silent `before_char`.
    test('bool true rejects', () {
      expect(
        () => parsePosition(true),
        throwsA(isA<InvalidWorldInfoPositionException>()),
      );
    });
    test('bool false rejects', () {
      expect(
        () => parsePosition(false),
        throwsA(isA<InvalidWorldInfoPositionException>()),
      );
    });
    test('List rejects', () {
      expect(
        () => parsePosition(<dynamic>['before_char']),
        throwsA(isA<InvalidWorldInfoPositionException>()),
      );
    });
    test('Map rejects', () {
      expect(
        () => parsePosition(<String, dynamic>{'position': 'before_char'}),
        throwsA(isA<InvalidWorldInfoPositionException>()),
      );
    });
  });

  group('NEGATIVE: every double is rejected, whole or fractional', () {
    // The accepted numeric form is exactly a Dart `int`. A JSON number that
    // arrives as a double -- even a whole-number `2.0` (numerically 0..3), a
    // fractional `1.7` (previously truncated silently), an out-of-range value,
    // or NaN/Infinity -- is not an `int` and raises rather than being accepted.
    for (final value in <double>[
      0.0,
      1.0,
      2.0,
      3.0, // whole-number doubles: numerically 0..3 but still doubles
      4.0,
      -1.0, // out of range
      1.7,
      2.5,
      0.9, // fractional (previously truncated to an int silently)
      double.nan,
      double.infinity,
    ]) {
      test('$value rejects with InvalidWorldInfoPositionException', () {
        expect(
          () => parsePosition(value),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
      });
    }
  });

  group('NEGATIVE: numeric strings are not a recognized spelling', () {
    // "1" is not in the adapter's alias table; it is not silently read as the
    // int 1. A real position arrives as a numeric int or a recognized spelling.
    for (final value in <String>['0', '1', '2', '3', '4']) {
      test('"$value" rejects with InvalidWorldInfoPositionException', () {
        expect(
          () => parsePosition(value),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
      });
    }
  });

  group('InvalidWorldInfoPositionException is structured and diagnosable', () {
    test('carries the raw value and an accepted-spelling list', () {
      late InvalidWorldInfoPositionException thrown;
      try {
        parsePosition('at_depth');
      } on InvalidWorldInfoPositionException catch (e) {
        thrown = e;
      }
      expect(thrown.rawValue, 'at_depth');
      expect(thrown.acceptedSpellings, contains('before_char'));
      expect(thrown.acceptedSpellings, contains('after_char'));
      expect(thrown.acceptedSpellings, isNot(contains('at_depth')));
      expect(thrown.toString(), contains('at_depth'));
      expect(thrown.toString(), contains('0..3'));
    });

    test(
      'formatter also rejects an out-of-range code (one model, both ways)',
      () {
        expect(
          () => positionNumberToString(7),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
        expect(
          () => positionNumberToString(-1),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
        // The accepted codes still format.
        expect(positionNumberToString(0), 'before_char');
        expect(positionNumberToString(3), 'after_example');
      },
    );
  });
}
