/// Canonical worldbook assets and their authored entries.
library;

import 'instant_storage.dart';
import 'lore_access.dart';
import 'prompt_json.dart';
import 'asset_json.dart';
import 'world_book_models.dart'
    show parseWorldInfoEntryUid, WorldInfoEntryModel;
import 'world_info_position.dart';

class Worldbook {
  factory Worldbook.fromJson(
    Map<String, dynamic> json, {
    required String id,
    required String ownerUserId,
    required DateTime createdAt,
    required DateTime updatedAt,
    required String Function(String uid) entryId,
  }) {
    final entries = <WorldbookEntry>[];
    final rawEntries = json['entries'];
    if (rawEntries != null) {
      if (rawEntries is! List) {
        throw const FormatException(
          'Canonical worldbook entries must be a list.',
        );
      }
      for (final raw in rawEntries) {
        if (raw is! Map) {
          throw const FormatException(
            'Canonical worldbook entry must be an object.',
          );
        }
        final data = Map<String, dynamic>.from(raw);
        final uid = parseWorldInfoEntryUid(data['uid']);
        if (uid == null) {
          throw const FormatException('Worldbook entry is missing uid.');
        }
        entries.add(
          WorldbookEntry.fromJson(
            data,
            id: entryId(uid),
            worldbookId: id,
            createdAt: createdAt,
            updatedAt: updatedAt,
            insertionOrder: entries.length,
          ),
        );
      }
    }
    return Worldbook(
      id: id,
      ownerUserId: ownerUserId,
      name: assetString(json, 'name'),
      description: assetString(json, 'description'),
      scanDepth: assetInt(json, 'scan_depth', 4),
      tokenBudget: json['token_budget'] as int?,
      recursiveScanning: assetBool(json, 'recursive_scanning'),
      maxRecursionDepth: assetInt(json, 'max_recursion_depth', 3),
      allowEntryCascade: assetBool(json, 'allow_entry_cascade', true),
      tags: assetStrings(json, 'tags'),
      creatorNotes: assetString(json, 'creator_notes'),
      extensions: assetMap(json, 'extensions'),
      isSystem: assetBool(json, 'is_system'),
      visibilityScope: assetString(json, 'visibility_scope', 'private'),
      createdAt: assetInstant(json, 'created_at', createdAt),
      updatedAt: assetInstant(json, 'updated_at', updatedAt),
      entries: entries,
    );
  }

  const Worldbook({
    required this.id,
    required this.ownerUserId,
    required this.name,
    required this.description,
    required this.scanDepth,
    required this.tokenBudget,
    required this.recursiveScanning,
    required this.maxRecursionDepth,
    required this.allowEntryCascade,
    required this.tags,
    required this.creatorNotes,
    required this.extensions,
    required this.isSystem,
    required this.visibilityScope,
    required this.createdAt,
    required this.updatedAt,
    this.syncState = 'synced',
    this.localUpdatedAt,
    this.entries = const <WorldbookEntry>[],
  });

  final String id;
  final String ownerUserId;
  final String name;
  final String description;
  final int scanDepth;
  final int? tokenBudget;
  final bool recursiveScanning;
  final int maxRecursionDepth;
  final bool allowEntryCascade;
  final List<String> tags;
  final String creatorNotes;
  final Map<String, dynamic> extensions;
  final bool isSystem;
  final String visibilityScope;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncState;
  final DateTime? localUpdatedAt;
  final List<WorldbookEntry> entries;

  Worldbook copyWith({
    String? id,
    String? ownerUserId,
    String? name,
    String? description,
    int? scanDepth,
    int? tokenBudget,
    bool? recursiveScanning,
    int? maxRecursionDepth,
    bool? allowEntryCascade,
    List<String>? tags,
    String? creatorNotes,
    Map<String, dynamic>? extensions,
    bool? isSystem,
    String? visibilityScope,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? syncState,
    DateTime? localUpdatedAt,
    List<WorldbookEntry>? entries,
  }) {
    return Worldbook(
      id: id ?? this.id,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      name: name ?? this.name,
      description: description ?? this.description,
      scanDepth: scanDepth ?? this.scanDepth,
      tokenBudget: tokenBudget ?? this.tokenBudget,
      recursiveScanning: recursiveScanning ?? this.recursiveScanning,
      maxRecursionDepth: maxRecursionDepth ?? this.maxRecursionDepth,
      allowEntryCascade: allowEntryCascade ?? this.allowEntryCascade,
      tags: tags ?? this.tags,
      creatorNotes: creatorNotes ?? this.creatorNotes,
      extensions: extensions ?? this.extensions,
      isSystem: isSystem ?? this.isSystem,
      visibilityScope: visibilityScope ?? this.visibilityScope,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
      localUpdatedAt: localUpdatedAt ?? this.localUpdatedAt,
      entries: entries ?? this.entries,
    );
  }

