import 'package:starry_prompt_compiler/starry_prompt_compiler.dart'
    show
        CharacterDepthPrompt,
        LoreConditionDefinition,
        LoreEligibility,
        PromptUnitIdentity;

import 'skill_entities.dart';

sealed class AssetOverviewProjection {
  const AssetOverviewProjection();
}

final class SkillAssetOverviewProjection extends AssetOverviewProjection {
  const SkillAssetOverviewProjection({this.skill, this.readMetadata});

  /// Present only when the complete file tree is available.
  final SkillAsset? skill;
  final SkillReadMetadata? readMetadata;

  SkillReadMetadata? get metadata =>
      readMetadata ??
      (skill == null ? null : SkillReadMetadata.fromSkill(skill!));
}

final class CollectionAssetOverviewProjection extends AssetOverviewProjection {
  CollectionAssetOverviewProjection({
    required List<Map<String, dynamic>> items,
    this.unavailableItemCount = 0,
  }) : items = List.unmodifiable(items.map(Map<String, dynamic>.unmodifiable));

  /// These are already filtered for the viewer by the server.
  final List<Map<String, dynamic>> items;
  final int unavailableItemCount;
}

final class CharacterAssetOverviewProjection extends AssetOverviewProjection {
  const CharacterAssetOverviewProjection({
    required this.basic,
    required this.identity,
    required this.behavior,
    required this.media,
    required this.advanced,
    this.isComplete = false,
    this.safety = const CharacterOverviewSafety(nsfwLevel: 0),
  });

  final CharacterOverviewBasic basic;
  final CharacterOverviewIdentity identity;
  final CharacterOverviewBehavior behavior;
  final CharacterOverviewMedia media;
  final CharacterOverviewAdvanced advanced;
  final CharacterOverviewSafety safety;
  final bool isComplete;
}

final class CharacterOverviewBasic {
  const CharacterOverviewBasic({required this.name, required this.nickname});

  final String name;
  final String nickname;
}

final class CharacterOverviewIdentity {
  const CharacterOverviewIdentity({
    required this.tags,
    required this.description,
    required this.personality,
    required this.scenario,
  });

  final List<String> tags;
  final String description;
  final String personality;
  final String scenario;
}

final class CharacterOverviewBehavior {
  const CharacterOverviewBehavior({
    required this.firstMessage,
    required this.alternateGreetings,
    required this.exampleMessages,
    this.groupOnlyGreetings = const [],
  });

  final String firstMessage;
  final List<String> alternateGreetings;
  final List<String> groupOnlyGreetings;
  final String exampleMessages;
}

final class CharacterOverviewMedia {
  const CharacterOverviewMedia({
    required this.avatarUrl,
    required this.coverUrl,
    required this.illustrationUrl,
    required this.backgroundUrl,
  });

  final String? avatarUrl;
  final String? coverUrl;
  final String? illustrationUrl;
  final String? backgroundUrl;
}

final class CharacterOverviewAdvanced {
  const CharacterOverviewAdvanced({
    required this.systemPrompt,
    required this.postHistoryInstructions,
    required this.depthPrompt,
    required this.groupChatTalkativeness,
    this.creatorNotes = '',
    this.characterVersion = '',
    this.loreConditions = const {},
  });

  final String systemPrompt;
  final String postHistoryInstructions;
  final CharacterDepthPrompt? depthPrompt;
  final double? groupChatTalkativeness;

  /// Author-facing notes carried by the character card body.
  final String creatorNotes;

  /// Card body version string (`character_version` in the manifest content).
  final String characterVersion;
  final Map<String, LoreConditionDefinition> loreConditions;
}

final class CharacterOverviewSafety {
  const CharacterOverviewSafety({required int nsfwLevel})
    : _nsfwLevel = nsfwLevel;

  final int _nsfwLevel;

  int get nsfwLevel {
    if (_nsfwLevel < 0) {
      throw ArgumentError.value(
        _nsfwLevel,
        'nsfwLevel',
        'Character NSFW level must be non-negative.',
      );
    }
    return _nsfwLevel;
  }
}

