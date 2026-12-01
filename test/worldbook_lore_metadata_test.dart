import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:starry_prompt_compiler/starry_prompt_compiler.dart';
import 'package:test/test.dart';

void main() {
  test('complete overview round trip preserves lore qualification', () {
    final entry = WorldInfoEntryModel.fromJson({
      'uid': 'entry',
      'content': 'Harbor closes at dusk.',
      'budget_priority': 80,
      'eligibility': {
        'required_conditions': ['visit'],
        'min_stage': 'visited',
        'speaker_scope': ['guide'],
      },
      'unit_projections': [
        {
          'asset_id': 'harbor-setting',
          'revision': 'a',
          'unit_id': 'curfew',
          'scope': 'present',
        },
      ],
    });
    final draft = WorldBookDraft(
      id: 'book',
      name: 'Harbor',
      entries: [entry],
      createdAt: DateTime.utc(2026),
      modifiedAt: DateTime.utc(2026),
    );
    final restored = WorldBookDraft.fromProjection(
      draft.toOverviewProjection(),
      draft.id,
    ).copyWith(name: 'Updated');
    expect(restored.entries.single.budgetPriority, 80);
    expect(
      restored.entries.single.eligibility!.toJson(),
      entry.eligibility!.toJson(),
    );
    expect(restored.entries.single.unitProjections, entry.unitProjections);
    final exported =
        (restored.toCanonicalJson()['entries'] as List).single as Map;
    expect(exported['eligibility'], entry.eligibility!.toJson());
    expect(
      exported['unit_projections'],
      entry.unitProjections.map((item) => item.toJson()).toList(),
    );
  });

  test(
    'lore identities survive layout edits and expire when the text changes',
    () {
      final json = {
        'uid': 'entry',
        'content': 'Harbor closes at dusk.',
        'budget_priority': 80,
        'eligibility': {
          'required_conditions': ['clue', 'visit'],
          'min_stage': 'visited',
          'speaker_scope': ['guide'],
        },
        'unit_projections': [
          {
            'asset_id': 'harbor-setting',
            'revision': 'a',
            'unit_id': 'curfew',
            'scope': 'present',
          },
        ],
      };
      final parsed = WorldInfoEntryModel.fromJson(json);
      final edited = parsed.copyWith(insertionOrder: 80);
      final restored = WorldInfoEntryModel.fromJson(edited.toJson());
      expect(restored.budgetPriority, 80);
      expect(restored.eligibility!.toJson(), json['eligibility']);
      expect(
        restored.unitProjections.single,
        const PromptUnitIdentity(
          assetId: 'harbor-setting',
          revision: 'a',
          unitId: 'curfew',
          scope: 'present',
        ),
      );
      expect(
        restored.copyWith(eligibility: null).toJson(),
        isNot(contains('eligibility')),
      );
      expect(
        restored.copyWith(unitProjections: []).toJson(),
        isNot(contains('unit_projections')),
      );
      final rewritten = restored.copyWith(
        content: 'Harbor closes before dusk.',
      );
      expect(rewritten.unitProjections, isEmpty);
      expect(rewritten.eligibility!.toJson(), json['eligibility']);
    },
  );
}
