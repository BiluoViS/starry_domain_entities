class Live2dAliasMapping {
  const Live2dAliasMapping({
    required this.id,
    required this.ownerUserId,
    required this.version,
    required this.motions,
    required this.expressions,
    required this.isSystem,
    required this.visibilityScope,
    required this.createdAt,
    required this.updatedAt,
    this.syncState = 'synced',
    this.localUpdatedAt,
  });

  final String id;
  final String ownerUserId;
  final int version;
  final Map<String, dynamic> motions;
  final Map<String, dynamic> expressions;
  final bool isSystem;
  final String visibilityScope;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncState;
  final DateTime? localUpdatedAt;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'owner_user_id': ownerUserId,
      'version': version,
      'motions': motions,
      'expressions': expressions,
      'is_system': isSystem,
      'visibility_scope': visibilityScope,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}

class Live2dBinding {
  const Live2dBinding({
    required this.id,
    required this.ownerUserId,
    required this.aliasMappingId,
    required this.bundleAssetId,
    required this.version,
    required this.modelJsonPath,
    required this.visible,
    required this.layoutX,
    required this.layoutY,
    required this.layoutCenterX,
    required this.layoutCenterY,
    required this.layoutScale,
    required this.isSystem,
    required this.visibilityScope,
    required this.createdAt,
    required this.updatedAt,
    this.layoutWidth,
    this.layoutHeight,
    this.startupMotionAlias,
    this.startupExpressionAlias,
    this.idleMotionAlias,
    this.syncState = 'synced',
    this.localUpdatedAt,
  });

  final String id;
  final String ownerUserId;
  final String aliasMappingId;
  final String bundleAssetId;
  final int version;
  final String modelJsonPath;
  final bool visible;
  final double layoutX;
  final double layoutY;
  final double layoutCenterX;
  final double layoutCenterY;
  final double layoutScale;
  final double? layoutWidth;
  final double? layoutHeight;
  final String? startupMotionAlias;
  final String? startupExpressionAlias;
  final String? idleMotionAlias;
  final bool isSystem;
  final String visibilityScope;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncState;
  final DateTime? localUpdatedAt;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'owner_user_id': ownerUserId,
      'alias_mapping_id': aliasMappingId,
      'bundle_asset_id': bundleAssetId,
      'version': version,
      'model_json_path': modelJsonPath,
      'visible': visible,
      'layout_x': layoutX,
      'layout_y': layoutY,
      'layout_center_x': layoutCenterX,
      'layout_center_y': layoutCenterY,
      'layout_width': layoutWidth,
      'layout_height': layoutHeight,
      'layout_scale': layoutScale,
      'startup_motion_alias': startupMotionAlias,
      'startup_expression_alias': startupExpressionAlias,
      'idle_motion_alias': idleMotionAlias,
      'is_system': isSystem,
      'visibility_scope': visibilityScope,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}

class LayeredSpriteMapping {
  const LayeredSpriteMapping({
    required this.id,
    required this.ownerUserId,
    required this.bundleAssetId,
    required this.version,
    required this.mode,
    required this.base,
    required this.slots,
    required this.presets,
    required this.defaults,
    required this.layerOrder,
    required this.isSystem,
    required this.visibilityScope,
    required this.createdAt,
    required this.updatedAt,
    this.syncState = 'synced',
    this.localUpdatedAt,
  });

  final String id;
  final String ownerUserId;
  final String bundleAssetId;
  final int version;
  final String mode;
  final Map<String, dynamic> base;
  final Map<String, dynamic> slots;
  final Map<String, dynamic> presets;
  final Map<String, dynamic> defaults;
  final List<dynamic> layerOrder;
  final bool isSystem;
  final String visibilityScope;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncState;
  final DateTime? localUpdatedAt;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'owner_user_id': ownerUserId,
      'bundle_asset_id': bundleAssetId,
      'version': version,
      'mode': mode,
      'base': base,
      'slots': slots,
      'presets': presets,
      'defaults': defaults,
      'layer_order': layerOrder,
      'is_system': isSystem,
      'visibility_scope': visibilityScope,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}
