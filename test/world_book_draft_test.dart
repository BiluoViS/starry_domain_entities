import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

/// ROW6 regression: [WorldBookDraft.copyWith] uses [DraftField] wrappers for its
/// three nullable fields, so callers can distinguish "leave untouched" (omit the
/// argument) from "explicitly clear" (`DraftField.set(null)`). A plain
/// `value ?? this.value` implementation cannot express the second intent.
WorldBookDraft _draft() {
  return WorldBookDraft(
    id: 'wb-1',
    name: 'Original Name',
    entries: <WorldInfoEntryModel>[WorldInfoEntryModel(uid: 7)],
    createdAt: DateTime.utc(2026, 1, 1),
    modifiedAt: DateTime.utc(2026, 1, 2),
    tokenBudget: 1200,
    lastRevisionId: 'rev-1',
    deletedAt: DateTime.utc(2026, 2, 3),
  );
}

void main() {
  group('WorldBookDraft.copyWith explicit null', () {
    test('tokenBudget: DraftField.set(null) clears the value', () {
      final draft = _draft();
      expect(draft.tokenBudget, 1200);

      final cleared = draft.copyWith(
        tokenBudget: const DraftField<int?>.set(null),
      );

      expect(cleared.tokenBudget, isNull);
    });

    test('tokenBudget: omitting the argument keeps the value', () {
      final kept = _draft().copyWith(name: 'Renamed');

      expect(kept.tokenBudget, 1200);
    });

    test('lastRevisionId: DraftField.set(null) clears the value', () {
      final draft = _draft();
      expect(draft.lastRevisionId, 'rev-1');

      final cleared = draft.copyWith(
        lastRevisionId: const DraftField<String?>.set(null),
      );

      expect(cleared.lastRevisionId, isNull);
    });

    test('lastRevisionId: omitting the argument keeps the value', () {
      final kept = _draft().copyWith(name: 'Renamed');

      expect(kept.lastRevisionId, 'rev-1');
    });

    test('deletedAt: DraftField.set(null) clears the value', () {
      final draft = _draft();
      expect(draft.deletedAt, DateTime.utc(2026, 2, 3));

      final cleared = draft.copyWith(
        deletedAt: const DraftField<DateTime?>.set(null),
      );

      expect(cleared.deletedAt, isNull);
    });

    test('deletedAt: omitting the argument keeps the value', () {
      final kept = _draft().copyWith(name: 'Renamed');

      expect(kept.deletedAt, DateTime.utc(2026, 2, 3));
    });

    test('non-nullable fields are preserved when not passed', () {
      final draft = _draft();

      final copy = draft.copyWith(
        tokenBudget: const DraftField<int?>.set(null),
      );

      expect(copy.name, 'Original Name');
      expect(copy.entries, same(draft.entries));
      expect(copy.entries.single.uid, 7);
    });
  });
}
