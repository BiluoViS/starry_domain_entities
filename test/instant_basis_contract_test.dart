import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

/// Instant-basis guard for the two draft entities.
///
/// The existing round-trip coverage only ever feeds `...Z` inputs
/// (`character_draft_field_contract_test.dart:77,78`,
/// `world_book_draft_test.dart:97,98`), so it passes whether or not the
/// serializer normalizes to UTC. These cases feed a *non-UTC* `DateTime`
/// instead, which is what the persisted rows are actually built from
/// (`DateTime.now()` is local).
///
/// A bare `DateTime.toIso8601String()` on a non-UTC instance emits no basis
/// marker at all — no `Z`, no offset — on every machine, regardless of the
/// local zone. A reader therefore cannot tell which zone the row was written
/// in, and a reader that assumes UTC shifts the value by the writer's offset.
/// The assertions below are on the *serialized basis*, not just on value
/// equality: a local-in / local-out round trip compares equal by construction,
/// which is exactly why the pre-existing tests never caught this.
void main() {
  /// Deliberately NOT `DateTime.utc(...)`. `isUtc` is false here.
  DateTime localAt() => DateTime(2026, 3, 4, 5, 6, 7);

  void expectUtcBasis(Object? serialized, DateTime original, String field) {
    expect(
      serialized,
      isA<String>(),
      reason: '$field must serialize to a string',
    );
    final text = serialized! as String;
    expect(
      text.endsWith('Z'),
      isTrue,
      reason:
          '$field serialized as "$text", which carries no UTC basis marker; '
          'a reader cannot recover the writer zone',
    );
    final parsed = DateTime.parse(text);
    expect(parsed.isUtc, isTrue, reason: '$field must parse back as UTC');
    expect(
      parsed.isAtSameMomentAs(original),
      isTrue,
      reason: '$field must denote the same instant it was given',
    );
  }

  group('CharacterDraft persists instants on a UTC basis', () {
    CharacterDraft sample() {
      final at = localAt();
      return CharacterDraft(
        id: 'char-nonutc',
        name: 'Aria',
        createdAt: at,
        modifiedAt: at,
        deletedAt: at,
      );
    }

    test('a non-UTC createdAt is serialized as UTC', () {
      final at = localAt();
      expect(at.isUtc, isFalse, reason: 'fixture precondition');

      final json = sample().toStorageJson();

      expectUtcBasis(json['createdAt'], at, 'createdAt');
    });

    test('a non-UTC modifiedAt is serialized as UTC', () {
      final json = sample().toStorageJson();

      expectUtcBasis(json['modifiedAt'], localAt(), 'modifiedAt');
    });

    test('a non-UTC deletedAt is serialized as UTC', () {
      final json = sample().toStorageJson();

      expectUtcBasis(json['deletedAt'], localAt(), 'deletedAt');
    });

    test('a null deletedAt stays null', () {
      final json = CharacterDraft(
        id: 'char-nonutc-2',
        name: 'Aria',
        createdAt: localAt(),
        modifiedAt: localAt(),
      ).toStorageJson();

      expect(json['deletedAt'], isNull);
    });

    test('the storage round trip preserves the instant', () {
      final restored = CharacterDraft.fromStorageJson(sample().toStorageJson());

      expect(restored.createdAt.isAtSameMomentAs(localAt()), isTrue);
      expect(restored.modifiedAt.isAtSameMomentAs(localAt()), isTrue);
      expect(restored.deletedAt!.isAtSameMomentAs(localAt()), isTrue);
    });
  });

  group('WorldBookDraft persists instants on a UTC basis', () {
    WorldBookDraft sample() {
      final at = localAt();
      return WorldBookDraft(
        id: 'wb-nonutc',
        name: 'Lore',
        entries: const <WorldInfoEntryModel>[],
        createdAt: at,
        modifiedAt: at,
        deletedAt: at,
      );
    }

    test('a non-UTC createdAt is serialized as UTC', () {
      final at = localAt();
      expect(at.isUtc, isFalse, reason: 'fixture precondition');

      final json = sample().toStorageJson();

      expectUtcBasis(json['createdAt'], at, 'createdAt');
    });

    test('a non-UTC modifiedAt is serialized as UTC', () {
      final json = sample().toStorageJson();

      expectUtcBasis(json['modifiedAt'], localAt(), 'modifiedAt');
    });

    test('a non-UTC deletedAt is serialized as UTC', () {
      final json = sample().toStorageJson();

      expectUtcBasis(json['deletedAt'], localAt(), 'deletedAt');
    });

    test('a null deletedAt stays null', () {
      final json = WorldBookDraft(
        id: 'wb-nonutc-2',
        name: 'Lore',
        entries: const <WorldInfoEntryModel>[],
        createdAt: localAt(),
        modifiedAt: localAt(),
      ).toStorageJson();

      expect(json['deletedAt'], isNull);
    });

    test('the storage round trip preserves the instant', () {
      final restored = WorldBookDraft.fromStorageJson(sample().toStorageJson());

      expect(restored.createdAt.isAtSameMomentAs(localAt()), isTrue);
      expect(restored.modifiedAt.isAtSameMomentAs(localAt()), isTrue);
      expect(restored.deletedAt!.isAtSameMomentAs(localAt()), isTrue);
    });
  });
}
