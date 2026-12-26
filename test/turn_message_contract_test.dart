import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
  test('all supported message roles have stable protocol spellings', () {
    expect(TurnMessageRole.values.map((role) => role.wireValue), <String>[
      'system',
      'user',
      'assistant',
    ]);
  });

  test('host identity stays in process and content shape is preserved', () {
    final content = <Map<String, dynamic>>[
      <String, dynamic>{'type': 'text', 'text': 'hello'},
    ];
    final message = TurnMessage(
      role: TurnMessageRole.user,
      content: content,
      sourceId: 'host-local-id',
    );
    expect(message.sourceId, 'host-local-id');
    expect(message.toJson(), <String, dynamic>{
      'role': 'user',
      'content': content,
    });
    expect(message.toJson().containsKey('sourceId'), isFalse);
    expect(
      const TurnMessage(
        role: TurnMessageRole.assistant,
        content: 'reply',
      ).toJson(),
      <String, dynamic>{'role': 'assistant', 'content': 'reply'},
    );
  });
}
