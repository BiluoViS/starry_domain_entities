import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:starry_prompt_compiler/starry_prompt_compiler.dart';
import 'package:test/test.dart';

void main() {
  group('WorldInfoEntryModel round-trip', () {
    test('toJson -> fromJson preserves core fields', () {
      final entry = WorldInfoEntryModel(
        uid: '42',
        id: 7,
        comment: 'greeting',
        content: 'Hello world',
        keys: const ['hi', 'hello'],
        secondaryKeys: const ['greet'],
        enabled: true,
        position: 'after_char',
        role: 2,
        order: 5,
        depth: 3,
        probability: 80,
        useProbability: true,
        selectiveLogic: 2,
        caseSensitive: true,
        matchWholeWords: true,
        constant: true,
        selective: true,
        group: 'g1',
        groupWeight: 9,
        automationId: 'auto-1',
        scanDepth: 4,
        extensions: const <String, dynamic>{
          'budgetPolicy': <String, dynamic>{'tier': 'low'},
          'targetingPolicy': <String, dynamic>{
            'scanSources': <String>['history', 'scenario'],
          },
        },
      );

      final restored = WorldInfoEntryModel.fromJson(entry.toJson());

      expect(restored.uid, entry.uid);
      expect(restored.id, entry.id);
      expect(restored.comment, entry.comment);
      expect(restored.content, entry.content);
      expect(restored.keys, entry.keys);
      expect(restored.secondaryKeys, entry.secondaryKeys);
      expect(restored.enabled, entry.enabled);
      expect(restored.position, entry.position);
      expect(restored.role, entry.role);
      expect(restored.order, entry.order);
      expect(restored.depth, entry.depth);
      expect(restored.probability, entry.probability);
      // Advanced fields packed into extensions.st_extra and unpacked back.
      expect(restored.selectiveLogic, entry.selectiveLogic);
      expect(restored.caseSensitive, entry.caseSensitive);
      expect(restored.matchWholeWords, entry.matchWholeWords);
      expect(restored.constant, entry.constant);
      expect(restored.selective, entry.selective);
      expect(restored.group, entry.group);
      expect(restored.groupWeight, entry.groupWeight);
      expect(restored.automationId, entry.automationId);
      expect(restored.scanDepth, entry.scanDepth);
      expect(restored.extensions, entry.extensions);
      expect(restored.extensions.containsKey('st_extra'), isFalse);
      final copied = restored.copyWith(content: 'updated');
      expect(copied.extensions, restored.extensions);
      expect(copied.content, 'updated');
    });
  });

  group('CharacterDraft round-trip', () {
    test('toStorageJson -> fromStorageJson preserves depth prompt', () {
      final draft = CharacterDraft.empty(id: 'char-1').copyWith(
        name: 'Aria',
        depthPrompt: DraftField.set(
          const CharacterDepthPrompt(text: 'stay in character'),
        ),
      );

      final restored = CharacterDraft.fromStorageJson(draft.toStorageJson());

      expect(restored.id, draft.id);
      expect(restored.name, draft.name);
      expect(restored.depthPrompt?.text, 'stay in character');
    });
  });
}