  Map<String, dynamic> toJson({bool includeEntries = true}) {
    return <String, dynamic>{
      'id': id,
      'owner_user_id': ownerUserId,
      'name': name,
      'description': description,
      'scan_depth': scanDepth,
      'token_budget': tokenBudget,
      'recursive_scanning': recursiveScanning,
      'max_recursion_depth': maxRecursionDepth,
      'allow_entry_cascade': allowEntryCascade,
      'tags': tags,
      'creator_notes': creatorNotes,
      'extensions': extensions,
      'is_system': isSystem,
      'visibility_scope': visibilityScope,
      'created_at': instantToStorageString(createdAt),
      'updated_at': instantToStorageString(updatedAt),
      if (includeEntries)
        'entries': entries.map((item) => item.toJson()).toList(),
    };
  }
}

class WorldbookEntry {
  factory WorldbookEntry.fromJson(
    Map<String, dynamic> json, {
    required String id,
    required String worldbookId,
    required DateTime createdAt,
    required DateTime updatedAt,
    String? entryUid,
    int insertionOrder = 0,
  }) {
    // Storage supplies its own identity, including historical empty UIDs.
    // Canonical files must carry a nonempty UID in their content.
    final uid = entryUid ?? parseWorldInfoEntryUid(json['uid']);
    if (uid == null) {
      throw const FormatException('Worldbook entry is missing uid.');
    }
    final extensions = <String, dynamic>{...assetMap(json, 'extensions')};
    final extra = <String, dynamic>{
      ...?(extensions['st_extra'] as Map?)?.cast<String, dynamic>(),
    };
    final rawVectorized = json['vectorized'];
    if (rawVectorized != null &&
        rawVectorized is! String &&
        rawVectorized is! bool) {
      throw const FormatException('Invalid canonical vectorized value.');
    }
    if (rawVectorized is bool) {
      extra.putIfAbsent('vectorized', () => rawVectorized);
    }
    if (json['id'] is num) {
      extra['id'] = WorldInfoEntryModel.fromJson({
        'uid': uid,
        'id': json['id'],
      }).id;
    }
    if (json.containsKey('outlet_name')) {
      extra['outlet_name'] = assetString(json, 'outlet_name');
    }
    if (extra.isNotEmpty) extensions['st_extra'] = extra;
    final fields = <String, dynamic>{...extra, ...json};
    return WorldbookEntry(
      id: id,
      worldbookId: worldbookId,
      entryUid: uid,
      comment: assetString(json, 'comment'),
      content: assetString(json, 'content'),
      keys: assetStrings(json, 'keys'),
      secondaryKeys: assetStrings(json, 'secondary_keys'),
      enabled: assetBool(json, 'enabled', true),
      position: canonicalWorldInfoPosition(json['position']),
      role: assetInt(json, 'role'),
      entryOrder: assetInt(json, 'order'),
      depth: assetInt(json, 'depth'),
      probability: assetInt(json, 'probability', 100),
      useProbability: assetBool(json, 'use_probability', true),
      sticky: assetInt(json, 'sticky'),
      cooldown: assetInt(json, 'cooldown'),
      delay: assetInt(json, 'delay'),
      selectiveLogic: assetInt(fields, 'selective_logic'),
      caseSensitive: assetBool(fields, 'case_sensitive'),
      matchWholeWords: assetBool(fields, 'match_whole_words'),
      constant: assetBool(fields, 'constant'),
      selective: assetBool(fields, 'selective'),
      groupName: assetString(fields, 'group'),
      groupWeight: assetInt(fields, 'group_weight'),
      groupOverride: assetInt(fields, 'group_override'),
      useGroup: assetBool(fields, 'use_group'),
      useGroupScoring: assetBool(fields, 'use_group_scoring'),
      preventRecursion: assetBool(fields, 'prevent_recursion'),
      excludeRecursion: assetBool(fields, 'exclude_recursion'),
      delayUntilRecursion: assetBool(fields, 'delay_until_recursion'),
      automationId: assetString(fields, 'automation_id'),
      addMemo: assetBool(fields, 'add_memo'),
      characterFilter: assetMap(json, 'character_filter'),
      entryScanDepth: fields['scan_depth'] as int?,
      insertionOrder: assetInt(json, 'insertion_order', insertionOrder),
      budgetPriority: assetInt(json, 'budget_priority'),
      eligibility: json.containsKey('eligibility')
          ? LoreEligibility.fromJson(json['eligibility'])
          : null,
      unitProjections: parseUnitIdentities(json['unit_projections']),
      vectorizedValue: rawVectorized?.toString(),
      displayIndex: assetInt(json, 'display_index'),
      isFavorite: assetBool(json, 'is_favorite'),
      extensions: extensions,
      createdAt: assetInstant(json, 'created_at', createdAt),
      updatedAt: assetInstant(json, 'updated_at', updatedAt),
    );
  }

