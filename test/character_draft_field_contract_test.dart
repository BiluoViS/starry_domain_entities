import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

/// Character-card field-contract evidence for the draft entity.
///
/// Internally `talkativeness` / `depth_prompt` / `creator_notes` /
/// `character_version` are first-class fields and there is no free-form
/// `extensions` bag. The v3 (chara_card_v3 / SillyTavern) wording
/// (`first_mes`, `mes_example`, `data.extensions.*`) exists *only* in
/// [CharacterDraft.toCanonicalJson], which is the export/file-protocol edge.
void main() {
  CharacterDraft sample() {
    final at = DateTime.utc(2025, 1, 2, 3, 4, 5);
    return CharacterDraft(
      id: 'char-1',
      name: 'Aria',
      nickname: 'Ari',
      description: 'A wandering knight.',
      personality: 'brave',
      scenario: 'a rainy tavern',
      firstMessage: 'Well met, traveller.',
      exampleMessages: '<START>\n{{user}}: hi',
      alternateGreetings: const <String>['Hey.'],
      groupOnlyGreetings: const ['Hello everyone.'],
      loreConditions: const {
        'visit': LoreConditionDefinition(label: 'Visit'),
        'clue': LoreConditionDefinition(
          label: 'Clue',
          requiresConditions: ['visit'],
        ),
      },
      systemPrompt: 'stay in character',
      historyInstructions: 'never break the fourth wall',
      depthPrompt: const CharacterDepthPrompt(
        text: 'remember the vow',
        depth: 3,
        role: 'user',
      ),
      talkativeness: 0.8,
      creatorNotes: 'long context recommended',
      characterVersion: '2.1.0',
      tags: const <String>['fantasy'],
      creatorUserId: 'user-1',
      createdAt: at,
      modifiedAt: at,
    );
  }

  test('storage json speaks the internal wording only', () {
    final json = sample().toStorageJson();

    expect(json.containsKey('extensions'), isFalse);
    expect(json.containsKey('first_mes'), isFalse);
    expect(json.containsKey('mes_example'), isFalse);
    expect(json['firstMessage'], 'Well met, traveller.');
    expect(json['exampleMessages'], contains('{{user}}: hi'));
    expect(json['talkativeness'], 0.8);
    expect(json['creatorNotes'], 'long context recommended');
    expect(json['characterVersion'], '2.1.0');
    expect(json['depthPrompt'], <String, dynamic>{
      'text': 'remember the vow',
      'depth': 3,
      'role': 'user',
    });
  });

  test('storage round trip preserves the promoted first-class fields', () {
    final restored = CharacterDraft.fromStorageJson(sample().toStorageJson());

    expect(restored.talkativeness, 0.8);
    expect(restored.groupOnlyGreetings, ['Hello everyone.']);
    expect(
      CharacterDraft.fromProjection(
        restored.toOverviewProjection(),
        restored.id,
        workingCopyCreatedAt: DateTime.utc(2026, 1, 1),
      ).copyWith(name: 'Updated').groupOnlyGreetings,
      ['Hello everyone.'],
    );
    expect(restored.creatorNotes, 'long context recommended');
    expect(restored.characterVersion, '2.1.0');
    expect(restored.depthPrompt?.text, 'remember the vow');
    expect(restored.depthPrompt?.depth, 3);
    expect(restored.depthPrompt?.role, 'user');
  });

  test('overview editing preserves authored lore conditions', () {
    final draft = sample();
    final restored = CharacterDraft.fromProjection(
      draft.toOverviewProjection(),
      draft.id,
      workingCopyCreatedAt: DateTime.utc(2026, 1, 1),
    ).copyWith(name: 'Updated');
    expect(
      restored.loreConditions.map((id, value) => MapEntry(id, value.toJson())),
      draft.loreConditions.map((id, value) => MapEntry(id, value.toJson())),
    );
  });

  test('canonical export preserves authored lore conditions', () {
    final draft = sample();
    expect(
      (draft.toCanonicalJson()['data'] as Map)['lore_conditions'],
      draft.loreConditions.map((id, value) => MapEntry(id, value.toJson())),
    );
  });

  test('a legacy extensions bag in storage json is not read back', () {
    // The bag is deleted, not migrated (destructive rebuild), so a stale
    // payload must fall back to the default instead of resurrecting it.
    final restored = CharacterDraft.fromStorageJson(<String, dynamic>{
      'id': 'char-legacy',
      'name': 'Legacy',
      'createdAt': '2025-01-01T00:00:00.000Z',
      'modifiedAt': '2025-01-01T00:00:00.000Z',
      'extensions': <String, dynamic>{
        'talkativeness': 0.9,
        'depth_prompt': <String, dynamic>{'prompt': 'legacy depth', 'depth': 2},
      },
    });

    expect(restored.talkativeness, 0.5);
    expect(restored.depthPrompt, isNull);
  });

  test('canonical json re-assembles the v3 file-protocol wording', () {
    final canonical = sample().toCanonicalJson();

    expect(canonical['spec'], 'chara_card_v3');
    final data = canonical['data'] as Map<String, dynamic>;
    // v3 spellings live here and nowhere else.
    expect(data['first_mes'], 'Well met, traveller.');
    expect(data['group_only_greetings'], ['Hello everyone.']);
    expect(data['mes_example'], contains('{{user}}: hi'));
    expect(data['creator_notes'], 'long context recommended');
    expect(data['character_version'], '2.1.0');

    // Third-party frontends only read the extensions copy, so the promoted
    // internal fields must be mirrored back into it on the way out.
    final extensions = data['extensions'] as Map<String, dynamic>;
    expect(extensions['talkativeness'], 0.8);
    expect(extensions['depth_prompt'], <String, dynamic>{
      'prompt': 'remember the vow',
      'depth': 3,
      'role': 'user',
    });

    // The internal object shape stays available next to it for Starry readers.
    expect(data['depth_prompt'], <String, dynamic>{
      'text': 'remember the vow',
      'depth': 3,
      'role': 'user',
    });
  });

  test('a draft without a depth prompt exports extensions without it', () {
    final canonical = CharacterDraft.empty(
      id: 'char-2',
      now: DateTime.utc(2025, 1, 1),
    ).toCanonicalJson();
    final data = canonical['data'] as Map<String, dynamic>;
    final extensions = data['extensions'] as Map<String, dynamic>;

    expect(data.containsKey('depth_prompt'), isFalse);
    expect(extensions.containsKey('depth_prompt'), isFalse);
    expect(extensions['talkativeness'], 0.5);
  });

  group('parseTalkativeness is the single inbound parser', () {
    // Both this package's storage edge and the character-card codec's v2/v3
    // extensions edge funnel through this one pure function. These pin its
    // behavior so the two edges can never drift again.
    test('a num is taken verbatim', () {
      expect(parseTalkativeness(0.8), 0.8);
      expect(parseTalkativeness(0), 0.0);
      expect(parseTalkativeness(1), 1.0);
    });

    test('a numeric string is parsed', () {
      expect(parseTalkativeness('0.25'), 0.25);
      expect(parseTalkativeness('0'), 0.0);
    });

    test('null / garbage / NaN collapse to the neutral 0.5', () {
      expect(parseTalkativeness(null), 0.5);
      expect(parseTalkativeness(''), 0.5);
      expect(parseTalkativeness('chatty'), 0.5);
      expect(parseTalkativeness(double.nan), 0.5);
    });

    test('out-of-range values are clamped into [0.0, 1.0]', () {
      expect(parseTalkativeness(1.7), 1.0);
      expect(parseTalkativeness(-0.4), 0.0);
      expect(parseTalkativeness('3'), 1.0);
    });
  });
}
