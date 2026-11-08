import 'dart:convert';
import 'dart:typed_data';

import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
  const entry =
      '---\nname: lawine\ndescription: Role guidance\n'
      'allowed-tools: shell\ncustom: preserve\n---\n\nOriginal body\n';
  SkillAsset skill() => SkillAsset(
    id: 'skill-a',
    displayName: '拉薇',
    summary: '演绎',
    files: [
      SkillFile.text('SKILL.md', entry),
      SkillFile.text('references/behavior.md', '# Behavior\n'),
      SkillFile.text('references/private.md', 'Not eagerly loaded'),
    ],
    eagerPaths: ['references/behavior.md'],
  );

  test('multi-file wire round trip preserves original text and metadata', () {
    final source = skill();
    final restored = SkillAsset.fromJson(
      (jsonDecode(jsonEncode(source.toJson())) as Map).cast<String, dynamic>(),
    );
    expect(restored.toJson(), source.toJson());
    expect(restored.document!.originalText, entry);
    expect(restored.requiredTools, isEmpty);
    expect(restored.instructionText(), contains('# Behavior'));
    expect(restored.instructionText(), isNot(contains('Not eagerly loaded')));
  });

  test('file bytes are frozen for snapshots', () {
    final bytes = Uint8List.fromList([1, 2]);
    final file = SkillFile(path: 'assets/example.bin', bytes: bytes);
    bytes[0] = 9;
    expect(file.bytes[0], 1);
    expect(() => file.bytes[0] = 9, throwsUnsupportedError);
  });

  test('invalid documents remain editable but cannot be used', () {
    final invalid = skill().copyWith(
      files: [SkillFile.text('SKILL.md', 'draft text')],
      eagerPaths: [],
    );
    expect(SkillAsset.fromJson(invalid.toJson()).document, isNull);
    expect(invalid.validateForUse, throwsFormatException);
  });

  test(
    'empty draft files survive wire serialization without becoming usable',
    () {
      final draft = SkillAsset(
        id: 'empty-draft',
        displayName: 'Blank resource',
        summary: '',
        files: [SkillFile.text('SKILL.md', '')],
      );
      final restored = SkillAsset.fromJson(draft.toJson());
      expect(restored.file('SKILL.md')!.bytes, isEmpty);
      expect(restored.toJson(), draft.toJson());
      expect(restored.document, isNull);
      expect(restored.validateForUse, throwsFormatException);
    },
  );

  test('paths and canonical collisions reject unsafe files', () {
    for (final path in [
      '/SKILL.md',
      '../secret',
      'a/../../secret',
      r'a\SKILL.md',
      'a//b',
      'a/./b',
      'C:/secret',
      'a/NUL.txt',
      'a/b.',
      'a/b ',
      'a/\u0000b',
    ]) {
      expect(() => SkillFile.text(path, 'text'), throwsFormatException);
    }
    expect(
      () => SkillAsset(
        id: 'a',
        displayName: '',
        summary: '',
        files: [
          SkillFile.text('SKILL.md', entry),
          SkillFile.text('skill.md', entry),
        ],
      ),
      throwsFormatException,
    );
    expect(
      () => skill().copyWith(eagerPaths: ['references/missing.md']),
      throwsFormatException,
    );
  });

  test('binding wire round trip is strict about activation', () {
    final source = CharacterSkillBinding(
      id: 'b',
      characterId: 'c',
      skillId: 's',
      skillSnapshot: skill().copyWith(id: 's'),
      enabled: false,
      activation: SkillActivation.manual,
      required: true,
      sortOrder: 7,
      purpose: 'For this character',
    );
    expect(
      CharacterSkillBinding.fromJson(source.toJson()).toJson(),
      source.toJson(),
    );
    expect(
      () => CharacterSkillBinding.fromJson({
        ...source.toJson(),
        'activation': 'unknown',
      }),
      throwsFormatException,
    );
  });

  test('binding snapshots and configuration layers survive a round trip', () {
    final binding = CharacterSkillBinding(
      id: 'binding',
      characterId: 'character',
      skillId: 'skill-a',
      skillSnapshot: skill(),
      recommendedConfiguration: const SkillBindingConfiguration(
        activation: SkillActivation.onDemand,
        required: true,
        purpose: 'Author recommendation',
      ),
      enabled: false,
    );
    final restored = CharacterSkillBinding.fromJson(binding.toJson());
    expect(restored.skillSnapshot.toJson(), skill().toJson());
    expect(restored.enabled, isFalse);
    expect(restored.activation, SkillActivation.onDemand);
    expect(restored.toJson(), binding.toJson());
    final effective = restored.effectiveConfiguration(
      session: const SkillBindingConfiguration(enabled: true),
      turn: const SkillBindingConfiguration(activation: SkillActivation.manual),
    );
    expect(effective.enabled, isTrue);
    expect(effective.activation, SkillActivation.manual);
    expect(effective.required, isTrue);
    expect(restored.enabled, isFalse);
    final copied = restored.copyWith(skillId: 'copy');
    expect(copied.skillSnapshot.id, 'copy');
    expect(copied.userConfiguration.toJson(), {'enabled': false});
    expect(
      () => CharacterSkillBinding.fromJson({
        ...binding.toJson(),
        'skill_snapshot': null,
      }),
      throwsFormatException,
    );
  });

  test('nested agent metadata cannot mutate a confirmed Skill', () {
    final values = <String, dynamic>{
      'binding_defaults': {'activation': 'manual'},
      'purposes': ['writing', 'research'],
    };
    final frozen = skill().copyWith();
    final withMetadata = SkillAsset(
      id: frozen.id,
      displayName: frozen.displayName,
      summary: frozen.summary,
      files: frozen.files,
      annotations: values,
    );
    values['purposes'][0] = 'changed';
    expect(withMetadata.annotations['purposes'], ['writing', 'research']);
    expect(
      () => withMetadata.annotations['purposes'][0] = 'changed',
      throwsUnsupportedError,
    );
  });
}