final class WorldbookAssetOverviewProjection extends AssetOverviewProjection {
  WorldbookAssetOverviewProjection({
    required this.basic,
    required this.scan,
    required this.relation,
    required this.entries,
    this.media = const WorldbookOverviewMedia(),
    this.isComplete = false,
    this.creatorNotes = '',
    this.extensions = const <String, dynamic>{},
  }) {
    _validateScan(scan);
    _validateEntries(entries);
  }

  final WorldbookOverviewBasic basic;
  final WorldbookOverviewScan scan;
  final WorldbookOverviewRelation relation;
  final List<WorldbookOverviewEntry> entries;
  final bool isComplete;
  final String creatorNotes;
  final Map<String, dynamic> extensions;

  /// Published media slots. Worldbooks previously had no media channel at all,
  /// so a published cover could only appear on a square card and never on the
  /// detail header. Keep the same four slots as characters so the read plane
  /// maps package media once for both types.
  final WorldbookOverviewMedia media;

  static void _validateScan(WorldbookOverviewScan scan) {
    if (scan.depth < 0) {
      throw ArgumentError.value(
        scan.depth,
        'scan.depth',
        'Worldbook scan depth must be non-negative.',
      );
    }
    final maxRecursionDepth = scan.maxRecursionDepth;
    if (maxRecursionDepth != null && maxRecursionDepth < 0) {
      throw ArgumentError.value(
        maxRecursionDepth,
        'scan.maxRecursionDepth',
        'Worldbook max recursion depth must be non-negative.',
      );
    }
  }

  static void _validateEntries(List<WorldbookOverviewEntry> entries) {
    final seenUids = <String>{};
    for (final entry in entries) {
      if (entry.uid.trim().isEmpty) {
        throw ArgumentError.value(
          entry.uid,
          'entries.uid',
          'Worldbook entry uid must be non-empty.',
        );
      }
      if (!seenUids.add(entry.uid)) {
        throw ArgumentError.value(
          entry.uid,
          'entries.uid',
          'Worldbook entry uid must be unique.',
        );
      }
      if (entry.activation.probability < 0 ||
          entry.activation.probability > 100) {
        throw ArgumentError.value(
          entry.activation.probability,
          'entries.activation.probability',
          'Worldbook entry probability must be between 0 and 100.',
        );
      }
      final entryScanDepth = entry.recursion.entryScanDepth;
      if (entryScanDepth != null && entryScanDepth < 0) {
        throw ArgumentError.value(
          entryScanDepth,
          'entries.recursion.entryScanDepth',
          'Worldbook entry scan depth must be non-negative.',
        );
      }
    }
  }
}

final class WorldbookOverviewBasic {
  const WorldbookOverviewBasic({
    required this.name,
    required this.description,
    required this.tags,
  });

  final String name;
  final String description;
  final List<String> tags;
}

final class WorldbookOverviewMedia {
  const WorldbookOverviewMedia({
    this.avatarUrl,
    this.coverUrl,
    this.illustrationUrl,
    this.backgroundUrl,
    this.coverCharacterId,
    this.coverAsBackground = false,
  });

  final String? avatarUrl;
  final String? coverUrl;
  final String? illustrationUrl;
  final String? backgroundUrl;

  /// Character whose saved cover this book follows, or null for a custom cover.
  ///
  /// Worldbooks author a single cover; the remaining character-style slots stay
  /// in the shape only so published manifests written before this field existed
  /// still round-trip.
  final String? coverCharacterId;

  /// Whether the cover doubles as the detail page background.
  final bool coverAsBackground;
}

final class WorldbookOverviewScan {
  const WorldbookOverviewScan({
    required this.depth,
    required this.tokenBudget,
    required this.recursiveScanning,
    required this.maxRecursionDepth,
    required this.allowEntryCascade,
  });

  final int depth;
  final int? tokenBudget;
  final bool recursiveScanning;
  final int? maxRecursionDepth;
  final bool? allowEntryCascade;
}

