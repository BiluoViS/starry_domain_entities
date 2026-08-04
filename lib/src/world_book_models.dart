// Data models for World Book with full entry support.
// This file contains models for creating and editing world books with all fields.

/// Position conversion utilities
int positionStringToNumber(String? pos) {
  switch (pos) {
    case 'after_char':
      return 1;
    case 'before_example':
      return 2;
    case 'after_example':
      return 3;
    default:
      return 0; // before_char
  }
}

String positionNumberToString(int pos) {
  switch (pos) {
    case 1:
      return 'after_char';
    case 2:
      return 'before_example';
    case 3:
      return 'after_example';
    default:
      return 'before_char';
  }
}

const Object _vectorizedNoChange = Object();

// Sentinel that lets copyWith distinguish "leave unchanged" from an explicit
// null for nullable fields that would otherwise collapse under `?? this`.
const Object _worldInfoFieldNoChange = Object();

int _coerceGroupOverride(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is bool) return value ? 100 : 0;
  return 0;
}

int? _coerceIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  final text = value.toString().trim();
  if (text.isEmpty) return null;
  return int.tryParse(text);
}

Object? _preserveVectorizedValue(dynamic value) {
  if (value == null) return null;
  if (value is bool || value is String) {
    if (value is String && value.trim().isEmpty) return null;
    return value;
  }
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

Map<String, dynamic>? _coerceJsonMap(Object? value) {
  if (value is! Map) return null;
  return Map<String, dynamic>.from(value);
}

/// World Info Entry model with all fields
class WorldInfoEntryModel {
  WorldInfoEntryModel({
    required this.uid,
    this.id,
    this.comment = '',
    this.content = '',
    this.keys = const [],
    this.secondaryKeys = const [],
    this.enabled = true,
    this.position = 0,
    this.role = 0,
    this.order = 0,
    this.depth = 0,
    this.probability = 100,
    this.useProbability = true,
    this.sticky = 0,
    this.cooldown = 0,
    this.delay = 0,
    this.selectiveLogic = 0,
    this.caseSensitive = false,
    this.matchWholeWords = false,
    this.constant = false,
    this.selective = false,
    this.group = '',
    this.groupWeight = 0,
    this.groupOverride = 0,
    this.useGroup = false,
    this.useGroupScoring = false,
    this.preventRecursion = false,
    this.excludeRecursion = false,
    this.delayUntilRecursion = false,
    this.automationId = '',
    this.addMemo = false,
    this.characterFilter,
    this.scanDepth,
    this.insertionOrder = 0,
    this.vectorized,
    this.displayIndex = 0,
    this.isFavorite = false,
  });

  factory WorldInfoEntryModel.fromJson(Map<String, dynamic> json) {
    // Extract from extensions.st_extra if present
    final extensions = _coerceJsonMap(json['extensions']);
    final stExtra = _coerceJsonMap(extensions?['st_extra']);

    // Position conversion
    final positionRaw = json['position'];
    final positionStr = positionRaw is String ? positionRaw : null;
    final positionNum = positionStr != null
        ? positionStringToNumber(positionStr)
        : (_coerceIntOrNull(positionRaw) ?? 0);

    return WorldInfoEntryModel(
      id: json['id'] as int?,
      uid: json['uid'] as int? ?? DateTime.now().microsecondsSinceEpoch,
      comment: json['comment'] as String? ?? '',
      content: json['content'] as String? ?? '',
      keys: (json['keys'] as List?)?.map((e) => e.toString()).toList() ?? [],
      secondaryKeys:
          (json['secondary_keys'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      enabled: json['enabled'] as bool? ?? true,
      position: positionNum,
      role: json['role'] as int? ?? 0,
      order: json['order'] as int? ?? 0,
      depth: json['depth'] as int? ?? 0,
      probability: json['probability'] as int? ?? 100,
      useProbability: json['use_probability'] as bool? ?? true,
      sticky: json['sticky'] as int? ?? 0,
      cooldown: json['cooldown'] as int? ?? 0,
      delay: json['delay'] as int? ?? 0,
      selectiveLogic:
          json['selective_logic'] as int? ??
          stExtra?['selective_logic'] as int? ??
          0,
      caseSensitive:
          json['case_sensitive'] as bool? ??
          stExtra?['case_sensitive'] as bool? ??
          false,
      matchWholeWords:
          json['match_whole_words'] as bool? ??
          stExtra?['match_whole_words'] as bool? ??
          false,
      constant:
          json['constant'] as bool? ?? stExtra?['constant'] as bool? ?? false,
      selective:
          json['selective'] as bool? ?? stExtra?['selective'] as bool? ?? false,
      group: json['group'] as String? ?? stExtra?['group'] as String? ?? '',
      groupWeight:
          json['group_weight'] as int? ?? stExtra?['group_weight'] as int? ?? 0,
      groupOverride: json.containsKey('group_override')
          ? _coerceGroupOverride(json['group_override'])
          : _coerceGroupOverride(stExtra?['group_override']),
      useGroup:
          json['use_group'] as bool? ?? stExtra?['use_group'] as bool? ?? false,
      useGroupScoring:
          json['use_group_scoring'] as bool? ??
          stExtra?['use_group_scoring'] as bool? ??
          false,
      preventRecursion:
          json['prevent_recursion'] as bool? ??
          stExtra?['prevent_recursion'] as bool? ??
          false,
      excludeRecursion:
          json['exclude_recursion'] as bool? ??
          stExtra?['exclude_recursion'] as bool? ??
          false,
      delayUntilRecursion:
          json['delay_until_recursion'] as bool? ??
          stExtra?['delay_until_recursion'] as bool? ??
          false,
      automationId:
          json['automation_id'] as String? ??
          stExtra?['automation_id'] as String? ??
          '',
      addMemo:
          json['add_memo'] as bool? ?? stExtra?['add_memo'] as bool? ?? false,
      characterFilter: (json['character_filter'] as Map?)
          ?.cast<String, dynamic>(),
      scanDepth: json['scan_depth'] as int? ?? stExtra?['scan_depth'] as int?,
      insertionOrder: json['insertion_order'] as int? ?? 0,
      vectorized: _preserveVectorizedValue(json['vectorized']),
      displayIndex: json['display_index'] as int? ?? 0,
      isFavorite: json['is_favorite'] as bool? ?? false,
    );
  }

  int? id;
  final int uid;
  String comment;
  String content;
  List<String> keys;
  List<String> secondaryKeys;
  bool enabled;
  int
  position; // 0=before_char, 1=after_char, 2=before_example, 3=after_example
  int role; // 0=System, 1=User, 2=Assistant
  int order;
  int depth;
  int probability; // 0-100
  bool useProbability;
  int sticky;
  int cooldown;
  int delay;
  int selectiveLogic; // 0=AND, 1=NOT, 2=OR
  bool caseSensitive;
  bool matchWholeWords;
  bool constant;
  bool selective;
  String group;
  int groupWeight;
  int groupOverride;
  bool useGroup;
  bool useGroupScoring;
  bool preventRecursion;
  bool excludeRecursion;
  bool delayUntilRecursion;
  String automationId;
  bool addMemo;
  Map<String, dynamic>? characterFilter;
  int? scanDepth;
  int insertionOrder;
  Object? vectorized;
  int displayIndex;
  bool isFavorite;

  Map<String, dynamic> toJson() {
    // Pack advanced fields into extensions.st_extra
    final stExtra = <String, dynamic>{
      if (selectiveLogic != 0) 'selective_logic': selectiveLogic,
      if (caseSensitive) 'case_sensitive': caseSensitive,
      if (matchWholeWords) 'match_whole_words': matchWholeWords,
      if (constant) 'constant': constant,
      if (selective) 'selective': selective,
      if (group.isNotEmpty) 'group': group,
      if (groupWeight != 0) 'group_weight': groupWeight,
      if (groupOverride != 0) 'group_override': groupOverride,
      if (useGroup) 'use_group': useGroup,
      if (useGroupScoring) 'use_group_scoring': useGroupScoring,
      if (preventRecursion) 'prevent_recursion': preventRecursion,
      if (excludeRecursion) 'exclude_recursion': excludeRecursion,
      if (delayUntilRecursion) 'delay_until_recursion': delayUntilRecursion,
      if (automationId.isNotEmpty) 'automation_id': automationId,
      if (addMemo) 'add_memo': addMemo,
      if (scanDepth != null) 'scan_depth': scanDepth,
    };

    return {
      if (id != null) 'id': id,
      'uid': uid,
      'comment': comment,
      'content': content,
      'keys': keys,
      'secondary_keys': secondaryKeys,
      'enabled': enabled,
      'position': positionNumberToString(position),
      'role': role,
      'order': order,
      'depth': depth,
      'probability': probability,
      'use_probability': useProbability,
      'sticky': sticky,
      'cooldown': cooldown,
      'delay': delay,
      'insertion_order': insertionOrder,
      if (vectorized != null) 'vectorized': vectorized,
      if (characterFilter != null && characterFilter!.isNotEmpty)
        'character_filter': characterFilter,
      if (displayIndex != 0) 'display_index': displayIndex,
      if (isFavorite) 'is_favorite': isFavorite,
      if (stExtra.isNotEmpty) 'extensions': {'st_extra': stExtra},
    };
  }

  WorldInfoEntryModel copyWith({
    int? id,
    int? uid,
    String? comment,
    String? content,
    List<String>? keys,
    List<String>? secondaryKeys,
    bool? enabled,
    int? position,
    int? role,
    int? order,
    int? depth,
    int? probability,
    bool? useProbability,
    int? sticky,
    int? cooldown,
    int? delay,
    int? selectiveLogic,
    bool? caseSensitive,
    bool? matchWholeWords,
    bool? constant,
    bool? selective,
    String? group,
    int? groupWeight,
    int? groupOverride,
    bool? useGroup,
    bool? useGroupScoring,
    bool? preventRecursion,
    bool? excludeRecursion,
    bool? delayUntilRecursion,
    String? automationId,
    bool? addMemo,
    Object? characterFilter = _worldInfoFieldNoChange,
    Object? scanDepth = _worldInfoFieldNoChange,
    int? insertionOrder,
    Object? vectorized = _vectorizedNoChange,
    int? displayIndex,
    bool? isFavorite,
  }) {
    return WorldInfoEntryModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      comment: comment ?? this.comment,
      content: content ?? this.content,
      keys: keys ?? this.keys,
      secondaryKeys: secondaryKeys ?? this.secondaryKeys,
      enabled: enabled ?? this.enabled,
      position: position ?? this.position,
      role: role ?? this.role,
      order: order ?? this.order,
      depth: depth ?? this.depth,
      probability: probability ?? this.probability,
      useProbability: useProbability ?? this.useProbability,
      sticky: sticky ?? this.sticky,
      cooldown: cooldown ?? this.cooldown,
      delay: delay ?? this.delay,
      selectiveLogic: selectiveLogic ?? this.selectiveLogic,
      caseSensitive: caseSensitive ?? this.caseSensitive,
      matchWholeWords: matchWholeWords ?? this.matchWholeWords,
      constant: constant ?? this.constant,
      selective: selective ?? this.selective,
      group: group ?? this.group,
      groupWeight: groupWeight ?? this.groupWeight,
      groupOverride: groupOverride ?? this.groupOverride,
      useGroup: useGroup ?? this.useGroup,
      useGroupScoring: useGroupScoring ?? this.useGroupScoring,
      preventRecursion: preventRecursion ?? this.preventRecursion,
      excludeRecursion: excludeRecursion ?? this.excludeRecursion,
      delayUntilRecursion: delayUntilRecursion ?? this.delayUntilRecursion,
      automationId: automationId ?? this.automationId,
      addMemo: addMemo ?? this.addMemo,
      characterFilter: identical(characterFilter, _worldInfoFieldNoChange)
          ? this.characterFilter
          : characterFilter as Map<String, dynamic>?,
      scanDepth: identical(scanDepth, _worldInfoFieldNoChange)
          ? this.scanDepth
          : scanDepth as int?,
      insertionOrder: insertionOrder ?? this.insertionOrder,
      vectorized: identical(vectorized, _vectorizedNoChange)
          ? this.vectorized
          : vectorized,
      displayIndex: displayIndex ?? this.displayIndex,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
