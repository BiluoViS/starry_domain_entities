import 'dart:convert';

import 'asset_overview_projection.dart';
import 'instant_storage.dart';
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
    this.author,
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

  /// Reads normalized authored content with host-supplied identity and times.
  factory WorldBookDraft.fromCanonicalJson(
    Map<String, dynamic> json, {
    required String id,
    required DateTime createdAt,
    required DateTime modifiedAt,
  }) {
    final entries = <WorldInfoEntryModel>[];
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
        final entry = Map<String, dynamic>.from(raw);
        if (parseWorldInfoEntryUid(entry['uid']) == null) {
          throw const FormatException('Worldbook entry is missing uid.');
        }
        entries.add(WorldInfoEntryModel.fromJson(entry));
      }
    }
    return WorldBookDraft(
      id: id,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      scanDepth: json['scan_depth'] as int? ?? defaultScanDepth,
      tokenBudget: json['token_budget'] as int?,
      recursiveScanning: json['recursive_scanning'] as bool? ?? false,
      maxRecursionDepth: json['max_recursion_depth'] as int? ?? 3,
      allowEntryCascade: json['allow_entry_cascade'] as bool? ?? true,
      tags: List<String>.from(json['tags'] as List? ?? const []),
      creatorNotes: json['creator_notes'] as String? ?? '',
      extensions: Map<String, dynamic>.from(
        json['extensions'] as Map? ?? const {},
      ),
      entries: entries,
      createdAt: createdAt,
      modifiedAt: modifiedAt,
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
      author: json['author'] == null
          ? null
          : AssetPublicationAuthor.fromJson(
              Map<String, dynamic>.from(json['author'] as Map),
            ),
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
      createdAt: requiredInstantFromStorage(json['createdAt'], 'createdAt'),
      modifiedAt: requiredInstantFromStorage(json['modifiedAt'], 'modifiedAt'),
      lastRevisionId: json['lastRevisionId']?.toString(),
      deletedAt: json['deletedAt'] == null
          ? null
          : requiredInstantFromStorage(json['deletedAt'], 'deletedAt'),
    );
  }

  /// Builds an editable working copy from a server-side worldbook overview
  /// projection so the published detail page can hydrate a draft for the owner
  /// when no local drift copy exists yet.
  ///
  /// [WorldbookOverviewEntry.uid] and [WorldInfoEntryModel.uid] are both
  /// free-form Strings, so the projection uid is adopted verbatim — numeric
  /// (`"30"`) and symbolic (`"typed-entry"`) alike. That keeps the widget
  /// `ValueKey<String>('worldbook-entry-<uid>')` stable across an edit round
  /// trip without a side table. The projection relation (which the draft does
  /// not natively field) still rides along in [extensions] and survives
  /// drift/storage JSON, but is stripped from [toCanonicalJson] so it never
  /// leaks onto the wire.
  /// The caller supplies the local working-copy creation instant.
  /// This does not assert the original author or publication time.
  factory WorldBookDraft.fromProjection(
    WorldbookAssetOverviewProjection projection,
    String assetId, {
    required DateTime workingCopyCreatedAt,
  }) {
    if (!projection.isComplete) {
      throw StateError(
        'A complete worldbook snapshot is required for editing.',
      );
    }
    final timestamp = workingCopyCreatedAt.toUtc();

    final entries = <WorldInfoEntryModel>[
      for (final source in projection.entries) _entryFromProjection(source),
    ];

    final extensions = <String, dynamic>{
      ...projection.extensions,
      _overviewMediaKey: <String, dynamic>{
        'cover': projection.media.coverUrl,
        'avatar': projection.media.avatarUrl,
        'illustration': projection.media.illustrationUrl,
        'background': projection.media.backgroundUrl,
        'cover_character_id': projection.media.coverCharacterId,
        'cover_as_background': projection.media.coverAsBackground,
      },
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
      creatorNotes: projection.creatorNotes,
      extensions: extensions,
      entries: entries,
      createdAt: timestamp,
      modifiedAt: timestamp,
    );
  }

  /// Extension key reserved for round-tripping overview-projection metadata
  /// the draft model does not natively field. Persisted with the working copy
  /// (storage JSON) but stripped from the canonical publish payload.
  static const String _overviewRelationKey = '__overviewRelation';
  static const String _overviewMediaKey = '__overviewMedia';
  static const String mediaExtensionKey = 'starry_media';
  static const List<String> _reservedExtensionKeys = <String>[
    _overviewRelationKey,
    _overviewMediaKey,
  ];

  WorldbookOverviewMedia get media {
    final raw = extensions[mediaExtensionKey] ?? extensions[_overviewMediaKey];
    if (raw is! Map) return const WorldbookOverviewMedia();
    final background = raw['background'] as String?;
    final cover = raw['cover'] as String?;
    return WorldbookOverviewMedia(
      coverUrl: cover,
      avatarUrl: raw['avatar'] as String?,
      illustrationUrl: raw['illustration'] as String?,
      backgroundUrl: background,
      coverCharacterId: raw['cover_character_id'] as String?,
      // Older books predate the flag. A background that was already the cover
      // is the same intent, so treat it as enabled instead of silently dropping
      // the page backdrop on the next save.
      coverAsBackground:
          raw['cover_as_background'] as bool? ??
          (background != null && background == cover),
    );
  }

  /// Replace only the owned media slots. An empty media value must not create
  /// an extension (and clearing must remove the old projection alias as well).
  /// Non-media data, including opaque keys in the canonical media map, remains
  /// part of the authored record.
  WorldBookDraft withMedia(WorldbookOverviewMedia media) {
    final raw = extensions[mediaExtensionKey];
    if (raw != null && raw is! Map) {
      throw const FormatException('Invalid worldbook media extension.');
    }
    final prior = raw is Map ? Map<String, dynamic>.from(raw) : null;
    final updated = Map<String, dynamic>.from(extensions)
      ..remove(_overviewMediaKey);

    String? present(String? value) =>
        value == null || value.trim().isEmpty ? null : value;
    final cover = present(media.coverUrl);
    final avatar = present(media.avatarUrl);
    final illustration = present(media.illustrationUrl);
    final background = present(media.backgroundUrl);
    final character = present(media.coverCharacterId);
    final owned = <String, dynamic>{
      if (cover != null) 'cover': cover,
      if (avatar != null) 'avatar': avatar,
      if (illustration != null) 'illustration': illustration,
      if (background != null) 'background': background,
      if (character != null) 'cover_character_id': character,
      // A false flag is meaningful when a legacy reader would otherwise infer
      // true from matching cover and background references.
      if (media.coverAsBackground || (cover != null && cover == background))
        'cover_as_background': media.coverAsBackground,
    };

    if (prior != null && owned.isNotEmpty) {
      final current = this.media;
      if (current.coverUrl == cover &&
          current.avatarUrl == avatar &&
          current.illustrationUrl == illustration &&
          current.backgroundUrl == background &&
          current.coverCharacterId == character &&
          current.coverAsBackground == media.coverAsBackground) {
        // Text-only edits and repeated preparation leave an existing valid
        // media representation byte-for-field unchanged.
        return copyWith(extensions: updated);
      }
    }

    const ownedKeys = {
      'cover',
      'avatar',
      'illustration',
      'background',
      'cover_character_id',
      'cover_as_background',
    };
    final canonical = <String, dynamic>{
      for (final entry in prior?.entries ?? const <MapEntry<String, dynamic>>[])
        if (!ownedKeys.contains(entry.key)) entry.key: entry.value,
      ...owned,
    };
    updated.remove(mediaExtensionKey);
    if (canonical.isNotEmpty) updated[mediaExtensionKey] = canonical;
    return copyWith(extensions: updated);
  }

  static WorldInfoEntryModel _entryFromProjection(
    WorldbookOverviewEntry source,
  ) {
    return WorldInfoEntryModel(
      id: source.legacyId,
      uid: source.uid,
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
      budgetPriority: source.placement.budgetPriority,
      eligibility: source.eligibility,
      unitProjections: source.unitProjections,
      outletName: source.placement.outletName,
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
      automationId: source.automationId,
      addMemo: source.addMemo,
      vectorized: source.vectorized,
      displayIndex: source.displayIndex,
      isFavorite: source.isFavorite,
      extensions: Map<String, dynamic>.from(source.extensions),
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
      throw const FormatException('Invalid worldbook character filter JSON.');
    }
    throw const FormatException(
      'Worldbook character filter must be an object.',
    );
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
  final AssetPublicationAuthor? author;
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
    AssetPublicationAuthor? author,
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
      author: author ?? this.author,
      extensions: extensions ?? this.extensions,
      entries: entries ?? this.entries,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      lastRevisionId: lastRevisionId == null
          ? this.lastRevisionId
          : lastRevisionId.value,
      deletedAt: deletedAt == null ? this.deletedAt : deletedAt.value,
    );
  }

  /// Reverse of [WorldBookDraft.fromProjection]: renders this working copy as a
  /// [WorldbookAssetOverviewProjection] so the unified detail page can display
  /// the freshly-saved worldbook without a server round-trip. Constructing the
  /// projection also re-validates uid uniqueness/non-emptiness, probability and
  /// depth bounds, so no duplicate validation is performed here.
  WorldbookAssetOverviewProjection toOverviewProjection({
    WorldbookOverviewMedia? media,
  }) {
    return WorldbookAssetOverviewProjection(
      isComplete: true,
      creatorNotes: creatorNotes,
      extensions: Map<String, dynamic>.from(extensions),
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
        for (final entry in entries) _entryToProjection(entry),
      ],
      media: media ?? this.media,
    );
  }

  /// Parses a published worldbook manifest `content` map (the wire shape emitted
  /// by [toCanonicalJson]) back into a [WorldbookAssetOverviewProjection].
  ///
  /// Entry parsing reuses [WorldInfoEntryModel.fromJson] (which already unpacks
  /// `extensions.st_extra` and converts the `position` string<->number) and the
  /// same [_entryToProjection] mapping used by [toOverviewProjection], so the
  /// read path and the draft->projection path share one source of truth and can
  /// never drift.
  ///
  /// The host supplies relation metadata resolved from trusted binding rows.
  static WorldbookAssetOverviewProjection overviewFromContent(
    Map<String, dynamic> content, {
    WorldbookOverviewMedia media = const WorldbookOverviewMedia(),
    bool complete = false,
    WorldbookOverviewRelation relation = const WorldbookOverviewRelation(
      isExclusive: false,
      linkedCharacterName: null,
      linkedCharacterAvatar: null,
    ),
  }) {
    final entries = <WorldbookOverviewEntry>[];
    final rawEntries = content['entries'];
    if (rawEntries is List) {
      for (final raw in rawEntries) {
        if (raw is! Map) {
          throw const FormatException('Worldbook entry must be an object.');
        }
        final model = WorldInfoEntryModel.fromJson(raw.cast<String, dynamic>());
        entries.add(_entryToProjection(model));
      }
    }
    final mediaSettings = (content['extensions'] as Map?)?[mediaExtensionKey];
    final settings = mediaSettings is Map
        ? mediaSettings
        : const <String, Object?>{};
    final coverAsBackground =
        settings['cover_as_background'] as bool? ?? media.coverAsBackground;
    return WorldbookAssetOverviewProjection(
      isComplete: complete,
      creatorNotes: content['creator_notes'] as String? ?? '',
      extensions: Map<String, dynamic>.from(
        (content['extensions'] as Map?) ?? const <String, dynamic>{},
      ),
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
      relation: relation,
      entries: entries,
      media: WorldbookOverviewMedia(
        coverUrl: media.coverUrl,
        coverCharacterId:
            settings['cover_character_id'] as String? ?? media.coverCharacterId,
        coverAsBackground: coverAsBackground,
        backgroundUrl: coverAsBackground ? media.coverUrl : null,
      ),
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
    WorldbookOverviewMedia? media,
  }) {
    return base.copyWith(
      overview: toOverviewProjection(media: media),
      title: name,
      summary: description,
      description: description,
      tags: List<String>.from(tags),
      updatedAt: updatedAt ?? modifiedAt,
    );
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

  static WorldbookOverviewEntry _entryToProjection(WorldInfoEntryModel entry) {
    return WorldbookOverviewEntry(
      id: entry.uid,
      legacyId: entry.id,
      uid: entry.uid,
      comment: entry.comment,
      content: entry.content,
      enabled: entry.enabled,
      eligibility: entry.eligibility,
      unitProjections: entry.unitProjections,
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
        budgetPriority: entry.budgetPriority,
        outletName: entry.outletName,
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
      automationId: entry.automationId,
      addMemo: entry.addMemo,
      vectorized: entry.vectorized,
      displayIndex: entry.displayIndex,
      isFavorite: entry.isFavorite,
      extensions: Map<String, dynamic>.from(entry.extensions),
    );
  }

  static String _encodeCharacterFilter(Map<String, dynamic>? filter) {
    if (filter == null) {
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
      if (author != null) 'author': author!.toJson(),
      'extensions': extensions,
      'entries': entries.map((entry) => entry.toJson()).toList(),
      'createdAt': createdAt.toUtc().toIso8601String(),
      'modifiedAt': modifiedAt.toUtc().toIso8601String(),
      'lastRevisionId': lastRevisionId,
      'deletedAt': deletedAt?.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toCanonicalJson() {
    final publicExtensions = <String, dynamic>{
      for (final entry in extensions.entries)
        if (!_reservedExtensionKeys.contains(entry.key)) entry.key: entry.value,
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
}