final class WorldbookOverviewRelation {
  const WorldbookOverviewRelation({
    required this.isExclusive,
    required this.linkedCharacterName,
    required this.linkedCharacterAvatar,
  });

  final bool isExclusive;
  final String? linkedCharacterName;
  final String? linkedCharacterAvatar;
}

final class WorldbookOverviewEntry {
  const WorldbookOverviewEntry({
    required this.id,
    required this.uid,
    required this.comment,
    required this.content,
    required this.enabled,
    required this.trigger,
    required this.placement,
    required this.activation,
    required this.matching,
    required this.timing,
    required this.group,
    required this.recursion,
    required this.characterFilter,
    this.legacyId,
    this.eligibility,
    this.unitProjections = const [],
    this.automationId = '',
    this.addMemo = false,
    this.vectorized,
    this.displayIndex = 0,
    this.isFavorite = false,
    this.extensions = const <String, dynamic>{},
  });

  final String id;
  final String uid;
  final String comment;
  final String content;
  final bool enabled;
  final WorldbookOverviewEntryTrigger trigger;
  final WorldbookOverviewEntryPlacement placement;
  final WorldbookOverviewEntryActivation activation;
  final WorldbookOverviewEntryMatching matching;
  final WorldbookOverviewEntryTiming timing;
  final WorldbookOverviewEntryGroup group;
  final WorldbookOverviewEntryRecursion recursion;
  final String characterFilter;
  final int? legacyId;
  final LoreEligibility? eligibility;
  final List<PromptUnitIdentity> unitProjections;
  final String automationId;
  final bool addMemo;
  final Object? vectorized;
  final int displayIndex;
  final bool isFavorite;
  final Map<String, dynamic> extensions;
}

final class WorldbookOverviewEntryTrigger {
  const WorldbookOverviewEntryTrigger({
    required this.keys,
    required this.secondaryKeys,
  });

  final List<String> keys;
  final List<String> secondaryKeys;
}

final class WorldbookOverviewEntryPlacement {
  const WorldbookOverviewEntryPlacement({
    required this.position,
    required this.role,
    required this.order,
    required this.depth,
    required this.insertionOrder,
    this.budgetPriority = 0,
    this.outletName = '',
  });

  final String position;
  final int role;
  final int order;
  final int depth;
  final int insertionOrder;
  final int budgetPriority;
  final String outletName;
}

final class WorldbookOverviewEntryActivation {
  const WorldbookOverviewEntryActivation({
    required this.probability,
    required this.useProbability,
    required this.selectiveLogic,
    required this.constant,
    required this.selective,
  });

  final int probability;
  final bool useProbability;
  final int selectiveLogic;
  final bool constant;
  final bool selective;
}

final class WorldbookOverviewEntryMatching {
  const WorldbookOverviewEntryMatching({
    required this.caseSensitive,
    required this.matchWholeWords,
  });

  final bool caseSensitive;
  final bool matchWholeWords;
}

final class WorldbookOverviewEntryTiming {
  const WorldbookOverviewEntryTiming({
    required this.sticky,
    required this.cooldown,
    required this.delay,
  });

  final int sticky;
  final int cooldown;
  final int delay;
}

final class WorldbookOverviewEntryGroup {
  const WorldbookOverviewEntryGroup({
    required this.name,
    required this.weight,
    required this.override,
    required this.useGroup,
    required this.useGroupScoring,
  });

  final String name;
  final int weight;
  final int override;
  final bool useGroup;
  final bool useGroupScoring;
}

final class WorldbookOverviewEntryRecursion {
  const WorldbookOverviewEntryRecursion({
    required this.preventRecursion,
    required this.excludeRecursion,
    required this.delayUntilRecursion,
    required this.entryScanDepth,
  });

  final bool preventRecursion;
  final bool excludeRecursion;
  final bool delayUntilRecursion;
  final int? entryScanDepth;
}

final class Live2dAssetOverviewProjection extends AssetOverviewProjection {
  Live2dAssetOverviewProjection({
    required this.basic,
    required this.runtime,
    required this.layout,
    required this.aliases,
    required this.relation,
    required this.media,
  });

