import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

PublishedAssetDetail _detail({
  bool loaded = false,
  PublishedPackageProfile profile = PublishedPackageProfile.full,
  Set<String> fields = const {},
}) => PublishedAssetDetail(
  id: 'id',
  type: PublishableAssetType.skill,
  title: 'Skill',
  ownerUserId: 'publisher',
  creatorName: 'Author',
  summary: '',
  description: '',
  visibility: PublishableAssetVisibility.public,
  reviewStatus: PublishableAssetReviewStatus.published,
  currentVersion: 'release-2',
  updatedAt: DateTime.utc(2026),
  overview: const SkillAssetOverviewProjection(),
  bodyLoaded: loaded,
  packageProfile: profile,
  loadedContentFields: fields,
);

void main() {
  test(
    'worldbook rename retains every canonical entry field and extensions',
    () {
      final original = WorldBookDraft(
        id: 'worldbook',
        name: 'Before',
        creatorNotes: ' 作者备注\n ',
        maxRecursionDepth: 9,
        allowEntryCascade: false,
        extensions: {
          'custom': {
            'nested': [1, '中文'],
          },
        },
        entries: [
          WorldInfoEntryModel(
            id: 31,
            uid: 'symbolic-uid',
            comment: '标题',
            content: '  正文\n',
            keys: ['primary'],
            secondaryKeys: ['secondary'],
            enabled: false,
            position: 'outlet',
            outletName: 'scene',
            role: 2,
            order: 11,
            depth: 7,
            insertionOrder: 19,
            probability: 43,
            useProbability: false,
            sticky: 5,
            cooldown: 6,
            delay: 7,
            selectiveLogic: 3,
            caseSensitive: true,
            matchWholeWords: true,
            constant: true,
            selective: true,
            group: '测试组',
            groupWeight: 21,
            groupOverride: 78,
            useGroup: true,
            useGroupScoring: true,
            preventRecursion: true,
            excludeRecursion: true,
            delayUntilRecursion: true,
            automationId: 'automation',
            addMemo: true,
            characterFilter: {
              'names': ['角色'],
              'isExclude': true,
            },
            scanDepth: 12,
            vectorized: 'semantic',
            displayIndex: 14,
            isFavorite: true,
            extensions: {
              'activationPolicy': {'delayLevel': 4},
              'custom': {'keep': true},
            },
          ),
        ],
        createdAt: DateTime.utc(2026),
        modifiedAt: DateTime.utc(2026),
      );
      final source = original.toCanonicalJson();
      final projection = WorldBookDraft.overviewFromContent(
        source,
        complete: true,
      );
      final edited = WorldBookDraft.fromProjection(
        projection,
        'worldbook',
        workingCopyCreatedAt: DateTime.utc(2026, 1, 1),
      ).copyWith(name: 'After');
      final restored = WorldBookDraft.fromStorageJson(edited.toStorageJson());
      expect(restored.toCanonicalJson(), {...source, 'name': 'After'});
      expect(projection.entries.single.legacyId, 31);
      expect(projection.entries.single.placement.outletName, 'scene');
      expect(
        projection.entries.single.characterFilter,
        '{"names":["角色"],"isExclude":true}',
      );
      expect(
        () => WorldBookDraft.fromProjection(
          WorldBookDraft.overviewFromContent({'name': 'Summary'}),
          'worldbook',
          workingCopyCreatedAt: DateTime.utc(2026, 1, 1),
        ),
        throwsStateError,
      );
      expect(
        () => WorldBookDraft.overviewFromContent({
          'entries': ['invalid'],
        }),
        throwsFormatException,
      );
    },
  );

  test('unread, explicit empty and restricted fields remain distinct', () {
    expect(_detail().fieldState('summary', ''), AssetReadFieldState.unloaded);
    expect(
      _detail(profile: PublishedPackageProfile.none).fieldState('files', null),
      AssetReadFieldState.restricted,
    );
    final basic = _detail(
      loaded: true,
      profile: PublishedPackageProfile.basic,
      fields: {'summary'},
    );
    expect(basic.fieldState('summary', ''), AssetReadFieldState.empty);
    expect(basic.fieldState('files', null), AssetReadFieldState.restricted);
    final full = basic.copyWith(
      bodyLoaded: true,
      loadedContentFields: {'summary', 'files'},
    );
    expect(full.fieldState('files', ['file']), AssetReadFieldState.value);
  });

  test('metadata reads retain eager paths without creating a usable Skill', () {
    final metadata = SkillReadMetadata.fromJson({
      'display_name': 'Reader',
      'summary': 'Metadata only',
      'scope': 'character_bound',
      'tags': ['tool:docs', 'genre:fantasy'],
      'eager_paths': ['references/guide.md'],
      'required_tools': ['read_file'],
    });
    final projection = SkillAssetOverviewProjection(readMetadata: metadata);
    expect(projection.skill, isNull);
    expect(projection.metadata!.scope, SkillScope.characterBound);
    expect(projection.metadata!.eagerPaths, ['references/guide.md']);
    expect(projection.metadata!.requiredTools, ['read_file']);
    expect(() => metadata.eagerPaths.add('another.md'), throwsUnsupportedError);
  });

  test(
    'editing a name preserves nondefault depth settings through storage',
    () {
      final at = DateTime.utc(2026);
      final original = CharacterDraft(
        id: 'id',
        name: 'Before',
        depthPrompt: const CharacterDepthPrompt(
          text: ' 中文\n{{char}} ',
          depth: 7,
          role: 'assistant',
        ),
        creatorNotes: '原作者说明',
        characterVersion: '',
        createdAt: at,
        modifiedAt: at,
      );
      final projection = original.toOverviewProjection();
      final edited = CharacterDraft.fromProjection(
        projection,
        'id',
        workingCopyCreatedAt: DateTime.utc(2026, 1, 1),
      ).copyWith(name: 'After');
      final restored = CharacterDraft.fromStorageJson(edited.toStorageJson());
      expect(restored.depthPrompt!.toJson(), original.depthPrompt!.toJson());
      expect(restored.creatorNotes, original.creatorNotes);
      expect(restored.characterVersion, '');
      final partial = CharacterAssetOverviewProjection(
        basic: projection.basic,
        identity: projection.identity,
        behavior: projection.behavior,
        media: projection.media,
        advanced: projection.advanced,
      );
      expect(
        () => CharacterDraft.fromProjection(
          partial,
          'id',
          workingCopyCreatedAt: DateTime.utc(2026, 1, 1),
        ),
        throwsStateError,
      );
    },
  );
}
