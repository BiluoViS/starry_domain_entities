import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

SkillAsset roleSkill() => SkillAsset(
  id: 'sample-role',
  displayName: 'Sample',
  summary: 'Role',
  scope: SkillScope.characterBound,
  files: [
    SkillFile.text(
      'SKILL.md',
      '---\nname: sample-role\ndescription: Role\n---\n# Role',
    ),
    SkillFile.text('core.md', 'CARD CORE'),
    SkillFile.text('behavior.md', 'BEHAVIOR'),
    SkillFile.text('private.md', 'PRIVATE'),
  ],
  eagerPaths: ['core.md', 'behavior.md'],
  hostedEagerPaths: ['behavior.md'],
  conditionalPaths: {
    'second': SkillConditionalPaths(
      requiresCondition: 'second',
      requiresConditions: ['first'],
      files: ['private.md'],
    ),
  },
);

void main() {
  test('runtime files reject missing authored conditional metadata', () {
    final skill = SkillAsset.fromFiles(
      id: 'role',
      files: [
        SkillFile.text(
          'SKILL.md',
          '---\nname: role\ndescription: Role\n'
              'conditional_paths: {"ready":{"requires_condition":"ready",'
              '"files":["private.md"]}}\n---\nRole',
        ),
        SkillFile.text('private.md', 'PRIVATE'),
      ],
    );
    final inconsistent = skill.copyWith(conditionalPaths: {});
    expect(() => inconsistent.runtimeFiles(), throwsFormatException);
    expect(
      () => inconsistent.runtimeFiles(hosted: true),
      throwsFormatException,
    );
    final json = skill.toJson()..remove('conditional_paths');
    expect(
      () => SkillAsset.fromJson(json).runtimeFiles(hosted: true),
      throwsFormatException,
    );
  });
  test('explicit empty prerequisites match normalized loading metadata', () {
    final skill = SkillAsset.fromFiles(
      id: 'empty-prerequisites',
      files: [
        SkillFile.text(
          'SKILL.md',
          '---\nname: role\ndescription: Role\nhosted_eager_paths: []\n'
              'conditional_paths: {"ready":{"requires_condition":"ready",'
              '"requires_conditions":[],"files":["branch.md"]}}\n---\nRole',
        ),
        SkillFile.text('branch.md', 'BRANCH'),
      ],
    );
    expect(
      skill.instructionText(hosted: true, unlockedConditions: {'ready'}),
      contains('BRANCH'),
    );
    expect(
      SkillAsset.fromJson(
        skill.toJson(),
      ).instructionText(hosted: true, unlockedConditions: {'ready'}),
      contains('BRANCH'),
    );
    expect(
      () => skill
          .copyWith(
            conditionalPaths: {
              'ready': SkillConditionalPaths(
                requiresCondition: 'ready',
                requiresConditions: ['extra'],
                files: ['branch.md'],
              ),
            },
          )
          .validateForUse(),
      throwsFormatException,
    );
  });
  test('transitive condition prerequisites cannot be bypassed', () {
    final skill = SkillAsset(
      id: 'role',
      displayName: 'Role',
      summary: 'Role',
      files: [
        SkillFile.text('SKILL.md', '---\nname: role\ndescription: Role\n---'),
        SkillFile.text('first.md', 'FIRST'),
        SkillFile.text('second.md', 'SECOND'),
      ],
      hostedEagerPaths: [],
      conditionalPaths: {
        'first': SkillConditionalPaths(
          requiresCondition: 'first',
          requiresConditions: ['root'],
          files: ['first.md'],
        ),
        'second': SkillConditionalPaths(
          requiresCondition: 'second',
          requiresConditions: ['first'],
          files: ['second.md'],
        ),
      },
    );
    expect(
      skill.runtimePaths(hosted: true, unlockedConditions: {'first', 'second'}),
      isEmpty,
    );
    expect(
      skill.runtimePaths(
        hosted: true,
        unlockedConditions: {'root', 'first', 'second'},
      ),
      ['first.md', 'second.md'],
    );
    expect(
      () => skill.copyWith(
        conditionalPaths: {
          'first': SkillConditionalPaths(
            requiresCondition: 'first',
            requiresConditions: ['second'],
            files: ['first.md'],
          ),
          'second': SkillConditionalPaths(
            requiresCondition: 'second',
            requiresConditions: ['first'],
            files: ['second.md'],
          ),
        },
      ),
      throwsFormatException,
    );
  });
  test('file imports retain explicit hosted paths and gate tool access', () {
    final skill = SkillAsset.fromFiles(
      id: 'role',
      files: [
        SkillFile.text(
          'SKILL.md',
          '---\nname: role\ndescription: Role\n'
              'eager_paths: ["core.md"]\n'
              'hosted_eager_paths: []\n'
              'conditional_paths: {"second":{"requires_condition":"second",'
              '"requires_conditions":["first"],"files":["private.md"]}}\n'
              '---\nCore and references',
        ),
        SkillFile.text('core.md', 'CORE'),
        SkillFile.text('private.md', 'PRIVATE'),
      ],
    );
    expect(skill.hostedEagerPaths, isEmpty);
    expect(skill.scope, SkillScope.characterBound);
    expect(skill.runtimeFiles(hosted: true).map((file) => file.path), [
      'SKILL.md',
    ]);
    expect(
      skill.runtimeFiles().map((file) => file.path),
      isNot(contains('private.md')),
    );
    expect(
      skill
          .runtimeFiles(hosted: true, unlockedConditions: {'first', 'second'})
          .map((file) => file.path),
      ['SKILL.md', 'private.md'],
    );
    expect(
      () => SkillAsset.fromFiles(
        id: 'bad',
        files: [
          SkillFile.text(
            'SKILL.md',
            '---\nname: bad\ndescription: Bad\nhosted_eager_paths: null\n---',
          ),
        ],
      ),
      throwsFormatException,
    );
    expect(
      () => skillLoadingMetadata(
        '---\nhosted_eager_paths: []\nhosted_eager_paths: []\n---',
      ),
      throwsFormatException,
    );
    expect(
      () => skill
          .copyWith(hostedEagerPaths: DraftField.set(['core.md']))
          .validateForUse(),
      throwsFormatException,
    );
  });
  test('hosted paths retain explicit emptiness and complete round trip', () {
    final skill = roleSkill();
    expect(SkillAsset.fromJson(skill.toJson()).toJson(), skill.toJson());
    final json = skill.toJson()..['hosted_eager_paths'] = <String>[];
    final empty = SkillAsset.fromJson(json);
    expect(empty.instructionText(hosted: true), '');
    expect(empty.toJson()['hosted_eager_paths'], isEmpty);
    json['hosted_eager_paths'] = null;
    expect(() => SkillAsset.fromJson(json), throwsFormatException);
  });
  test(
    'hosted loading excludes core and requires all branch prerequisites',
    () {
      final skill = roleSkill();
      expect(skill.instructionText(), contains('CARD CORE'));
      expect(skill.instructionText(hosted: true), isNot(contains('CARD CORE')));
      expect(
        skill.instructionText(hosted: true, unlockedConditions: {'second'}),
        isNot(contains('PRIVATE')),
      );
      expect(
        skill.instructionText(
          hosted: true,
          loadMode: SkillLoadMode.conditionalOnly,
          unlockedConditions: {'first', 'second'},
        ),
        contains('PRIVATE'),
      );
      expect(
        skill.instructionText(
          hosted: true,
          loadMode: SkillLoadMode.conditionalOnly,
          unlockedConditions: {'first', 'second'},
        ),
        isNot(contains('BEHAVIOR')),
      );
    },
  );
  test('load mode overlays without changing activation', () {
    final base = SkillBindingConfiguration(
      activation: SkillActivation.always,
      loadMode: SkillLoadMode.eager,
    );
    final result = base.overlay(
      SkillBindingConfiguration.fromJson({'load_mode': 'conditional_only'}),
    );
    expect(result.activation, SkillActivation.always);
    expect(result.loadMode, SkillLoadMode.conditionalOnly);
    expect(
      () => SkillBindingConfiguration.fromJson({'load_mode': 'unknown'}),
      throwsFormatException,
    );
  });
}
