import 'asset_cover.dart';

/// A collection groups independently editable resources. Membership never
/// changes the character's own worldbook or Skill bindings.
class AssetCollection {
  AssetCollection({
    required this.id,
    required this.name,
    this.description = '',
    List<String> tags = const [],
    String? coverContentHash,
  }) : tags = List.unmodifiable(tags),
       coverContentHash = validateAssetCoverHash(coverContentHash);

  factory AssetCollection.fromJson(Map<String, dynamic> json) =>
      AssetCollection(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String? ?? '',
        tags: (json['tags'] as List?)?.cast<String>() ?? const [],
        coverContentHash: json['cover_content_hash'] as String?,
      );

  final String id;
  final String name;
  final String description;
  final List<String> tags;
  final String? coverContentHash;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'tags': tags,
    if (coverContentHash != null) 'cover_content_hash': coverContentHash,
  };
}

class AssetCollectionItem {
  AssetCollectionItem({
    required this.id,
    required this.collectionId,
    required this.targetType,
    this.targetId,
    this.sourceRepositoryId,
    this.sourceRevisionId,
    this.sortOrder = 0,
    this.group = '',
    this.note = '',
  }) {
    if (!const {
      'character',
      'worldbook',
      'skill',
      'live2d_binding',
      'live2d',
    }.contains(targetType)) {
      throw const FormatException('Invalid collection member type');
    }
    final local = targetId != null && targetId!.isNotEmpty;
    final pinned =
        sourceRepositoryId != null &&
        sourceRepositoryId!.isNotEmpty &&
        sourceRevisionId != null &&
        sourceRevisionId!.isNotEmpty;
    if (local == pinned ||
        (local && (sourceRepositoryId != null || sourceRevisionId != null))) {
      throw const FormatException('Collection member needs exactly one target');
    }
  }

  factory AssetCollectionItem.fromJson(Map<String, dynamic> json) =>
      AssetCollectionItem(
        id: json['id'] as String,
        collectionId: json['collection_id'] as String,
        targetType: json['target_type'] as String,
        targetId: json['target_id'] as String?,
        sourceRepositoryId: json['source_repository_id'] as String?,
        sourceRevisionId: json['source_revision_id'] as String?,
        sortOrder: json['sort_order'] as int? ?? 0,
        group: json['group'] as String? ?? '',
        note: json['note'] as String? ?? '',
      );

  final String id;
  final String collectionId;
  final String targetType;
  final String? targetId;
  final String? sourceRepositoryId;
  final String? sourceRevisionId;
  final int sortOrder;
  final String group;
  final String note;

  AssetCollectionItem copyWith({int? sortOrder, String? group, String? note}) =>
      AssetCollectionItem(
        id: id,
        collectionId: collectionId,
        targetType: targetType,
        targetId: targetId,
        sourceRepositoryId: sourceRepositoryId,
        sourceRevisionId: sourceRevisionId,
        sortOrder: sortOrder ?? this.sortOrder,
        group: group ?? this.group,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'collection_id': collectionId,
    'target_type': targetType,
    if (targetId != null) 'target_id': targetId,
    if (sourceRepositoryId != null) 'source_repository_id': sourceRepositoryId,
    if (sourceRevisionId != null) 'source_revision_id': sourceRevisionId,
    'sort_order': sortOrder,
    'group': group,
    'note': note,
  };
}
