import 'prompt_json.dart';

/// Identity of an authorized, frozen asset source used by an execution host.
class PromptSourceSnapshot {
  const PromptSourceSnapshot({
    required this.key,
    required this.locator,
    required this.resourceId,
    required this.revision,
    required this.contentHash,
  });

  final String key;
  final String locator;
  final String resourceId;
  final String revision;
  final String contentHash;

  Map<String, dynamic> toJson() => {
    'key': key,
    'locator': locator,
    'resource_id': resourceId,
    'revision': revision,
    'content_hash': contentHash,
  };

  factory PromptSourceSnapshot.fromJson(Object? value) {
    final json = promptObject(value, {
      'key',
      'locator',
      'resource_id',
      'revision',
      'content_hash',
    });
    return PromptSourceSnapshot(
      key: promptString(json, 'key'),
      locator: promptString(json, 'locator'),
      resourceId: promptString(json, 'resource_id'),
      revision: promptString(json, 'revision'),
      contentHash: promptString(json, 'content_hash'),
    );
  }
}
