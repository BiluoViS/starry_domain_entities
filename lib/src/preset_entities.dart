class CharacterPreset {
  const CharacterPreset({
    required this.id,
    required this.ownerUserId,
    required this.characterId,
    required this.name,
    required this.slug,
    required this.description,
    required this.isDefault,
    required this.isArchived,
    required this.createdAt,
    required this.updatedAt,
    this.packageUuid,
    this.packageNamespace,
    this.packageSlug,
    this.packageQualifiedId,
    this.forkedFromPublicationId,
    this.syncState = 'synced',
    this.localUpdatedAt,
  });

  final String id;
  final String ownerUserId;
  final String characterId;
  final String name;
  final String slug;
  final String? packageUuid;
  final String? packageNamespace;
  final String? packageSlug;
  final String? packageQualifiedId;
  final String description;
  final bool isDefault;
  final bool isArchived;
  final String? forkedFromPublicationId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncState;
  final DateTime? localUpdatedAt;

  CharacterPreset copyWith({
    String? id,
    String? ownerUserId,
    String? characterId,
    String? name,
    String? slug,
    String? packageUuid,
    String? packageNamespace,
    String? packageSlug,
    String? packageQualifiedId,
    String? description,
    bool? isDefault,
    bool? isArchived,
    String? forkedFromPublicationId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? syncState,
    DateTime? localUpdatedAt,
  }) {
    return CharacterPreset(
      id: id ?? this.id,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      characterId: characterId ?? this.characterId,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      packageUuid: packageUuid ?? this.packageUuid,
      packageNamespace: packageNamespace ?? this.packageNamespace,
      packageSlug: packageSlug ?? this.packageSlug,
      packageQualifiedId: packageQualifiedId ?? this.packageQualifiedId,
      description: description ?? this.description,
      isDefault: isDefault ?? this.isDefault,
      isArchived: isArchived ?? this.isArchived,
      forkedFromPublicationId:
          forkedFromPublicationId ?? this.forkedFromPublicationId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
      localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'owner_user_id': ownerUserId,
      'character_id': characterId,
      'name': name,
      'slug': slug,
      'package_uuid': packageUuid,
      'package_namespace': packageNamespace,
      'package_slug': packageSlug,
      'package_qualified_id': packageQualifiedId,
      'description': description,
      'is_default': isDefault,
      'is_archived': isArchived,
      'forked_from_publication_id': forkedFromPublicationId,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}

class CharacterPresetRelation {
  const CharacterPresetRelation({
    required this.id,
    required this.presetId,
    required this.targetType,
    required this.targetId,
    required this.role,
    required this.profile,
    required this.enabled,
    required this.sortOrder,
    required this.isPrimary,
    required this.exportIncluded,
    required this.settings,
    required this.annotations,
    required this.createdAt,
    required this.updatedAt,
    this.syncState = 'synced',
    this.localUpdatedAt,
  });

  final String id;
  final String presetId;
  final String targetType;
  final String targetId;
  final String role;
  final String profile;
  final bool enabled;
  final int sortOrder;
  final bool isPrimary;
  final bool exportIncluded;
  final Map<String, dynamic> settings;
  final Map<String, dynamic> annotations;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncState;
  final DateTime? localUpdatedAt;

  CharacterPresetRelation copyWith({
    String? id,
    String? presetId,
    String? targetType,
    String? targetId,
    String? role,
    String? profile,
    bool? enabled,
    int? sortOrder,
    bool? isPrimary,
    bool? exportIncluded,
    Map<String, dynamic>? settings,
    Map<String, dynamic>? annotations,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? syncState,
    DateTime? localUpdatedAt,
  }) {
    return CharacterPresetRelation(
      id: id ?? this.id,
      presetId: presetId ?? this.presetId,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      role: role ?? this.role,
      profile: profile ?? this.profile,
      enabled: enabled ?? this.enabled,
      sortOrder: sortOrder ?? this.sortOrder,
      isPrimary: isPrimary ?? this.isPrimary,
      exportIncluded: exportIncluded ?? this.exportIncluded,
      settings: settings ?? this.settings,
      annotations: annotations ?? this.annotations,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
      localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'preset_id': presetId,
      'target_type': targetType,
      'target_id': targetId,
      'role': role,
      'profile': profile,
      'enabled': enabled,
      'sort_order': sortOrder,
      'is_primary': isPrimary,
      'export_included': exportIncluded,
      'settings': settings,
      'annotations': annotations,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}

class CharacterPresetPublication {
  const CharacterPresetPublication({
    required this.id,
    required this.presetId,
    required this.publisherUserId,
    required this.publicationVersion,
    required this.packageUuid,
    required this.packageNamespace,
    required this.packageSlug,
    required this.packageQualifiedId,
    required this.title,
    required this.summary,
    required this.visibilityScope,
    required this.snapshotManifest,
    required this.snapshotRelations,
    required this.publishedAt,
    required this.createdAt,
    this.retiredAt,
  });

  final String id;
  final String presetId;
  final String publisherUserId;
  final int publicationVersion;
  final String packageUuid;
  final String packageNamespace;
  final String packageSlug;
  final String packageQualifiedId;
  final String title;
  final String summary;
  final String visibilityScope;
  final Map<String, dynamic> snapshotManifest;
  final List<dynamic> snapshotRelations;
  final DateTime publishedAt;
  final DateTime? retiredAt;
  final DateTime createdAt;
}
