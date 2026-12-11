import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10);
  Worldbook read(Map<String, dynamic> json) => Worldbook.fromJson(
    json,
    id: 'book',
    ownerUserId: 'owner',
    createdAt: now,
    updatedAt: now,
    entryId: (uid) => 'row-$uid',
  );

  test(
    'canonical content, extensions and explicit zero order survive all readers',
    () {
      final json = <String, dynamic>{
        'name': 'Book',
        'description': '  authored  ',
        'scan_depth': 8,
        'token_budget': 420,
        'recursive_scanning': true,
        'max_recursion_depth': 7,
        'allow_entry_cascade': false,
        'tags': ['tag'],
        'creator_notes': 'notes',
        'extensions': {
          'vendor': {'revision': 3},
        },
        'entries': [
          for (final position in kWorldInfoPositions)
            {
              'id': 'old-row-$position',
              'uid': position,
              'comment': 'memo',
              'content': '  content\n',
              'keys': ['k'],
              'secondary_keys': ['other'],
              'enabled': false,
              'position': position,
              'role': 2,
              'order': 17,
              'depth': 3,
              'probability': 73,
              'use_probability': false,
              'sticky': 4,
              'cooldown': 2,
              'delay': 1,
              'selective_logic': 3,
              'case_sensitive': true,
              'match_whole_words': true,
              'constant': true,
              'selective': true,
              'group': 'g',
              'group_weight': 19,
              'group_override': 100,
              'use_group': true,
              'use_group_scoring': true,
              'prevent_recursion': true,
              'exclude_recursion': true,
              'delay_until_recursion': true,
              'automation_id': 'auto',
              'add_memo': true,
              'character_filter': {
                'names': ['Mint'],
              },
              'scan_depth': 2,
              'insertion_order': 0,
              'budget_priority': 8,
              'vectorized': 'true',
              'display_index': 9,
              'is_favorite': true,
              'extensions': {
                'activationPolicy': {'delayLevel': 4},
                'outputPolicy': {'outlet': 'named'},
                'st_extra': {
                  'id': 5,
                  'vectorized': true,
                  'order': 120,
                  'vendor': [1, 2],
                },
              },
            },
        ],
      };
      final book = read(json);
      final reloaded = read(book.toJson());
      expect(reloaded.toJson(), book.toJson());
      expect(
        reloaded.entries.map((entry) => entry.insertionOrder),
        everyElement(0),
      );
      for (final entry in reloaded.entries) {
        final model = worldbookEntryModelFromAsset(entry);
        expect(model.id, 5);
        expect(model.vectorized, true);
        expect(model.outletName, 'named');
        final saved = canonicalWorldbookEntryFromModel(
          model: model,
          id: entry.id,
          worldbookId: entry.worldbookId,
          createdAt: now,
          updatedAt: now,
          localUpdatedAt: now,
          syncState: 'draft',
          insertionOrder: model.insertionOrder,
        );
        expect(saved.entryUid, entry.entryUid);
        expect(saved.entryOrder, 17);
        expect(saved.extensions['activationPolicy'], {'delayLevel': 4});
        expect((saved.extensions['st_extra'] as Map)['vendor'], [1, 2]);
        expect((saved.extensions['st_extra'] as Map)['order'], 120);
        expect(worldbookEntryModelFromAsset(saved).toJson(), model.toJson());
      }
    },
  );

  test('canonical reader rejects incomplete entries and foreign positions', () {
    for (final entry in <Object>[
      1,
      {'content': 'missing identity'},
      {'uid': 'x', 'position': 4},
      {'uid': 'x', 'position': 'atdepth'},
    ]) {
      expect(
        () => read({
          'entries': [entry],
        }),
        throwsA(
          anyOf(
            isA<FormatException>(),
            isA<InvalidWorldInfoPositionException>(),
          ),
        ),
      );
    }
    expect(() => read({'entries': <String, Object?>{}}), throwsFormatException);
  });

  test('canonical character reader keeps all content and host identity', () {
    final raw = <String, dynamic>{
      'name': 'Mint',
      'nickname': 'M',
      'description': ' desc\n',
      'personality': 'p',
      'scenario': 's',
      'first_message': 'hello',
      'alternate_greetings': ['a'],
      'group_only_greetings': ['g'],
      'example_messages': 'e',
      'system_prompt': 'sys',
      'post_history_instructions': 'post',
      'depth_prompt': {'text': 'depth', 'depth': 8, 'role': 'user'},
      'talkativeness': 0.8,
      'creator_notes': 'notes',
      'character_version': '2.1',
      'tags': ['tag'],
      'is_system': true,
      'visibility_scope': 'private',
      'created_at': '2026-12-09T12:00:00+08:00',
      'updated_at': '2026-12-10T12:00:00+08:00',
    };
    final character = Character.fromJson(
      raw,
      id: 'character',
      ownerUserId: 'owner',
      createdAt: now,
      updatedAt: now,
    );
    final copy = Character.fromJson(
      character.toJson(),
      id: 'character',
      ownerUserId: 'owner',
      createdAt: now,
      updatedAt: now,
    );
    expect(copy.toJson(), character.toJson());
    expect(copy.createdAt, DateTime.utc(2026, 12, 9, 4));
    expect(copy.description, ' desc\n');
    expect(copy.depthPrompt!.depth, 8);
  });
}
