// Identity tests for `WorldInfoEntryModel.uid`.
//
// `uid` is not decoration: hosts build the `"<bookId>:<uid>"` dedupe token from
// it, the compiler carries it as `entryUid`, and the database stores it in a TEXT
// column with a uniqueness constraint. Two rules follow, and both are asserted
// here because breaking either one is silent:
//
//  * an authored identity is NEVER rewritten — numeric (`"5"`), symbolic
//    (`"intro-a"`) or otherwise. Rewriting it makes an already-injected entry look
//    new, so it gets injected again every turn.
//  * an entry that arrives with NO identity gets a fresh UUID v4 here, at the
//    domain layer. Importers that re-read the same file must instead assign a
//    deterministic identity; that separate rule is covered in the codec tests.
import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

/// RFC 4122 version 4, variant 1.
final RegExp _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

WorldInfoEntryModel _fromUid(Object? uid) {
  return WorldInfoEntryModel.fromJson(<String, dynamic>{
    if (uid != null) 'uid': uid,
    'content': 'content',
  });
}

void main() {
  group('authored identities survive verbatim', () {
    test('a numeric string uid is kept as written', () {
      expect(_fromUid('0').uid, '0');
      expect(_fromUid('23').uid, '23');
      expect(_fromUid('05').uid, '05');
      expect(_fromUid('5.0').uid, '5.0');
    });

    test('a numeric JSON uid is stringified, not regenerated', () {
      // Canonical JSON written before the String migration still carries numbers.
      expect(_fromUid(0).uid, '0');
      expect(_fromUid(23).uid, '23');
      expect(_fromUid(5.0).uid, _fromUid(5).uid);
      expect(_fromUid(-0.0).uid, '0');
      expect(_fromUid(5.75).uid, '5.75');
      expect(_fromUid(-5.75).uid, '-5.75');
      const outsideIntRange = 9223372036854775808.0;
      expect(_fromUid(outsideIntRange).uid, outsideIntRange.toString());
    });

    test('a symbolic uid is kept as written', () {
      expect(_fromUid('intro-a').uid, 'intro-a');
      expect(_fromUid('lore/city:01').uid, 'lore/city:01');
    });

    test('surrounding whitespace is trimmed but the identity is kept', () {
      expect(_fromUid('  intro-a  ').uid, 'intro-a');
    });

    test('a uid survives a toJson/fromJson round trip unchanged', () {
      for (final uid in <String>['0', '23', 'intro-a']) {
        final restored = WorldInfoEntryModel.fromJson(
          WorldInfoEntryModel(uid: uid, content: 'c').toJson(),
        );
        expect(restored.uid, uid);
      }
    });
  });

  group('missing identities mint a UUID v4', () {
    test('an absent uid produces a well-formed UUID v4', () {
      expect(_fromUid(null).uid, matches(_uuidV4));
    });

    test('an empty or blank uid is treated as absent', () {
      expect(_fromUid('').uid, matches(_uuidV4));
      expect(_fromUid('   ').uid, matches(_uuidV4));
      expect(_fromUid('\t\n').uid, matches(_uuidV4));
    });

    test('generated identities do not collide', () {
      // A single book can hold many identity-less entries; a collision would
      // violate the database's uniqueness constraint and merge two entries.
      final uids = <String>{
        for (var i = 0; i < 500; i++) newWorldInfoEntryUid(),
      };
      expect(uids, hasLength(500));
      expect(uids.every((uid) => _uuidV4.hasMatch(uid)), isTrue);
    });

    test('generation is only a fallback, never an overwrite', () {
      final authored = _fromUid('intro-a');
      expect(authored.uid, 'intro-a');
      expect(authored.copyWith(content: 'edited').uid, 'intro-a');
    });
  });

  group('projection validation is the single uid gate', () {
    WorldbookOverviewEntry entry(String uid) => WorldbookOverviewEntry(
      id: 'row-$uid',
      uid: uid,
      comment: '',
      content: 'c',
      enabled: true,
      trigger: const WorldbookOverviewEntryTrigger(
        keys: <String>['a'],
        secondaryKeys: <String>[],
      ),
      placement: const WorldbookOverviewEntryPlacement(
        position: 'before_char',
        role: 0,
        order: 0,
        depth: 0,
        insertionOrder: 0,
      ),
      activation: const WorldbookOverviewEntryActivation(
        probability: 100,
        useProbability: false,
        selectiveLogic: 0,
        constant: false,
        selective: false,
      ),
      matching: const WorldbookOverviewEntryMatching(
        caseSensitive: false,
        matchWholeWords: false,
      ),
      timing: const WorldbookOverviewEntryTiming(
        sticky: 0,
        cooldown: 0,
        delay: 0,
      ),
      group: const WorldbookOverviewEntryGroup(
        name: '',
        weight: 0,
        override: 0,
        useGroup: false,
        useGroupScoring: false,
      ),
      recursion: const WorldbookOverviewEntryRecursion(
        preventRecursion: false,
        excludeRecursion: false,
        delayUntilRecursion: false,
        entryScanDepth: null,
      ),
      characterFilter: '',
    );

    WorldbookAssetOverviewProjection build(List<String> uids) {
      return WorldbookAssetOverviewProjection(
        basic: const WorldbookOverviewBasic(
          name: 'Book',
          description: '',
          tags: <String>[],
        ),
        scan: const WorldbookOverviewScan(
          depth: 4,
          tokenBudget: null,
          recursiveScanning: false,
          maxRecursionDepth: null,
          allowEntryCascade: null,
        ),
        relation: const WorldbookOverviewRelation(
          isExclusive: false,
          linkedCharacterName: null,
          linkedCharacterAvatar: null,
        ),
        entries: <WorldbookOverviewEntry>[for (final uid in uids) entry(uid)],
      );
    }

    test('mixed numeric and symbolic uids are accepted', () {
      final projection = build(<String>['0', '23', 'intro-a']);
      expect(projection.entries.map((item) => item.uid).toList(), <String>[
        '0',
        '23',
        'intro-a',
      ]);
    });

    test('an empty uid is rejected', () {
      expect(() => build(<String>['']), throwsArgumentError);
      expect(() => build(<String>['   ']), throwsArgumentError);
    });

    test('duplicate uids are rejected', () {
      expect(() => build(<String>['0', '0']), throwsArgumentError);
      expect(() => build(<String>['intro-a', 'intro-a']), throwsArgumentError);
    });
  });
}
