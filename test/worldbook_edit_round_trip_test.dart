import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 11);
  Worldbook read(Map<String, dynamic> json) => Worldbook.fromJson(
    json,
    id: 'book',
    ownerUserId: 'owner',
    createdAt: now,
    updatedAt: now,
    entryId: (uid) => 'row-$uid',
  );
  WorldbookEntry save(WorldInfoEntryModel model) =>
      canonicalWorldbookEntryFromModel(
        model: model,
        id: 'row',
        worldbookId: 'book',
        createdAt: now,
        updatedAt: now,
        localUpdatedAt: now,
        syncState: 'draft',
        insertionOrder: model.insertionOrder,
      );

  test(
    'draft authored advanced fields survive canonical reading and editing',
    () {
      final model = WorldInfoEntryModel(
        uid: 'entry',
        id: 5,
        selectiveLogic: 3,
        caseSensitive: true,
        matchWholeWords: true,
        constant: true,
        selective: true,
        group: 'group',
        groupWeight: 7,
        groupOverride: 8,
        useGroup: true,
        useGroupScoring: true,
        preventRecursion: true,
        excludeRecursion: true,
        delayUntilRecursion: true,
        automationId: 'automation',
        addMemo: true,
        scanDepth: 2,
        extensions: {
          'st_extra': {'vendor': 9},
        },
      );
      final draft = WorldBookDraft(
        id: 'book',
        name: 'book',
        entries: [model],
        createdAt: now,
        modifiedAt: now,
      );
      final entry = read(draft.toCanonicalJson()).entries.single;
      expect(entry.constant, isTrue);
      expect(entry.caseSensitive, isTrue);
      expect(entry.preventRecursion, isTrue);
      expect(entry.entryScanDepth, 2);
      expect(worldbookEntryModelFromAsset(entry).toJson(), model.toJson());
    },
  );

  test('explicit top-level false and zero override advanced extra values', () {
    final entry = read({
      'entries': [
        {
          'uid': 'entry',
          'constant': false,
          'scan_depth': 0,
          'extensions': {
            'st_extra': {'constant': true, 'scan_depth': 7},
          },
        },
      ],
    }).entries.single;
    expect(entry.constant, isFalse);
    expect(entry.entryScanDepth, 0);
  });

  for (final vectorized in <Object>[true, false, 'true', 'false']) {
    test('vectorized $vectorized retains its original type', () {
      final entry = read({
        'entries': [
          {'uid': 'entry', 'id': 5, 'vectorized': vectorized},
        ],
      }).entries.single;
      expect(entry.vectorizedValue, vectorized.toString());
      final model = worldbookEntryModelFromAsset(
        read({
          'entries': [entry.toJson()],
        }).entries.single,
      );
      expect(model.id, 5);
      expect(model.vectorized, vectorized);
    });
  }

  test('string vectorized does not add an opaque extension copy', () {
    for (final extensions in <Map<String, dynamic>>[
      {'vendor': 7},
      {
        'st_extra': {'vendor': 9, 'vectorized': false},
      },
      {
        'st_extra': {'vendor': 9, 'vectorized': 'original'},
      },
    ]) {
      final entry = read({
        'entries': [
          {'uid': 'entry', 'vectorized': 'vec', 'extensions': extensions},
        ],
      }).entries.single;
      expect(entry.vectorizedValue, 'vec');
      expect(entry.extensions, extensions);
    }
  });

  test('whole-book conversion preserves explicit zero at a nonzero index', () {
    final draft = WorldBookDraft(
      id: 'book',
      name: 'book',
      entries: [
        WorldInfoEntryModel(uid: 'first', insertionOrder: 10),
        WorldInfoEntryModel(uid: 'second', insertionOrder: 0),
      ],
      createdAt: now,
      modifiedAt: now,
    );
    final book = canonicalWorldbookFromDraft(
      draft,
      ownerUserId: 'owner',
      updatedAt: now,
      localUpdatedAt: now,
      entryId: (uid) => uid,
    );
    expect(book.entries.last.insertionOrder, 0);
    expect(worldbookDraftFromAsset(book).entries.last.insertionOrder, 0);
  });

  test('outlet rename and removal retain unrelated output policy', () {
    final entry = read({
      'entries': [
        {
          'uid': 'entry',
          'position': 'outlet',
          'extensions': {
            'outputPolicy': {'outlet': 'old', 'vendor': 7},
            'outletName': 'old',
            'st_extra': {'outlet_name': 'old', 'vendor': 9},
          },
        },
      ],
    }).entries.single;
    final model = worldbookEntryModelFromAsset(entry);
    final renamed = save(model.copyWith(outletName: 'new'));
    expect(worldbookEntryModelFromAsset(renamed).outletName, 'new');
    expect(renamed.extensions['outputPolicy'], {'outlet': 'new', 'vendor': 7});
    final cleared = save(model.copyWith(outletName: ''));
    expect(worldbookEntryModelFromAsset(cleared).outletName, '');
    expect(cleared.extensions['outputPolicy'], {'vendor': 7});
    expect((cleared.extensions['st_extra'] as Map)['vendor'], 9);
  });
}
