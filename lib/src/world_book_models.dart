// Data models for World Book with full entry support.
// This file contains models for creating and editing world books with all fields.

import 'dart:math';
import 'world_info_position.dart';
import 'package:starry_domain_entities/starry_domain_entities.dart'
    show LoreEligibility, PromptUnitIdentity, parseUnitIdentities;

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

/// Reads a boolean that a foreign dialect may have written as a number.
///
/// A plain `as bool?` cast is wrong here, not merely strict: SillyTavern stores
/// `delayUntilRecursion` as `bool | number` (a number carries the recursion
/// level), so a book with "Recursion Level" set arrives with an `int` and the
/// cast throws `type 'int' is not a subtype of type 'bool?'` — taking the whole
/// import down. The sibling recursion flags are read the same way because
/// third-party tools emit the same numeric shape for them.
///
/// Returns `null` for absent or unrecognizable values so callers keep their own
/// default, matching the `??` chains around it. Truthiness follows the dialects
/// this layer already tolerates elsewhere: `0` is false, any other number true.
bool? _coerceBoolOrNull(Object? value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'true':
      case '1':
        return true;
      case 'false':
      case '0':
        return false;
    }
  }
  return null;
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

final Random _uidRandom = Random.secure();

/// Mints a fresh entry identity (RFC 4122 version 4).
///
/// Only ever called for an entry that arrives *without* an identity. An entry
/// that already carries a uid — numeric like `"5"` or symbolic like
/// `"intro-a"` — keeps it verbatim, because the uid is the entry's identity
/// across a round trip: rewriting it would silently re-inject the entry (the
/// host's `"<bookId>:<uid>"` dedupe token would no longer match) and would
/// orphan its database row.
String newWorldInfoEntryUid() {
  final bytes = List<int>.generate(16, (_) => _uidRandom.nextInt(256));
  // Version 4, variant 1 (RFC 4122 §4.4).
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// Reads a JSON entry identity without allocating a new one.
///
/// Whole-valued numbers such as `5` and `5.0` share an identity. Strings are
/// not interpreted as numbers, so `"05"` and `"5.0"` remain distinct.
String? parseWorldInfoEntryUid(Object? value) {
  if (value is double &&
      value.isFinite &&
      value >= -_maxIntMagnitudeAsDouble &&
      value < _maxIntMagnitudeAsDouble &&
      value == value.truncateToDouble()) {
    return value.toInt().toString();
  }
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

/// Removes fields represented by the editor and preserves opaque extra keys.
Map<String, dynamic> _extensionsWithoutStExtra(
  Map<String, dynamic>? extensions,
) {
  if (extensions == null || extensions.isEmpty) {
    return const <String, dynamic>{};
  }
  const modeled = {
    'id',
    'vectorized',
    'outlet_name',
    'selective_logic',
    'case_sensitive',
    'match_whole_words',
    'constant',
    'selective',
    'group',
    'group_weight',
    'group_override',
    'use_group',
    'use_group_scoring',
    'prevent_recursion',
    'exclude_recursion',
    'delay_until_recursion',
    'automation_id',
    'add_memo',
    'scan_depth',
  };
  final rawExtra = _coerceJsonMap(extensions['st_extra']);
  final extra = <String, dynamic>{
    for (final entry
        in rawExtra?.entries ?? const <MapEntry<String, dynamic>>[])
      if (!modeled.contains(entry.key)) entry.key: entry.value,
  };
  return <String, dynamic>{
    for (final entry in extensions.entries)
      if (entry.key != 'st_extra') entry.key: entry.value,
    if (extra.isNotEmpty) 'st_extra': extra,
  };
}

/// Matches a pure decimal integer after trimming: an optional single `-` then
/// one or more ASCII digits.
///
/// Deliberately rejects `+`-prefixed, decimal-point, exponent (`1e3`), hex
/// (`0x1F`), full-width-digit, and empty/blank strings.
final RegExp _pureDecimalInteger = RegExp(r'^-?[0-9]+$');

/// Magnitude at or above which a whole-valued double cannot be a Dart 64-bit
/// signed int. 2^63 is exactly representable as a double, so the bound is exact.
const double _maxIntMagnitudeAsDouble = 9223372036854775808.0;

/// Reads the legacy numeric entry `id` from inbound JSON.
///
/// Returns `null` when the field is absent (an entry carries no legacy numeric
/// id). An `int` passes through unchanged. A whole-valued `double` (a JSON
/// number a serializer wrote as `5.0`) is converted to its integer value so the
/// numeric id is not lost. A string holding a pure decimal integer (trimmed,
/// optional leading `-`) is parsed to its int value, so SillyTavern's
/// `"id": "5"` round-trips as the numeric `5`. The previous hard cast
/// `json['id'] as int?` threw `type 'String' is not a subtype of type 'int?'`
/// on exactly that common payload and took the whole book import down.
///
/// Anything else is rejected loudly with [InvalidWorldInfoIdException]: a
/// fractional or non-finite double (`1.7`, NaN, Infinity), a `bool`, a
/// `List`/`Map`, a string that is not a pure decimal integer, or a value
/// outside Dart's 64-bit int range. This mirrors the `position` reject policy,
/// but is deliberately more lenient on whole-valued doubles: the point of the
/// field is to preserve an external numeric id across a round trip, so `5.0`
/// must resolve to `5` rather than crash. The exception reports the field and
/// the arrived runtime type, never the raw content.
int? _coerceWorldInfoId(Object? value) {
  if (value == null) return null;
  if (value is int) return value;

  if (value is double) {
    if (!value.isFinite || value != value.truncateToDouble()) {
      throw InvalidWorldInfoIdException(
        field: 'id',
        actualType: double,
        reason: 'not a finite whole number',
      );
    }
    if (value.abs() >= _maxIntMagnitudeAsDouble) {
      throw InvalidWorldInfoIdException(
        field: 'id',
        actualType: double,
        reason: 'outside the 64-bit int range',
      );
    }
    return value.toInt();
  }

  if (value is String) {
    final text = value.trim();
    if (!_pureDecimalInteger.hasMatch(text)) {
      throw InvalidWorldInfoIdException(
        field: 'id',
        actualType: String,
        reason: 'not a pure decimal integer',
      );
    }
    final parsed = int.tryParse(text);
    if (parsed == null) {
      // Matches the decimal grammar but exceeds the platform int range.
      throw InvalidWorldInfoIdException(
        field: 'id',
        actualType: String,
        reason: 'outside the 64-bit int range',
      );
    }
    return parsed;
  }

  throw InvalidWorldInfoIdException(
    field: 'id',
    actualType: value.runtimeType,
    reason: 'not an int or decimal-integer string',
  );
}

/// Thrown when a world-info entry's numeric `id` at the JSON boundary cannot be
/// interpreted as an integer identity.
///
/// The accepted shapes are deliberately narrow: an absent value (the entry
/// carries no legacy numeric id), an `int`, a whole-valued `double`, or a
/// string holding a pure decimal integer. Anything else -- a fractional or
/// non-finite double, a `bool`, a `List`/`Map`, a non-numeric string, or a
/// value outside Dart's 64-bit int range -- raises this rather than being
/// coerced to a sentinel. It carries the failing JSON [field] and the runtime
/// [actualType] of what arrived, plus a short value-free [reason], so an
/// importer can locate the offending entry without echoing its content: an
/// entry payload can be large or sensitive, and a crash log must surface *where*
/// and *what shape* failed, not the raw value.
final class InvalidWorldInfoIdException implements Exception {
  InvalidWorldInfoIdException({
    required this.field,
    required this.actualType,
    required this.reason,
  });

  /// The JSON entry field that failed, e.g. `id`.
  final String field;

  /// The runtime type of the value that arrived, for diagnostics.
  final Type actualType;

  /// A short, value-free explanation of why the value was rejected.
  final String reason;

  @override
  String toString() =>
      'InvalidWorldInfoIdException: world info entry field `$field` must be an '
      'int, a whole-number double, or a pure decimal integer string; got '
      '$actualType ($reason).';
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
    this.position = 'before_char',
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
    this.outletName = '',
    this.addMemo = false,
    this.characterFilter,
    this.scanDepth,
    this.insertionOrder = 0,
    this.budgetPriority = 0,
    this.eligibility,
    this.unitProjections = const [],
    this.vectorized,
    this.displayIndex = 0,
    this.isFavorite = false,
    this.extensions = const <String, dynamic>{},
  });

  factory WorldInfoEntryModel.fromJson(Map<String, dynamic> json) {
    // Extract from extensions.st_extra if present
    final extensions = _coerceJsonMap(json['extensions']);
    final stExtra = _coerceJsonMap(extensions?['st_extra']);

    final positionValue = canonicalWorldInfoPosition(json['position']);

    return WorldInfoEntryModel(
      id: _coerceWorldInfoId(json['id']),
      uid: parseWorldInfoEntryUid(json['uid']) ?? newWorldInfoEntryUid(),
      comment: json['comment'] as String? ?? '',
      content: json['content'] as String? ?? '',
      keys: (json['keys'] as List?)?.map((e) => e.toString()).toList() ?? [],
      secondaryKeys:
          (json['secondary_keys'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      enabled: json['enabled'] as bool? ?? true,
      position: positionValue,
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
          _coerceBoolOrNull(json['prevent_recursion']) ??
          _coerceBoolOrNull(stExtra?['prevent_recursion']) ??
          false,
      excludeRecursion:
          _coerceBoolOrNull(json['exclude_recursion']) ??
          _coerceBoolOrNull(stExtra?['exclude_recursion']) ??
          false,
      // A numeric value here is SillyTavern's recursion *level*. It is coerced
      // to the boolean gate; the level itself rides in
      // `extensions.activationPolicy.delayLevel`, written by the inbound
      // translator, so canonical shape stays unchanged (see field-mapping
      // matrix §8.1).
      delayUntilRecursion:
          _coerceBoolOrNull(json['delay_until_recursion']) ??
          _coerceBoolOrNull(stExtra?['delay_until_recursion']) ??
          false,
      automationId:
          json['automation_id'] as String? ??
          stExtra?['automation_id'] as String? ??
          '',
      outletName:
          json['outlet_name'] as String? ??
          stExtra?['outlet_name'] as String? ??
          json['outletName'] as String? ??
          '',
      addMemo:
          json['add_memo'] as bool? ?? stExtra?['add_memo'] as bool? ?? false,
      characterFilter: (json['character_filter'] as Map?)
          ?.cast<String, dynamic>(),
      scanDepth: json['scan_depth'] as int? ?? stExtra?['scan_depth'] as int?,
      insertionOrder: json['insertion_order'] as int? ?? 0,
      budgetPriority: json['budget_priority'] as int? ?? 0,
      eligibility: json.containsKey('eligibility')
          ? LoreEligibility.fromJson(json['eligibility'])
          : null,
      unitProjections: parseUnitIdentities(json['unit_projections']),
      vectorized: _preserveVectorizedValue(json['vectorized']),
      displayIndex: json['display_index'] as int? ?? 0,
      isFavorite: json['is_favorite'] as bool? ?? false,
      extensions: _extensionsWithoutStExtra(extensions),
    );
  }

  /// Legacy numeric row id, superseded by [uid] as the entry's identity.
  ///
  /// Still read and written by [fromJson] / [toJson] so a payload that carries
  /// one survives a round trip, but nothing downstream keys off it. Note the
  /// draft projection ([WorldInfoEntryModel] built from a WorldBookDraft)
  /// parses it out of the draft's String id, so for locally created entries --
  /// whose ids are UUIDs -- it lands as null. Do not treat a non-null value as
  /// available, and do not add a consumer: use [uid].
  ///
  /// Inbound shape ([_coerceWorldInfoId]): absent -> null; `int` -> as-is; a
  /// whole-number `double` -> its int; a pure decimal-integer string (e.g.
  /// SillyTavern's `"id": "5"`) -> parsed to its int; anything else raises
  /// [InvalidWorldInfoIdException] rather than silently coercing. Outbound it is
  /// always written back as a JSON number (see [toJson]), so a string `"5"`
  /// read in is a number `5` written out.
  int? id;

  /// Stable identity of this entry within its book.
  ///
  /// Free-form on purpose: SillyTavern writes small integers (`"0"`, `"23"`),
  /// hand-authored books use slugs (`"intro-a"`), and locally created entries
  /// get a UUID v4. Nothing downstream parses it — the compiler's `entryUid`,
  /// the `"<bookId>:<uid>"` dedupe token and the `entry_uid` TEXT column are all
  /// String — so an imported value is carried through verbatim.
  final String uid;
  String comment;
  String content;
  List<String> keys;
  List<String> secondaryKeys;
  bool enabled;

  /// Canonical position spelling (e.g. `before_char`, `at_depth`, `outlet`).
  ///
  /// Holds one of [kWorldInfoPositions]. The full set matches the prompt
  /// compiler's `WorldInfoPosition` enum so an advanced placement survives
  /// import -> edit -> export without degradation to a baseline position.
  String position;
  int role; // 0=System, 1=User, 2=Assistant
  /// Display/arrangement order within the book. NOT the injection priority:
  /// SillyTavern's `order` maps to [insertionOrder], not here.
  int order;
  int depth;
  int probability; // 0-100
  bool useProbability;
  int sticky;
  int cooldown;
  int delay;
  int selectiveLogic; // 0=AND_ANY, 1=NOT_ALL, 2=NOT_ANY, 3=AND_ALL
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
  String outletName;
  bool addMemo;
  Map<String, dynamic>? characterFilter;
  int? scanDepth;
  int insertionOrder;
  int budgetPriority;
  LoreEligibility? eligibility;
  List<PromptUnitIdentity> unitProjections;
  Object? vectorized;
  int displayIndex;
  bool isFavorite;

  /// Entry-level extensions and unmodeled `st_extra` keys.
  ///
  /// Modeled `st_extra` fields are rebuilt by [toJson] from advanced fields;
  /// unmodeled keys remain in the container.
  /// Everything else — notably the runtime-policy sub-maps
  /// (`budgetPolicy`, `activationPolicy`, `targetingPolicy`, `outputPolicy`) and
  /// policy keys the compiler reads via
  /// `WorldInfoRuntimePolicy.fromEntryExtensions` — must survive the draft layer,
  /// otherwise imported policy data silently disappears before it reaches the
  /// compiler.
  Map<String, dynamic> extensions;

  /// Opaque editor extensions, without fields the typed model already owns.
  /// The durable projection uses this same filter as the inbound editor reader;
  /// external serialization still reconstructs its required advanced fields.
  Map<String, dynamic> get unmodeledExtensions =>
      _extensionsWithoutStExtra(extensions);

  Map<String, dynamic> toJson() {
    // Pack advanced fields into extensions.st_extra
    final stExtra = <String, dynamic>{
      ...?_coerceJsonMap(extensions['st_extra']),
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

    final mergedExtensions = <String, dynamic>{
      ...extensions,
      if (stExtra.isNotEmpty) 'st_extra': stExtra,
    };

    return {
      if (id != null) 'id': id,
      'uid': uid,
      'comment': comment,
      'content': content,
      'keys': keys,
      'secondary_keys': secondaryKeys,
      'enabled': enabled,
      'position': position,
      'role': role,
      'order': order,
      'depth': depth,
      if (outletName.isNotEmpty) 'outlet_name': outletName,
      'probability': probability,
      'use_probability': useProbability,
      'sticky': sticky,
      'cooldown': cooldown,
      'delay': delay,
      'insertion_order': insertionOrder,
      if (budgetPriority != 0) 'budget_priority': budgetPriority,
      if (eligibility != null) 'eligibility': eligibility!.toJson(),
      if (unitProjections.isNotEmpty)
        'unit_projections': unitProjections
            .map((item) => item.toJson())
            .toList(),
      if (vectorized != null) 'vectorized': vectorized,
      if (characterFilter != null && characterFilter!.isNotEmpty)
        'character_filter': characterFilter,
      if (displayIndex != 0) 'display_index': displayIndex,
      if (isFavorite) 'is_favorite': isFavorite,
      if (mergedExtensions.isNotEmpty) 'extensions': mergedExtensions,
    };
  }

  WorldInfoEntryModel copyWith({
    int? id,
    String? uid,
    String? comment,
    String? content,
    List<String>? keys,
    List<String>? secondaryKeys,
    bool? enabled,
    String? position,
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
    String? outletName,
    bool? addMemo,
    Object? characterFilter = _worldInfoFieldNoChange,
    Object? scanDepth = _worldInfoFieldNoChange,
    int? insertionOrder,
    int? budgetPriority,
    Object? eligibility = _worldInfoFieldNoChange,
    List<PromptUnitIdentity>? unitProjections,
    Object? vectorized = _vectorizedNoChange,
    int? displayIndex,
    bool? isFavorite,
    Map<String, dynamic>? extensions,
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
      outletName: outletName ?? this.outletName,
      addMemo: addMemo ?? this.addMemo,
      characterFilter: identical(characterFilter, _worldInfoFieldNoChange)
          ? this.characterFilter
          : characterFilter as Map<String, dynamic>?,
      scanDepth: identical(scanDepth, _worldInfoFieldNoChange)
          ? this.scanDepth
          : scanDepth as int?,
      insertionOrder: insertionOrder ?? this.insertionOrder,
      budgetPriority: budgetPriority ?? this.budgetPriority,
      eligibility: identical(eligibility, _worldInfoFieldNoChange)
          ? this.eligibility
          : eligibility as LoreEligibility?,
      unitProjections:
          unitProjections ??
          (content == null || content == this.content
              ? this.unitProjections
              : const []),
      vectorized: identical(vectorized, _vectorizedNoChange)
          ? this.vectorized
          : vectorized,
      displayIndex: displayIndex ?? this.displayIndex,
      isFavorite: isFavorite ?? this.isFavorite,
      extensions: extensions ?? this.extensions,
    );
  }
}
