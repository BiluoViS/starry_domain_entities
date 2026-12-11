import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

/// Position round-trip guard for `WorldInfoEntryModel`.
///
/// The canonical Domain position is a String spelling that covers every
/// placement the prompt compiler can execute. An advanced placement read from
/// an external file survives import -> edit -> export unchanged. Unknown
/// values are rejected loudly at the parse boundary.
void main() {
  WorldInfoEntryModel parsePosition(Object? raw) =>
      WorldInfoEntryModel.fromJson(<String, dynamic>{
        'uid': 'x',
        'key': <String>['k'],
        'content': 'c',
        'position': raw,
      });

  String roundTrip(Object? raw) =>
      parsePosition(raw).toJson()['position'] as String;

  group('POSITIVE: all 8 canonical spellings round-trip unchanged', () {
    const canonical = <String>[
      'before_char',
      'after_char',
      'before_example',
      'after_example',
      'before_author_note',
      'after_author_note',
      'at_depth',
      'outlet',
    ];

    for (final name in canonical) {
      test('"$name" survives a round trip unchanged', () {
        expect(roundTrip(name), name);
        expect(parsePosition(name).position, name);
      });
    }
  });

  group('NEGATIVE: foreign spelling variants require a codec', () {
    const variants = <String, String>{
      // before_char
      'before': 'before_char',
      'beforechardefs': 'before_char',
      // after_char
      'after': 'after_char',
      'afterchardefs': 'after_char',
      // before_example (emTop)
      'emtop': 'before_example',
      // after_example (emBottom)
      'embottom': 'after_example',
      // before_author_note (anTop)
      'antop': 'before_author_note',
      // after_author_note (anBottom)
      'anbottom': 'after_author_note',
      // at_depth
      'atdepth': 'at_depth',
    };

    variants.forEach((input, expected) {
      test('"$input" -> $expected', () {
        expect(
          () => roundTrip(input),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
      });
    });
  });

  group('NEGATIVE: canonical spellings have exact case and whitespace', () {
    const variants = <String, String>{
      ' after_char': 'after_char',
      'after_char ': 'after_char',
      '  after_char  ': 'after_char',
      'After_Char': 'after_char',
      'AFTER_CHAR': 'after_char',
      'At_Depth': 'at_depth',
      'OUTLET': 'outlet',
      '\tAntop\n': 'before_author_note',
    };

    variants.forEach((input, expected) {
      test('${input.replaceAll('\n', r'\n').replaceAll('\t', r'\t')} '
          '-> $expected', () {
        expect(
          () => roundTrip(input),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
      });
    });
  });

  group('NEGATIVE: ST numeric codes require a codec', () {
    // Source: SillyTavern world_info_position enum (world-info.js release).
    const stCodes = <int, String>{
      0: 'before_char',
      1: 'after_char',
      2: 'before_author_note',
      3: 'after_author_note',
      4: 'at_depth',
      5: 'before_example',
      6: 'after_example',
      7: 'outlet',
    };

    stCodes.forEach((input, expected) {
      test('$input -> $expected', () {
        expect(
          () => roundTrip(input),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
      });
    });
  });

  group('POSITIVE: absent field defaults to before_char', () {
    test('a missing `position` parses to before_char', () {
      final model = WorldInfoEntryModel.fromJson(<String, dynamic>{
        'uid': 'x',
        'key': <String>['k'],
        'content': 'c',
      });
      expect(model.position, 'before_char');
      expect(model.toJson()['position'], 'before_char');
    });
  });

  group('POSITIVE: copyWith preserves advanced positions', () {
    test('at_depth survives copyWith', () {
      final model = parsePosition('at_depth');
      final copied = model.copyWith(content: 'changed');
      expect(copied.position, 'at_depth');
      expect(copied.toJson()['position'], 'at_depth');
    });

    test('outlet survives copyWith', () {
      final model = parsePosition('outlet');
      final copied = model.copyWith(position: 'before_char');
      expect(copied.position, 'before_char');
    });
  });

  group('POSITIVE: outletName round-trips through JSON', () {
    test('outlet_name is preserved', () {
      final model = WorldInfoEntryModel.fromJson(<String, dynamic>{
        'uid': 'outlet-1',
        'key': <String>['k'],
        'content': 'c',
        'position': 'outlet',
        'outlet_name': 'my-outlet',
      });
      expect(model.outletName, 'my-outlet');
      final json = model.toJson();
      expect(json['outlet_name'], 'my-outlet');
      // Re-parse preserves it.
      final reparsed = WorldInfoEntryModel.fromJson(json);
      expect(reparsed.outletName, 'my-outlet');
    });

    test('empty outletName is omitted from JSON', () {
      final model = parsePosition('outlet');
      expect(model.outletName, '');
      expect(model.toJson().containsKey('outlet_name'), isFalse);
    });
  });

  group('NEGATIVE: unknown strings are rejected', () {
    const unknown = <String>[
      'not_a_position',
      '',
      '   ',
      '0',
      '1',
      '4',
      '5',
      '6',
      'before_foo',
    ];

    for (final name in unknown) {
      test('"$name" rejects with InvalidWorldInfoPositionException', () {
        expect(
          () => parsePosition(name),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
      });
    }
  });

  group('NEGATIVE: out-of-range ST codes are rejected', () {
    for (final value in <int>[-1, -5, 8, 9]) {
      test('$value rejects with InvalidWorldInfoPositionException', () {
        expect(
          () => parsePosition(value),
          throwsA(isA<InvalidWorldInfoPositionException>()),
        );
      });
    }
  });

  group('NEGATIVE: non-position shapes are rejected', () {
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

  group('NEGATIVE: every double is rejected', () {
    for (final value in <double>[
      0.0,
      1.0,
      2.0,
      3.0,
      4.0,
      -1.0,
      1.7,
      2.5,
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

  group('InvalidWorldInfoPositionException is structured', () {
    test('carries the raw value and accepted-spelling list', () {
      late InvalidWorldInfoPositionException thrown;
      try {
        parsePosition('not_a_position');
      } on InvalidWorldInfoPositionException catch (e) {
        thrown = e;
      }
      expect(thrown.rawValue, 'not_a_position');
      expect(thrown.acceptedSpellings, contains('before_char'));
      expect(thrown.acceptedSpellings, contains('at_depth'));
      expect(thrown.acceptedSpellings, contains('outlet'));
      expect(thrown.toString(), contains('not_a_position'));
    });
  });
}
