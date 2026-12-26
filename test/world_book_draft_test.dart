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
    entries: <WorldInfoEntryModel>[WorldInfoEntryModel(uid: '7')],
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
      expect(copy.entries.single.uid, '7');
    });
  });

  /// S1 口径锁定：scan_depth 的默认值只有一个来源
  /// ([WorldBookDraft.defaultScanDepth] = 4)，tokenBudget 缺省表示"不限制"(null)，
  /// recursiveScanning 缺省为 false。这三条与后端契约对齐，任何一层写死字面量或
  /// 回退成 0 都会让这里变红。
  group('WorldBookDraft scan defaults', () {
    Map<String, dynamic> storageJson([Map<String, dynamic> extra = const {}]) {
      return <String, dynamic>{
        'id': 'wb-defaults',
        'name': 'Defaults',
        'entries': const <dynamic>[],
        'createdAt': '2026-01-01T00:00:00.000Z',
        'modifiedAt': '2026-01-02T00:00:00.000Z',
        ...extra,
      };
    }

    test('defaultScanDepth is the single canonical value', () {
      expect(WorldBookDraft.defaultScanDepth, 4);
    });

    test('constructor falls back to defaultScanDepth', () {
      final draft = WorldBookDraft.empty(id: 'wb-empty');

      expect(draft.scanDepth, WorldBookDraft.defaultScanDepth);
      expect(draft.tokenBudget, isNull);
      expect(draft.recursiveScanning, isFalse);
    });

    test('fromStorageJson: missing scanDepth falls back to 4', () {
      final draft = WorldBookDraft.fromStorageJson(storageJson());

      expect(draft.scanDepth, 4);
      expect(draft.scanDepth, WorldBookDraft.defaultScanDepth);
    });

    test('fromStorageJson: explicit scanDepth 6 is preserved', () {
      final draft = WorldBookDraft.fromStorageJson(
        storageJson(<String, dynamic>{'scanDepth': 6}),
      );

      expect(draft.scanDepth, 6);
    });

    test('fromStorageJson: missing tokenBudget stays null (unlimited)', () {
      final draft = WorldBookDraft.fromStorageJson(storageJson());

      expect(draft.tokenBudget, isNull);
    });

    test('fromStorageJson: missing recursiveScanning defaults to false', () {
      final draft = WorldBookDraft.fromStorageJson(storageJson());

      expect(draft.recursiveScanning, isFalse);
    });

    test('overviewFromContent: missing scan_depth falls back to 4', () {
      final overview = WorldBookDraft.overviewFromContent(<String, dynamic>{
        'name': 'Lore',
      });

      expect(overview.scan.depth, 4);
      expect(overview.scan.depth, WorldBookDraft.defaultScanDepth);
    });

    test('overviewFromContent: explicit scan_depth 6 is preserved', () {
      final overview = WorldBookDraft.overviewFromContent(<String, dynamic>{
        'name': 'Lore',
        'scan_depth': 6,
      });

      expect(overview.scan.depth, 6);
    });

    test('overviewFromContent: missing token_budget stays null', () {
      final overview = WorldBookDraft.overviewFromContent(<String, dynamic>{
        'name': 'Lore',
      });

      expect(overview.scan.tokenBudget, isNull);
    });

    test('overviewFromContent: missing recursive_scanning is false', () {
      final overview = WorldBookDraft.overviewFromContent(<String, dynamic>{
        'name': 'Lore',
      });

      expect(overview.scan.recursiveScanning, isFalse);
    });
  });

  group('WorldbookOverviewMedia single-cover contract', () {
    test('withMedia persists the linked character and background intent', () {
      final draft = _draft().withMedia(
        const WorldbookOverviewMedia(
          coverUrl: 'hash-cover',
          coverCharacterId: 'char-1',
          coverAsBackground: true,
          backgroundUrl: 'hash-cover',
        ),
      );

      final media = draft.media;
      expect(media.coverUrl, 'hash-cover');
      expect(media.coverCharacterId, 'char-1');
      expect(media.coverAsBackground, isTrue);
      expect(media.backgroundUrl, 'hash-cover');
    });

    test('a legacy background equal to the cover enables the backdrop', () {
      final draft = _draft().copyWith(
        extensions: <String, dynamic>{
          WorldBookDraft.mediaExtensionKey: <String, dynamic>{
            'cover': 'hash-cover',
            'background': 'hash-cover',
          },
        },
      );

      expect(draft.media.coverAsBackground, isTrue);
    });

    test('an unrelated legacy background is not implicitly promoted', () {
      final draft = _draft().copyWith(
        extensions: <String, dynamic>{
          WorldBookDraft.mediaExtensionKey: <String, dynamic>{
            'cover': 'hash-cover',
            'background': 'hash-other',
          },
        },
      );

      expect(draft.media.coverAsBackground, isFalse);
    });

    test(
      'no media invents no extension; clearing known slots keeps vendor data',
      () {
        final opaque = {
          'vendor': {'keep': true},
        };
        final empty = _draft().copyWith(extensions: opaque);
        expect(
          empty.withMedia(const WorldbookOverviewMedia()).extensions,
          opaque,
        );
        final legacy = empty.copyWith(
          extensions: {
            ...opaque,
            '__overviewMedia': {'cover': 'legacy', 'background': 'legacy'},
          },
        );
        expect(
          legacy.withMedia(const WorldbookOverviewMedia()).extensions,
          opaque,
        );

        final authored = empty.copyWith(
          extensions: {
            ...opaque,
            WorldBookDraft.mediaExtensionKey: {
              'cover': 'cover-old',
              'avatar': null,
              'cover_as_background': false,
              'vendor_media': {'keep': 9},
            },
          },
        );
        // A purely textual edit does not change an existing canonical map.
        expect(
          authored.withMedia(authored.media).extensions,
          authored.extensions,
        );
        final changed = authored.withMedia(
          const WorldbookOverviewMedia(coverUrl: 'new-cover'),
        );
        expect(changed.extensions, {
          ...opaque,
          WorldBookDraft.mediaExtensionKey: {
            'cover': 'new-cover',
            'vendor_media': {'keep': 9},
          },
        });
        expect(changed.withMedia(const WorldbookOverviewMedia()).extensions, {
          ...opaque,
          WorldBookDraft.mediaExtensionKey: {
            'vendor_media': {'keep': 9},
          },
        });
      },
    );

    test('explicit false blocks the legacy cover-as-background inference', () {
      final draft = _draft().withMedia(
        const WorldbookOverviewMedia(
          coverUrl: 'same',
          backgroundUrl: 'same',
          coverAsBackground: false,
        ),
      );
      expect(draft.media.coverAsBackground, isFalse);
      expect(draft.extensions[WorldBookDraft.mediaExtensionKey], {
        'cover': 'same',
        'background': 'same',
        'cover_as_background': false,
      });
    });

    test('malformed owned media is never silently discarded', () {
      final draft = _draft().copyWith(
        extensions: {
          WorldBookDraft.mediaExtensionKey: 'opaque malformed',
          'vendor': 7,
        },
      );
      expect(
        () => draft.withMedia(const WorldbookOverviewMedia()),
        throwsFormatException,
      );
      expect(draft.extensions, {
        WorldBookDraft.mediaExtensionKey: 'opaque malformed',
        'vendor': 7,
      });
    });
  });
}
