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
  test('canonical content edit never packs modeled fields into opaque data', () {
    final entry = read({
      'entries': [
        {
          'uid': 'entry',
          'group_weight': 100,
          'extensions': <String, dynamic>{},
        },
      ],
    }).entries.single;
    final model = worldbookEntryModelFromAsset(entry);
    expect(model.groupWeight, 100);
    final saved = save(model.copyWith(content: 'edited'));
    expect(saved.groupWeight, 100);
    expect(saved.extensions, isEmpty);
    // The external draft/export format still reconstructs the advanced fields.
    expect((model.toJson()['extensions'] as Map)['st_extra'], {
      'group_weight': 100,
    });
  });

  test(
    'canonical storage retains unmodeled data and necessary legacy types only',
    () {
      final model = WorldInfoEntryModel(
        uid: 'entry',
        id: 17,
        groupWeight: 100,
        constant: true,
        addMemo: true,
        vectorized: false,
        outletName: 'result',
        extensions: {
          'st_extra': {'group_weight': 99, 'constant': false, 'vendor': 9},
          'outputPolicy': {'vendor': 7},
          'activationPolicy': {'delayLevel': 3},
          'vendor': {'keep': true},
        },
      );
      final stored = save(model);
      expect(stored.groupWeight, 100);
      expect(stored.constant, isTrue);
      expect(stored.addMemo, isTrue);
      expect(stored.vectorizedValue, 'false');
      expect(stored.extensions, {
        'st_extra': {'vendor': 9, 'id': 17, 'vectorized': false},
        'outputPolicy': {'vendor': 7, 'outlet': 'result'},
        'activationPolicy': {'delayLevel': 3},
        'vendor': {'keep': true},
      });
      final reread = worldbookEntryModelFromAsset(
        read({
          'entries': [stored.toJson()],
        }).entries.single,
      );
      expect(reread.id, 17);
      expect(reread.vectorized, isFalse);
      expect(reread.outletName, 'result');
      expect((reread.toJson()['extensions'] as Map)['st_extra'], {
        'vendor': 9,
        'group_weight': 100,
        'constant': true,
        'add_memo': true,
      });
      expect(reread.toJson()['vectorized'], isFalse);
      final cleared = save(reread.copyWith(outletName: '', vectorized: 'vec'));
      expect(cleared.extensions, {
        'st_extra': {'vendor': 9, 'id': 17},
        'outputPolicy': {'vendor': 7},
        'activationPolicy': {'delayLevel': 3},
        'vendor': {'keep': true},
      });
      expect(worldbookEntryModelFromAsset(cleared).vectorized, 'vec');
    },
  );

  test('canonical vectorized wins over a conflicting legacy copy', () {
    final entry = read({
      'entries': [
        {
          'uid': 'entry',
          'vectorized': 'current-string',
          'extensions': {
            'st_extra': {'vectorized': false, 'vendor': 7},
          },
        },
      ],
    }).entries.single;
    final model = worldbookEntryModelFromAsset(entry);
    expect(model.vectorized, 'current-string');
    expect(save(model).extensions, {
      'st_extra': {'vendor': 7},
    });
    final incomingBool = read({
      'entries': [
        {
          'uid': 'entry',
          'vectorized': false,
          'extensions': {
            'st_extra': {'vectorized': true, 'vendor': 7},
          },
        },
      ],
    }).entries.single;
    expect(worldbookEntryModelFromAsset(incomingBool).vectorized, isFalse);
  });
}
