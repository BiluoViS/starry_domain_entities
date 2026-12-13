/// Shared conversation message primitives.
///
/// These are domain value shapes, not compiler execution results. They are
/// hosted here so the application and the injection service can stop depending
/// on the prompt compiler Dart package.
library;

enum TurnMessageRole {
  system,
  user,
  assistant;

  String get wireValue => switch (this) {
    TurnMessageRole.system => 'system',
    TurnMessageRole.user => 'user',
    TurnMessageRole.assistant => 'assistant',
  };
}

class TurnMessage {
  const TurnMessage({required this.role, required this.content, this.sourceId});

  final TurnMessageRole role;
  final dynamic content;

  /// Host-ledger message identity. In-process only; never emitted by [toJson].
  final String? sourceId;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'role': role.wireValue,
    'content': content,
  };
}
