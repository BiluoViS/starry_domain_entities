// Contract tests for `WorldInfoEntryModel`'s inbound numeric `id` JSON shape.
//
// The field is the legacy numeric row id, superseded by `uid`, but it survives
// a round trip on purpose: an external book (notably SillyTavern's numeric-uid
// world books) that references entries by it must not lose the value. The old
// read was a hard `json['id'] as int?` cast, which crashed the whole import when
// a book wrote `"id": "5"` (a string) — exactly the SillyTavern shape.
//
// The accepted inbound shapes are:
//   * absent / null  -> id stays null
//   * int            -> kept as-is
//   * whole double   -> coerced to its int (numeric id semantics preserved)
//   * decimal string -> `"5"` parsed to `5`, written back as the number `5`
// Everything else raises [InvalidWorldInfoIdException] at the parse boundary —
// a structured, field-located error that names the arrived runtime type but
// never echoes the raw content.
import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

WorldInfoEntryModel _parse(Object? rawId) => WorldInfoEntryModel.fromJson(
  <String, dynamic>{'id': rawId, 'uid': 'x', 'content': 'c'},
);

WorldInfoEntryModel _parseIdAbsent() =>
    WorldInfoEntryModel.fromJson(<String, dynamic>{'uid': 'x', 'content': 'c'});

/// Re-parse a re-serialized entry and read its `id` back.
Object? _roundTripId(Object? rawId) =>
    WorldInfoEntryModel.fromJson(_parse(rawId).toJson()).id;

void main() {
  group('POSITIVE: accepted inbound shapes', () {
    test('an absent `id` parses to null', () {
      expect(_parseIdAbsent().id, isNull);
    });

    test('an explicit null `id` parses to null', () {
      expect(_parse(null).id, isNull);
    });

    test('an int is accepted as-is', () {
      expect(_parse(5).id, 5);
      expect(_parse(0).id, 0);
      expect(_parse(-3).id, -3);
      expect(_parse(42).id, 42);
    });

    test('a 64-bit int extreme is accepted as-is', () {
      expect(_parse(9007199254740991).id, 9007199254740991);
      expect(_parse(-9007199254740991).id, -9007199254740991);
    });

    test('a pure decimal-integer string is parsed to its int', () {
      expect(_parse('5').id, 5);
      expect(_parse('0').id, 0);
      expect(_parse('23').id, 23);
      expect(_parse('-5').id, -5);
    });

    test('leading zeros are still the same numeric value', () {
      expect(_parse('007').id, 7);
    });

    test('surrounding whitespace on a numeric string is trimmed', () {
      expect(_parse('  5  ').id, 5);
      expect(_parse('\t23\n').id, 23);
    });

    test('a whole-number double is coerced to its int', () {
      // Deliberately more lenient than `position`: a serializer that wrote
      // `5.0` still carries a numeric id and must not crash the import.
      expect(_parse(5.0).id, 5);
      expect(_parse(0.0).id, 0);
      expect(_parse(-3.0).id, -3);
    });
  });

  group('ROUND-TRIP: a numeric id survives toJson/fromJson', () {
    test('an int id is written back as a number', () {
      expect(_roundTripId(7), 7);
      expect(_roundTripId(0), 0);
    });

    test('a decimal-string id resolves to the numeric value and stays it', () {
      // The defect being fixed: `"id": "5"` used to crash; now it parses to 5
      // and the round trip keeps the number 5.
      expect(_roundTripId('5'), 5);
      expect(_roundTripId('23'), 23);
    });

    test('a whole-double id resolves to the numeric value and stays it', () {
      expect(_roundTripId(5.0), 5);
    });

    test('an absent id stays absent through the round trip', () {
      final out = _parseIdAbsent().toJson();
      expect(out.containsKey('id'), isFalse);
      expect(_parseIdAbsent().id, isNull);
    });

    test('toJson writes a non-null id as a JSON number', () {
      expect(_parse('5').toJson()['id'], 5);
      expect(_parse(5).toJson()['id'], 5);
    });
  });

  group('NEGATIVE: non-integer and non-finite doubles are rejected', () {
    for (final value in <double>[
      1.7,
      2.5,
      0.9, // fractional
      -4.2,
      double.nan,
      double.infinity,
      double.negativeInfinity,
    ]) {
      test('$value rejects with InvalidWorldInfoIdException', () {
        expect(
          () => _parse(value),
          throwsA(isA<InvalidWorldInfoIdException>()),
        );
      });
    }

    test('a whole double beyond the 64-bit int range is rejected', () {
      expect(() => _parse(1e300), throwsA(isA<InvalidWorldInfoIdException>()));
    });
  });

  group('NEGATIVE: non-numeric shapes are rejected', () {
    test('bool true rejects', () {
      expect(() => _parse(true), throwsA(isA<InvalidWorldInfoIdException>()));
    });
    test('bool false rejects', () {
      expect(() => _parse(false), throwsA(isA<InvalidWorldInfoIdException>()));
    });
    test('List rejects', () {
      expect(
        () => _parse(<dynamic>[5]),
        throwsA(isA<InvalidWorldInfoIdException>()),
      );
    });
    test('Map rejects', () {
      expect(
        () => _parse(<String, dynamic>{'id': 5}),
        throwsA(isA<InvalidWorldInfoIdException>()),
      );
    });
  });

  group('NEGATIVE: non-decimal strings are rejected', () {
    for (final value in <String>[
      '5.0',
      '5.',
      '1e3',
      'abc',
      '',
      '   ',
      '0x1F',
      '+5',
      '5a',
      'a5',
      '５', // full-width digit
      '12-34',
      '999999999999999999999999999999', // matches the grammar, over 64-bit
    ]) {
      test('"$value" rejects with InvalidWorldInfoIdException', () {
        expect(
          () => _parse(value),
          throwsA(isA<InvalidWorldInfoIdException>()),
        );
      });
    }
  });

  group(
    'InvalidWorldInfoIdException is structured and does not leak content',
    () {
      test('names the field, the arrived type, and a value-free reason', () {
        late InvalidWorldInfoIdException thrown;
        try {
          _parse(<String, dynamic>{'nested': 'payload'});
        } on InvalidWorldInfoIdException catch (e) {
          thrown = e;
        }
        expect(thrown.field, 'id');
        expect(thrown.actualType, isA<Type>());
        expect(thrown.reason, isNotEmpty);
        expect(thrown.toString(), contains('id'));
      });

      test('the message never echoes a string payload', () {
        const sensitive = 'top-secret-entry-payload-do-not-leak-0001';
        late InvalidWorldInfoIdException thrown;
        try {
          _parse(sensitive);
        } on InvalidWorldInfoIdException catch (e) {
          thrown = e;
        }
        expect(thrown.actualType, String);
        expect(thrown.toString(), isNot(contains(sensitive)));
        // It does still point at the field and the problem shape.
        expect(thrown.toString(), contains('id'));
        expect(thrown.toString(), contains('String'));
      });

      test('a bool failure reports bool as the safe value type', () {
        late InvalidWorldInfoIdException thrown;
        try {
          _parse(true);
        } on InvalidWorldInfoIdException catch (e) {
          thrown = e;
        }
        expect(thrown.actualType, bool);
        expect(thrown.toString(), contains('bool'));
      });
    },
  );
}