  final Live2dOverviewBasic basic;
  final Live2dOverviewRuntime runtime;
  final Live2dOverviewLayout layout;
  final Live2dOverviewAliases aliases;
  final Live2dOverviewRelation relation;
  final Live2dOverviewMedia media;
}

final class Live2dOverviewBasic {
  const Live2dOverviewBasic({
    required this.name,
    required this.summary,
    required this.description,
    required this.tags,
  });

  final String name;
  final String summary;
  final String description;
  final List<String> tags;
}

final class Live2dOverviewRuntime {
  const Live2dOverviewRuntime({required this.modelJsonPath});

  final String modelJsonPath;
}

final class Live2dOverviewLayout {
  const Live2dOverviewLayout({
    required this.x,
    required this.y,
    required this.centerX,
    required this.centerY,
    required this.scale,
    this.width,
    this.height,
  });

  final double x;
  final double y;
  final double centerX;
  final double centerY;
  final double scale;
  final double? width;
  final double? height;
}

final class Live2dOverviewAliases {
  Live2dOverviewAliases({
    required this.motions,
    required this.expressions,
    required this.startupMotionAlias,
    required this.startupExpressionAlias,
    required this.idleMotionAlias,
  }) {
    final motionAliases = _validateAliasTable(
      pairs: motions,
      tableName: 'motions',
    );
    final expressionAliases = _validateAliasTable(
      pairs: expressions,
      tableName: 'expressions',
    );
    if (startupMotionAlias.isNotEmpty &&
        !motionAliases.contains(startupMotionAlias)) {
      throw ArgumentError.value(
        startupMotionAlias,
        'startupMotionAlias',
        'Live2D startup motion alias must exist in motions.',
      );
    }
    if (idleMotionAlias.isNotEmpty &&
        !motionAliases.contains(idleMotionAlias)) {
      throw ArgumentError.value(
        idleMotionAlias,
        'idleMotionAlias',
        'Live2D idle motion alias must exist in motions.',
      );
    }
    if (startupExpressionAlias.isNotEmpty &&
        !expressionAliases.contains(startupExpressionAlias)) {
      throw ArgumentError.value(
        startupExpressionAlias,
        'startupExpressionAlias',
        'Live2D startup expression alias must exist in expressions.',
      );
    }
  }

  final List<Live2dOverviewAliasPair> motions;
  final List<Live2dOverviewAliasPair> expressions;
  final String startupMotionAlias;
  final String startupExpressionAlias;
  final String idleMotionAlias;

  static Set<String> _validateAliasTable({
    required List<Live2dOverviewAliasPair> pairs,
    required String tableName,
  }) {
    final aliases = <String>{};
    for (final pair in pairs) {
      final alias = pair.alias.trim();
      if (alias.isEmpty) {
        throw ArgumentError.value(
          pair.alias,
          '$tableName.alias',
          'Live2D $tableName alias must be non-empty.',
        );
      }
      if (pair.target.trim().isEmpty) {
        throw ArgumentError.value(
          pair.target,
          '$tableName.target',
          'Live2D $tableName target must be non-empty.',
        );
      }
      if (!aliases.add(alias)) {
        throw ArgumentError.value(
          pair.alias,
          '$tableName.alias',
          'Live2D $tableName alias must be unique.',
        );
      }
    }
    return aliases;
  }
}

final class Live2dOverviewAliasPair {
  const Live2dOverviewAliasPair({required this.alias, required this.target});

  final String alias;
  final String target;
}

final class Live2dOverviewRelation {
  const Live2dOverviewRelation({
    required this.linkedCharacterName,
    required this.linkedCharacterAvatar,
  });

  final String? linkedCharacterName;
  final String? linkedCharacterAvatar;
}

final class Live2dOverviewMedia {
  const Live2dOverviewMedia({required this.coverUrl, required this.avatarUrl});

  final String? coverUrl;
  final String? avatarUrl;
}
