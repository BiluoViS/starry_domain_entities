import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
  final stamp = DateTime.parse('2026-12-10T12:00:00+08:00');
  Persona complete() => Persona(
    id: 'persona',
    name: 'User',
    createdAt: stamp,
    updatedAt: stamp,
    avatarPath: 'avatar.png',
    isDefault: true,
    description: 'description',
    connections: const [
      PersonaConnection(
        characterId: 'character',
        lockType: PersonaLockType.chat,
      ),
      PersonaConnection(groupId: 'group', lockType: PersonaLockType.character),
    ],
    descriptionSettings: const PersonaDescriptionSettings(
      position: PersonaDescriptionPosition.bottomAN,
      depth: 2,
      role: PersonaDescriptionRole.user,
    ),
    systemPromptOverride: 'system',
    postHistoryInstructions: 'history',
    tags: const ['tag'],
    creatorNotes: 'notes',
    isFavorite: true,
  );

  test('complete persona round trip preserves every asset field and UTC', () {
    final original = complete();
    final restored = Persona.fromJson(original.toJson());
    expect(restored, original);
    expect(restored.hashCode, original.hashCode);
    expect(restored.createdAt.isUtc, isTrue);
    expect(original.toJson()['createdAt'], '2026-12-10T04:00:00.000Z');
    expect(
      restored.getCharacterConnection('character')?.lockType,
      PersonaLockType.chat,
    );
    expect(restored.isConnectedToGroup('group'), isTrue);
    expect(restored.isLockedToChat, isTrue);
    expect(restored.isLockedToCharacter, isTrue);
  });

  test('copyWith clears nullable fields while omissions preserve them', () {
    final original = complete();
    expect(original.copyWith(), original);
    final cleared = original.copyWith(
      avatarPath: null,
      systemPromptOverride: null,
      postHistoryInstructions: null,
    );
    expect(cleared.avatarPath, isNull);
    expect(cleared.systemPromptOverride, isNull);
    expect(cleared.postHistoryInstructions, isNull);
    final connection = original.connections.first.copyWith(characterId: null);
    expect(connection.characterId, isNull);
    expect(connection.lockType, PersonaLockType.chat);
  });

  test('defaults and list value equality survive serialization', () {
    final json = {
      'id': 'persona',
      'name': 'User',
      'createdAt': '2026-12-10T04:00:00.000Z',
      'updatedAt': '2026-12-10T04:00:00.000Z',
    };
    final first = Persona.fromJson(json);
    expect(first, Persona.fromJson(json));
    expect(first.descriptionSettings, const PersonaDescriptionSettings());
    expect(first.connections, isEmpty);
    expect(first.tags, isEmpty);
    expect(() => first.tags.add('mutable'), throwsUnsupportedError);
    expect(complete().copyWith(tags: ['tag']), complete());
  });
}
