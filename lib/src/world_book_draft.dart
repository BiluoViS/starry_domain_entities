import 'dart:convert';

import 'asset_overview_projection.dart';
import 'publishable_asset_models.dart';
import 'character_draft.dart' show DraftField;
import 'world_book_models.dart';

class WorldBookDraft {
  /// Canonical default scan depth for world books, shared by the constructor,
  /// storage JSON decoding and overview projections so every layer agrees.
  static const int defaultScanDepth = 4;

  const WorldBookDraft({
    required this.id,
    required this.name,
    required this.entries,
    required this.createdAt,
    required this.modifiedAt,
    this.description = '',
    this.scanDepth = defaultScanDepth,
    this.tokenBudget,
    this.recursiveScanning = false,
    this.maxRecursionDepth = 3,
    this.allowEntryCascade = true,
    this.tags = const <String>[],
    this.creatorNotes = '',
    this.extensions = const <String, dynamic>{},
    this.lastRevisionId,
    this.deletedAt,
  });

  factory WorldBookDraft.empty({required String id, DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return WorldBookDraft(
      id: id,
      name: '',
      entries: const [],
      createdAt: timestamp,
      modifiedAt: timestamp,
    );
  }

  factory WorldBookDraft.fromStorageJson(Map<String, dynamic> json) {
    final entriesJson = json['entries'] as List<dynamic>? ?? const [];
    return WorldBookDraft(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      scanDepth: json['scanDepth'] as int? ?? defaultScanDepth,
      tokenBudget: json['tokenBudget'] as int?,
      recursiveScanning: json['recursiveScanning'] as bool? ?? false,
      maxRecursionDepth: json['maxRecursionDepth'] as int? ?? 3,
      allowEntryCascade: json['allowEntryCascade'] as bool? ?? true,
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      creatorNotes: json['creatorNotes']?.toString() ?? '',
      extensions:
          (json['extensions'] as Map?)?.cast<String, dynamic>() ??
          const <String, dynamic>{},
      entries: entriesJson
          .map(
            (entry) => WorldInfoEntryModel.fromJson(
              (entry as Map).cast<String, dynamic>(),
            ),
          )
          .toList(),
      createdAt: DateTime.parse(json['createdAt'].toString()),
      modifiedAt: DateTime.parse(json['modifiedAt'].toString()),
      lastRevisionId: json['lastRevisionId']?.toString(),
      deletedAt: json['deletedAt'] == null
          ? null
          : DateTime.parse(json['deletedAt'].toString()),
    );
  }

  /// Builds an editable working copy from a server-side worldbook overview
  /// projection so the published detail page can hydrate a draft for the owner
  /// when no local drift copy exists yet.
  ///
  /// uid bridge: the projection carries [WorldbookOverviewEntry.uid] as an
  /// arbitrary String (numeric like `"30"` or symbolic like `"typed-entry"`),
  /// while the draft's [WorldInfoEntryModel.uid] is an int. Numeric uids reuse
  /// their numeric value; non-numeric uids are assigned a stable synthetic int
  /// and the original String is registered in [_overviewUidMapKey] so
  /// [toOverviewProjection] can regenerate the exact same String — keeping the
  /// widget `ValueKey<String>('worldbook-entry-<uid>')` stable across an edit
  /// round-trip. The map (and the projection relation, which the draft does not
  /// natively field) ride along in [extensions] and survive drift/storage JSON,
  /// but are stripped from [toCanonicalJson] so they never leak onto the wire.
  factory WorldBookDraft.fromProjection(
    WorldbookAssetOverviewProjection projection,
    String assetId, {
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final uidMap = <String, String>{};
    final usedInts = <int>{};

    // First pass: reserve numeric uids so synthetic assignment never collides.
    final resolvedNumeric = <int, int>{};
    for (var i = 0; i < projection.entries.length; i++) {
      final raw = projection.entries[i].uid;
      final parsed = int.tryParse(raw);
      if (parsed != null && parsed.toString() == raw) {
        resolvedNumeric[i] = parsed;
        usedInts.add(parsed);
      }
    }

    final entries = <WorldInfoEntryModel>[];
    for (var i = 0; i < projection.entries.length; i++) {
      final source = projection.entries[i];
      final int intUid;
      if (resolvedNumeric.containsKey(i)) {
        intUid = resolvedNumeric[i]!;
      } else {
        intUid = _assignSyntheticUid(source.uid, usedInts);
        usedInts.add(intUid);
        uidMap[intUid.toString()] = source.uid;
      }
      entries.add(_entryFromProjection(source, intUid));
    }

    final extensions = <String, dynamic>{
      if (uidMap.isNotEmpty) _overviewUidMapKey: uidMap,
      _overviewRelationKey: <String, dynamic>{
        'isExclusive': projection.relation.isExclusive,
        'linkedCharacterName': projection.relation.linkedCharacterName,
        'linkedCharacterAvatar': projection.relation.linkedCharacterAvatar,
      },
    };

    return WorldBookDraft(
      id: assetId,
      name: projection.basic.name,
      description: projection.basic.description,
      scanDepth: projection.scan.depth,
      tokenBudget: projection.scan.tokenBudget,
      recursiveScanning: projection.scan.recursiveScanning,
      maxRecursionDepth: projection.scan.maxRecursionDepth ?? 3,
      allowEntryCascade: projection.scan.allowEntryCascade ?? true,
      tags: List<String>.from(projection.basic.tags),
      extensions: extensions,
      entries: entries,
      createdAt: timestamp,
      modifiedAt: timestamp,
    );
  }

  /// Extension keys reserved for round-tripping overview-projection metadata
  /// the draft model does not natively field. Persisted with the working copy
  /// (storage JSON) but stripped from the canonical publish payload.
  static const String _overviewUidMapKey = '__overviewUidMap';
  static const String _overviewRelationKey = '__overviewRelation';
  static const List<String> _reservedExtensionKeys = <String>[
    _overviewUidMapKey,
    _overviewRelationKey,
  ];

  static int _assignSyntheticUid(String source, Set<int> used) {
    var candidate = source.hashCode & 0x7fffffff;
    if (candidate == 0) {
      candidate = 1;
    }
    while (used.contains(candidate)) {
      candidate = candidate == 0x7fffffff ? 1 : candidate + 1;
    }
    return candidate;
  }

  static WorldInfoEntryModel _entryFromProjection(
    WorldbookOverviewEntry source,
    int intUid,
  ) {
    return WorldInfoEntryModel(
      id: int.tryParse(source.id),
      uid: intUid,
      comment: source.comment,
      content: source.content,
      keys: List<String>.from(source.trigger.keys),
      secondaryKeys: List<String>.from(source.trigger.secondaryKeys),
      enabled: source.enabled,
      position: source.placement.position,
      role: source.placement.role,
      order: source.placement.order,
      depth: source.placement.depth,
      insertionOrder: source.placement.insertionOrder,
      probability: source.activation.probability,
      useProbability: source.activation.useProbability,
      selectiveLogic: source.activation.selectiveLogic,
      constant: source.activation.constant,
      selective: source.activation.selective,
      caseSensitive: source.matching.caseSensitive,
      matchWholeWords: source.matching.matchWholeWords,
      sticky: source.timing.sticky,
      cooldown: source.timing.cooldown,
      delay: source.timing.delay,
      group: source.group.name,
      groupWeight: source.group.weight,
      groupOverride: source.group.override,
      useGroup: source.group.useGroup,
      useGroupScoring: source.group.useGroupScoring,
      preventRecursion: source.recursion.preventRecursion,
      excludeRecursion: source.recursion.excludeRecursion,
      delayUntilRecursion: source.recursion.delayUntilRecursion,
      scanDepth: source.recursion.entryScanDepth,
      characterFilter: _decodeCharacterFilter(source.characterFilter),
    );
  }

  static Map<String, dynamic>? _decodeCharacterFilter(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } on FormatException {
      // Not JSON-encoded; drop the malformed filter rather than crash.
    }
    return null;
  }

  final String id;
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
  final List<WorldInfoEntryModel> entries;
  final DateTime createdAt;
  final DateTime modifiedAt;
  final String? lastRevisionId;
  final DateTime? deletedAt;

  WorldBookDraft copyWith({
    String? id,
    String? name,
    String? description,
    int? scanDepth,
    DraftField<int?>? tokenBudget,
    bool? recursiveScanning,
    int? maxRecursionDepth,
    bool? allowEntryCascade,
    List<String>? tags,
    String? creatorNotes,
    Map<String, dynamic>? extensions,
    List<WorldInfoEntryModel>? entries,
    DateTime? createdAt,
    DateTime? modifiedAt,
    DraftField<String?>? lastRevisionId,
    DraftField<DateTime?>? deletedAt,
  }) {
    return WorldBookDraft(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      scanDepth: scanDepth ?? this.scanDepth,
      tokenBudget: tokenBudget == null ? this.tokenBudget : tokenBudget.value,
      recursiveScanning: recursiveScanning ?? this.recursiveScanning,
      maxRecursionDepth: maxRecursionDepth ?? this.maxRecursionDepth,
      allowEntryCascade: allowEntryCascade ?? this.allowEntryCascade,
      tags: tags ?? this.tags,
      creatorNotes: creatorNotes ?? this.creatorNotes,
      extensions: extensions ?? this.extensions,
      entries: entries ?? this.entries,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      lastRevisionId:
          lastRevisionId == null ? this.lastRevisionId : lastRevisionId.value,
      deletedAt: deletedAt == null ? this.deletedAt : deletedAt.value,
    );
  }

  /// Reverse of [WorldBookDraft.fromProjection]: renders this working copy as a
  /// [WorldbookAssetOverviewProjection] so the unified detail page can display
  /// the freshly-saved worldbook without a server round-trip. Constructing the
  /// projection also re-validates uid uniqueness/non-emptiness, probability and
  /// depth bounds, so no duplicate validation is performed here.
  WorldbookAssetOverviewProjection toOverviewProjection() {
    final uidMap = _overviewUidMap();
    return WorldbookAssetOverviewProjection(
      basic: WorldbookOverviewBasic(
        name: name,
        description: description,
        tags: List<String>.from(tags),
      ),
      scan: WorldbookOverviewScan(
        depth: scanDepth,
        tokenBudget: tokenBudget,
        recursiveScanning: recursiveScanning,
        maxRecursionDepth: maxRecursionDepth,
        allowEntryCascade: allowEntryCascade,
      ),
      relation: _overviewRelation(),
      entries: <WorldbookOverviewEntry>[
        for (final entry in entries) _entryToProjection(entry, uidMap),
      ],
    );
  }

  /// Parses a published worldbook manifest `content` map (the wire shape emitted
  /// by [toCanonicalJson]) back into a [WorldbookAssetOverviewProjection].
  ///
  /// Entry parsing reuses [WorldInfoEntryModel.fromJson] (which already unpacks
  /// `extensions.st_extra` and converts the `position` string<->number) and the
  /// same [_entryToProjection] mapping used by [toOverviewProjection], so the
  /// read path and the draft->projection path share one source of truth and can
  /// never drift. The read path passes an identity uid map, so each entry's uid
  /// is [WorldInfoEntryModel.uid] stringified.
  ///
  /// NOTE: relation metadata (`__overviewRelation`) is a reserved extension key
  /// stripped from the wire by [toCanonicalJson], so it cannot be recovered on
  /// read; relation defaults to empty. This is an intentional limitation of the
  /// published manifest, not a bug.
  static WorldbookAssetOverviewProjection overviewFromContent(
    Map<String, dynamic> content,
  ) {
    final entries = <WorldbookOverviewEntry>[];
    final rawEntries = content['entries'];
    if (rawEntries is List) {
      for (final raw in rawEntries) {
        if (raw is! Map) continue;
        final model = WorldInfoEntryModel.fromJson(raw.cast<String, dynamic>());
        entries.add(_entryToProjection(model, const <String, String>{}));
      }
    }
    return WorldbookAssetOverviewProjection(
      basic: WorldbookOverviewBasic(
        name: content['name'] as String? ?? '',
        description: content['description'] as String? ?? '',
        tags:
            (content['tags'] as List?)?.map((e) => e.toString()).toList() ??
            const <String>[],
      ),
      scan: WorldbookOverviewScan(
        depth: _asIntOrNull(content['scan_depth']) ?? defaultScanDepth,
        tokenBudget: _asIntOrNull(content['token_budget']),
        recursiveScanning: content['recursive_scanning'] as bool? ?? false,
        maxRecursionDepth: _asIntOrNull(content['max_recursion_depth']),
        allowEntryCascade: content['allow_entry_cascade'] as bool?,
      ),
      relation: const WorldbookOverviewRelation(
        isExclusive: false,
        linkedCharacterName: null,
        linkedCharacterAvatar: null,
      ),
      entries: entries,
    );
  }

  static int? _asIntOrNull(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  /// Single source of truth for the worldbook draft -> [PublishedAssetDetail]
  /// editable field mapping. Overlays the draft's editable "drift surface"
  /// (overview/title/summary/description/tags/updatedAt) onto [base] while
  /// preserving base's publish envelope (id/slug/owner/stats/releases/
  /// reviewStatus/...). The 保存 read-after-save arm in asset_detail_page.dart
  /// flows through here so the mapping can never drift.
  PublishedAssetDetail toPublishedAssetDetail({
    required PublishedAssetDetail base,
    DateTime? updatedAt,
  }) {
    return base.copyWith(
      overview: toOverviewProjection(),
      title: name,
      summary: description,
      description: description,
      tags: List<String>.from(tags),
      updatedAt: updatedAt ?? modifiedAt,
    );
  }

  Map<String, String> _overviewUidMap() {
    final raw = extensions[_overviewUidMapKey];
    if (raw is Map) {
      return raw.map(
        (key, value) => MapEntry(key.toString(), value.toString()),
      );
    }
    return const <String, String>{};
  }

  WorldbookOverviewRelation _overviewRelation() {
    final raw = extensions[_overviewRelationKey];
    if (raw is Map) {
      return WorldbookOverviewRelation(
        isExclusive: raw['isExclusive'] as bool? ?? false,
        linkedCharacterName: raw['linkedCharacterName'] as String?,
        linkedCharacterAvatar: raw['linkedCharacterAvatar'] as String?,
      );
    }
    return const WorldbookOverviewRelation(
      isExclusive: false,
      linkedCharacterName: null,
      linkedCharacterAvatar: null,
    );
  }

  static WorldbookOverviewEntry _entryToProjection(
    WorldInfoEntryModel entry,
    Map<String, String> uidMap,
  ) {
    final uidStr = uidMap[entry.uid.toString()] ?? entry.uid.toString();
    return WorldbookOverviewEntry(
      id: uidStr,
      uid: uidStr,
      comment: entry.comment,
      content: entry.content,
      enabled: entry.enabled,
      trigger: WorldbookOverviewEntryTrigger(
        keys: List<String>.from(entry.keys),
        secondaryKeys: List<String>.from(entry.secondaryKeys),
      ),
      placement: WorldbookOverviewEntryPlacement(
        position: entry.position,
        role: entry.role,
        order: entry.order,
        depth: entry.depth,
        insertionOrder: entry.insertionOrder,
      ),
      activation: WorldbookOverviewEntryActivation(
        probability: entry.probability,
        useProbability: entry.useProbability,
        selectiveLogic: entry.selectiveLogic,
        constant: entry.constant,
        selective: entry.selective,
      ),
      matching: WorldbookOverviewEntryMatching(
        caseSensitive: entry.caseSensitive,
        matchWholeWords: entry.matchWholeWords,
      ),
      timing: WorldbookOverviewEntryTiming(
        sticky: entry.sticky,
        cooldown: entry.cooldown,
        delay: entry.delay,
      ),
      group: WorldbookOverviewEntryGroup(
        name: entry.group,
        weight: entry.groupWeight,
        override: entry.groupOverride,
        useGroup: entry.useGroup,
        useGroupScoring: entry.useGroupScoring,
      ),
      recursion: WorldbookOverviewEntryRecursion(
        preventRecursion: entry.preventRecursion,
        excludeRecursion: entry.excludeRecursion,
        delayUntilRecursion: entry.delayUntilRecursion,
        entryScanDepth: entry.scanDepth,
      ),
      characterFilter: _encodeCharacterFilter(entry.characterFilter),
    );
  }

  static String _encodeCharacterFilter(Map<String, dynamic>? filter) {
    if (filter == null || filter.isEmpty) {
      return '';
    }
    return jsonEncode(filter);
  }

  Map<String, dynamic> toStorageJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'scanDepth': scanDepth,
      'tokenBudget': tokenBudget,
      'recursiveScanning': recursiveScanning,
      'maxRecursionDepth': maxRecursionDepth,
      'allowEntryCascade': allowEntryCascade,
      'tags': tags,
      'creatorNotes': creatorNotes,
      'extensions': extensions,
      'entries': entries.map((entry) => entry.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'modifiedAt': modifiedAt.toIso8601String(),
      'lastRevisionId': lastRevisionId,
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toCanonicalJson() {
    final publicExtensions = <String, dynamic>{
      for (final entry in extensions.entries)
        if (!_reservedExtensionKeys.contains(entry.key))
          entry.key: entry.value,
    };
    return {
      'name': name,
      'description': description,
      'scan_depth': scanDepth,
      'token_budget': tokenBudget,
      'recursive_scanning': recursiveScanning,
      'max_recursion_depth': maxRecursionDepth,
      'allow_entry_cascade': allowEntryCascade,
      'tags': tags,
      'creator_notes': creatorNotes,
      'extensions': publicExtensions,
      'entries': entries.map((entry) => entry.toJson()).toList(),
    };
  }

  String toPrettyJson() {
    return const JsonEncoder.withIndent('  ').convert(toCanonicalJson());
  }
}