  const WorldbookEntry({
    required this.id,
    required this.worldbookId,
    required this.entryUid,
    required this.comment,
    required this.content,
    required this.keys,
    required this.secondaryKeys,
    required this.enabled,
    required this.position,
    required this.role,
    required this.entryOrder,
    required this.depth,
    required this.probability,
    required this.useProbability,
    required this.sticky,
    required this.cooldown,
    required this.delay,
    required this.selectiveLogic,
    required this.caseSensitive,
    required this.matchWholeWords,
    required this.constant,
    required this.selective,
    required this.groupName,
    required this.groupWeight,
    required this.groupOverride,
    required this.useGroup,
    required this.useGroupScoring,
    required this.preventRecursion,
    required this.excludeRecursion,
    required this.delayUntilRecursion,
    required this.automationId,
    required this.addMemo,
    required this.characterFilter,
    required this.entryScanDepth,
    required this.insertionOrder,
    this.budgetPriority = 0,
    this.eligibility,
    this.unitProjections = const [],
    required this.vectorizedValue,
    required this.displayIndex,
    required this.isFavorite,
    required this.extensions,
    required this.createdAt,
    required this.updatedAt,
    this.syncState = 'synced',
    this.localUpdatedAt,
  });

  final String id;
  final String worldbookId;
  final String entryUid;
  final String comment;
  final String content;
  final List<String> keys;
  final List<String> secondaryKeys;
  final bool enabled;
  final String position;
  final int role;
  final int entryOrder;
  final int depth;
  final int probability;
  final bool useProbability;
  final int sticky;
  final int cooldown;
  final int delay;
  final int selectiveLogic;
  final bool caseSensitive;
  final bool matchWholeWords;
  final bool constant;
  final bool selective;
  final String groupName;
  final int groupWeight;
  final int groupOverride;
  final bool useGroup;
  final bool useGroupScoring;
  final bool preventRecursion;
  final bool excludeRecursion;
  final bool delayUntilRecursion;
  final String automationId;
  final bool addMemo;
  final Map<String, dynamic> characterFilter;
  final int? entryScanDepth;
  final int insertionOrder;
  final int budgetPriority;
  final LoreEligibility? eligibility;
  final List<PromptUnitIdentity> unitProjections;
  final String? vectorizedValue;
  final int displayIndex;
  final bool isFavorite;
  final Map<String, dynamic> extensions;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncState;
  final DateTime? localUpdatedAt;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'worldbook_id': worldbookId,
      'uid': entryUid,
      'comment': comment,
      'content': content,
      'keys': keys,
      'secondary_keys': secondaryKeys,
      'enabled': enabled,
      'position': position,
      'role': role,
      'order': entryOrder,
      'depth': depth,
      'probability': probability,
      'use_probability': useProbability,
      'sticky': sticky,
      'cooldown': cooldown,
      'delay': delay,
      'selective_logic': selectiveLogic,
      'case_sensitive': caseSensitive,
      'match_whole_words': matchWholeWords,
      'constant': constant,
      'selective': selective,
      'group': groupName,
      'group_weight': groupWeight,
      'group_override': groupOverride,
      'use_group': useGroup,
      'use_group_scoring': useGroupScoring,
      'prevent_recursion': preventRecursion,
      'exclude_recursion': excludeRecursion,
      'delay_until_recursion': delayUntilRecursion,
      'automation_id': automationId,
      'add_memo': addMemo,
      'character_filter': characterFilter,
      'scan_depth': entryScanDepth,
      'insertion_order': insertionOrder,
      if (budgetPriority != 0) 'budget_priority': budgetPriority,
      if (eligibility != null) 'eligibility': eligibility!.toJson(),
      if (unitProjections.isNotEmpty)
        'unit_projections': unitProjections
            .map((item) => item.toJson())
            .toList(),
      'vectorized': vectorizedValue,
      'display_index': displayIndex,
      'is_favorite': isFavorite,
      'extensions': extensions,
    };
  }
}

/// Snapshot equality across package import and storage ID remapping.
/// This is a stale-content check, not an authorization signature.
String worldbookContentDigest(Worldbook book) {
  final entries =
      book.entries.map((entry) {
          final extensions = {...entry.extensions};
          final extra = extensions.remove('st_extra');
          final output = extensions['outputPolicy'];
          final rawOutlet =
              (output is Map ? output['outlet'] : null) ??
              (extra is Map ? extra['outlet_name'] : null) ??
              extensions['outletName'];
          final normalizedOutlet = (rawOutlet ?? '').toString().trim();
          final outlet = normalizedOutlet.isEmpty ? null : normalizedOutlet;
          return <String, dynamic>{
              ...entry.toJson(),
              'extensions': extensions,
              'outlet_name': outlet,
            }
            ..remove('id')
            ..remove('worldbook_id');
        }).toList()
        ..sort((a, b) => (a['uid'] as String).compareTo(b['uid'] as String));
  return promptDigest({
    'name': book.name,
    'description': book.description,
    'scan_depth': book.scanDepth,
    'token_budget': book.tokenBudget,
    'recursive_scanning': book.recursiveScanning,
    'max_recursion_depth': book.maxRecursionDepth,
    'allow_entry_cascade': book.allowEntryCascade,
    'entries': entries,
  });
}
