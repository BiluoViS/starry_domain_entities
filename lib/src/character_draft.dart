import 'character_entities.dart';
import 'lore_access.dart';

import 'asset_overview_projection.dart';
import 'instant_storage.dart';
import 'publishable_asset_models.dart';

class DraftField<T> {
  const DraftField._(this.value);

  const DraftField.set(T value) : this._(value);

  final T value;
}

/// Parses the first-class group-chat `talkativeness` value (0.0 - 1.0,
/// default 0.5).
///
/// Single source of truth shared by every inbound edge that lifts
/// talkativeness out of a foreign payload: [CharacterDraft.fromStorageJson]
/// and the character-card codec's v2/v3 `data.extensions.talkativeness` reader.
/// A [num] is taken verbatim; anything else is parsed from its string form;
/// `null`, a non-numeric string, or NaN collapses to the neutral 0.5; the
/// result is clamped into [0.0, 1.0].
double parseTalkativeness(Object? raw) {
  final parsed = raw is num
      ? raw.toDouble()
      : double.tryParse(raw?.toString() ?? '');
  if (parsed == null || parsed.isNaN) return 0.5;
  return parsed.clamp(0.0, 1.0).toDouble();
}

class CharacterDraft {
  const CharacterDraft({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.modifiedAt,
    this.nickname = '',
    this.description = '',
    this.personality = '',
    this.scenario = '',
    this.firstMessage = '',
    this.exampleMessages = '',
    this.alternateGreetings = const [],
    this.groupOnlyGreetings = const [],
    this.systemPrompt = '',
    this.historyInstructions = '',
    this.depthPrompt,
    this.talkativeness = 0.5,
    this.creatorNotes = '',
    this.tags = const [],
    this.creatorUserId = '',
    this.author,
    this.characterVersion = '1.0',
    this.loreConditions = const {},
    this.embeddedWorldBookJson,
    this.coverPath,
    this.illustrationPath,
    this.backgroundPath,
    this.avatarPath,
    this.live2dZipPath,
    this.live2dModelJsonPath,
    this.lastRevisionId,
    this.deletedAt,
  });

  factory CharacterDraft.empty({required String id, DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return CharacterDraft(
      id: id,
      name: '',
      createdAt: timestamp,
      modifiedAt: timestamp,
    );
  }

  factory CharacterDraft.fromStorageJson(Map<String, dynamic> json) {
    return CharacterDraft(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      nickname: json['nickname']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      personality: json['personality']?.toString() ?? '',
      scenario: json['scenario']?.toString() ?? '',
      firstMessage: json['firstMessage']?.toString() ?? '',
      exampleMessages: json['exampleMessages']?.toString() ?? '',
      alternateGreetings:
          (json['alternateGreetings'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(),
      systemPrompt: json['systemPrompt']?.toString() ?? '',
      groupOnlyGreetings:
          (json['groupOnlyGreetings'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(),
      historyInstructions: json['historyInstructions']?.toString() ?? '',
      depthPrompt: json['depthPrompt'] is Map
          ? CharacterDepthPrompt.fromJson(
              (json['depthPrompt'] as Map).cast<String, dynamic>(),
            )
          : null,
      talkativeness: parseTalkativeness(json['talkativeness']),
      creatorNotes: json['creatorNotes']?.toString() ?? '',
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      creatorUserId: json['creatorUserId']?.toString() ?? '',
      author: json['author'] == null
          ? null
          : AssetPublicationAuthor.fromJson(
              Map<String, dynamic>.from(json['author'] as Map),
            ),
      characterVersion: json['characterVersion']?.toString() ?? '1.0',
      loreConditions: parseLoreConditions(json['loreConditions']),
      embeddedWorldBookJson: (json['embeddedWorldBookJson'] as Map?)
          ?.cast<String, dynamic>(),
      coverPath: json['coverPath']?.toString(),
      illustrationPath: json['illustrationPath']?.toString(),
      backgroundPath: json['backgroundPath']?.toString(),
      avatarPath: json['avatarPath']?.toString(),
      live2dZipPath: json['live2dZipPath']?.toString(),
      live2dModelJsonPath: json['live2dModelJsonPath']?.toString(),
      createdAt: requiredInstantFromStorage(json['createdAt'], 'createdAt'),
      modifiedAt: requiredInstantFromStorage(json['modifiedAt'], 'modifiedAt'),
      lastRevisionId: json['lastRevisionId']?.toString(),
      deletedAt: json['deletedAt'] == null
          ? null
          : requiredInstantFromStorage(json['deletedAt'], 'deletedAt'),
    );
  }

  /// Builds a draft from a server-side character overview projection so the
  /// published detail page can hydrate an editable working copy for the owner.
  ///
  /// Media sources retain their remote URLs until the host imports their bytes
  /// into its content store. Editing text must not clear existing images.
  /// The caller supplies the local working-copy creation instant.
  /// This does not assert the original author or publication time.
  factory CharacterDraft.fromProjection(
    CharacterAssetOverviewProjection projection,
    String assetId, {
    required DateTime workingCopyCreatedAt,
  }) {
    final timestamp = workingCopyCreatedAt.toUtc();
    if (!projection.isComplete) {
      throw StateError(
        'A complete character snapshot is required for editing.',
      );
    }
    final talkativeness = projection.advanced.groupChatTalkativeness ?? 0.5;
    return CharacterDraft(
      id: assetId,
      name: projection.basic.name,
      nickname: projection.basic.nickname,
      description: projection.identity.description,
      personality: projection.identity.personality,
      scenario: projection.identity.scenario,
      firstMessage: projection.behavior.firstMessage,
      exampleMessages: projection.behavior.exampleMessages,
      alternateGreetings: List<String>.from(
        projection.behavior.alternateGreetings,
      ),
      systemPrompt: projection.advanced.systemPrompt,
      loreConditions: projection.advanced.loreConditions,
      groupOnlyGreetings: List<String>.from(
        projection.behavior.groupOnlyGreetings,
      ),
      historyInstructions: projection.advanced.postHistoryInstructions,
      depthPrompt: projection.advanced.depthPrompt,
      tags: List<String>.from(projection.identity.tags),
      talkativeness: talkativeness,
      creatorNotes: projection.advanced.creatorNotes,
      characterVersion: projection.advanced.characterVersion,
      avatarPath: projection.media.avatarUrl,
      coverPath: projection.media.coverUrl,
      illustrationPath: projection.media.illustrationUrl,
      backgroundPath: projection.media.backgroundUrl,
      createdAt: timestamp,
      modifiedAt: timestamp,
    );
  }

  /// Reverse of [CharacterDraft.fromProjection]: renders this local draft as a
  /// [CharacterAssetOverviewProjection] so the unified detail page can display
  /// (and inline-edit) an unpublished / brand-new character without a server
  /// round-trip. Media fields carry the draft's local *Path values; the detail
  /// view treats them as best-effort previews.
  CharacterAssetOverviewProjection toOverviewProjection({
    CharacterOverviewMedia? media,
  }) {
    return CharacterAssetOverviewProjection(
      isComplete: true,
      basic: CharacterOverviewBasic(name: name, nickname: nickname),
      identity: CharacterOverviewIdentity(
        tags: List<String>.from(tags),
        description: description,
        personality: personality,
        scenario: scenario,
      ),
      behavior: CharacterOverviewBehavior(
        firstMessage: firstMessage,
        alternateGreetings: List<String>.from(alternateGreetings),
        groupOnlyGreetings: List<String>.from(groupOnlyGreetings),
        exampleMessages: exampleMessages,
      ),
      media:
          media ??
          CharacterOverviewMedia(
            avatarUrl: avatarPath,
            coverUrl: coverPath,
            illustrationUrl: illustrationPath,
            backgroundUrl: backgroundPath,
          ),
      advanced: CharacterOverviewAdvanced(
        systemPrompt: systemPrompt,
        postHistoryInstructions: historyInstructions,
        depthPrompt: depthPrompt,
        groupChatTalkativeness: talkativeness,
        creatorNotes: creatorNotes,
        characterVersion: characterVersion,
        loreConditions: loreConditions,
      ),
    );
  }

  /// Single source of truth for the draft -> [PublishedAssetDetail] editable
  /// field mapping. Overlays the draft's editable "drift surface"
  /// (overview/title/summary/description/tags/version/updatedAt) onto
  /// [base] while preserving base's publish envelope (id/slug/owner/stats/
  /// releases/reviewStatus/...). Both the 保存 read-after-save arm in
  /// asset_detail_page.dart and the draft editor route
  /// (character_editor_route_page.dart) flow through here, so the mapping can
  /// never drift between the two sites.
  PublishedAssetDetail toPublishedAssetDetail({
    required PublishedAssetDetail base,
    DateTime? updatedAt,
    CharacterOverviewMedia? media,
  }) {
    return base.copyWith(
      overview: toOverviewProjection(media: media),
      title: name,
      summary: description,
      description: description,
      tags: List<String>.from(tags),
      currentVersion: characterVersion,
      updatedAt: updatedAt ?? modifiedAt,
    );
  }

  final String id;
  final String name;
  final String nickname;
  final String description;
  final String personality;
  final String scenario;
  final String firstMessage;
  final String exampleMessages;
  final List<String> alternateGreetings;
  final List<String> groupOnlyGreetings;
  final String systemPrompt;
  final String historyInstructions;
  final CharacterDepthPrompt? depthPrompt;

  /// Group-chat speaking eagerness (0.0 - 1.0). First-class field; the v3
  /// `data.extensions.talkativeness` wording only exists at the codec edge.
  final double talkativeness;
  final String creatorNotes;
  final List<String> tags;
  final String creatorUserId;
  final AssetPublicationAuthor? author;
  final String characterVersion;
  final Map<String, LoreConditionDefinition> loreConditions;
  final Map<String, dynamic>? embeddedWorldBookJson;
  final String? coverPath;
  final String? illustrationPath;
  final String? backgroundPath;
  final String? avatarPath;
  final String? live2dZipPath;
  final String? live2dModelJsonPath;
  final DateTime createdAt;
  final DateTime modifiedAt;
  final String? lastRevisionId;
  final DateTime? deletedAt;

  CharacterDraft copyWith({
    String? id,
    String? name,
    String? nickname,
    String? description,
    String? personality,
    String? scenario,
    String? firstMessage,
    String? exampleMessages,
    List<String>? alternateGreetings,
    List<String>? groupOnlyGreetings,
    String? systemPrompt,
    String? historyInstructions,
    DraftField<CharacterDepthPrompt?>? depthPrompt,
    double? talkativeness,
    String? creatorNotes,
    List<String>? tags,
    String? creatorUserId,
    AssetPublicationAuthor? author,
    String? characterVersion,
    Map<String, LoreConditionDefinition>? loreConditions,
    DraftField<Map<String, dynamic>?>? embeddedWorldBookJson,
    DraftField<String?>? coverPath,
    DraftField<String?>? illustrationPath,
    DraftField<String?>? backgroundPath,
    DraftField<String?>? avatarPath,
    DraftField<String?>? live2dZipPath,
    DraftField<String?>? live2dModelJsonPath,
    DateTime? createdAt,
    DateTime? modifiedAt,
    DraftField<String?>? lastRevisionId,
    DraftField<DateTime?>? deletedAt,
  }) {
    return CharacterDraft(
      id: id ?? this.id,
      name: name ?? this.name,
      nickname: nickname ?? this.nickname,
      description: description ?? this.description,
      personality: personality ?? this.personality,
      scenario: scenario ?? this.scenario,
      firstMessage: firstMessage ?? this.firstMessage,
      exampleMessages: exampleMessages ?? this.exampleMessages,
      alternateGreetings: alternateGreetings ?? this.alternateGreetings,
      groupOnlyGreetings: groupOnlyGreetings ?? this.groupOnlyGreetings,
      loreConditions: loreConditions ?? this.loreConditions,
      systemPrompt: systemPrompt ?? this.systemPrompt,
      historyInstructions: historyInstructions ?? this.historyInstructions,
      depthPrompt: depthPrompt == null ? this.depthPrompt : depthPrompt.value,
      talkativeness: talkativeness ?? this.talkativeness,
      creatorNotes: creatorNotes ?? this.creatorNotes,
      tags: tags ?? this.tags,
      creatorUserId: creatorUserId ?? this.creatorUserId,
      author: author ?? this.author,
      characterVersion: characterVersion ?? this.characterVersion,
      embeddedWorldBookJson: embeddedWorldBookJson == null
          ? this.embeddedWorldBookJson
          : embeddedWorldBookJson.value,
      coverPath: coverPath == null ? this.coverPath : coverPath.value,
      illustrationPath: illustrationPath == null
          ? this.illustrationPath
          : illustrationPath.value,
      backgroundPath: backgroundPath == null
          ? this.backgroundPath
          : backgroundPath.value,
      avatarPath: avatarPath == null ? this.avatarPath : avatarPath.value,
      live2dZipPath: live2dZipPath == null
          ? this.live2dZipPath
          : live2dZipPath.value,
      live2dModelJsonPath: live2dModelJsonPath == null
          ? this.live2dModelJsonPath
          : live2dModelJsonPath.value,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      lastRevisionId: lastRevisionId == null
          ? this.lastRevisionId
          : lastRevisionId.value,
      deletedAt: deletedAt == null ? this.deletedAt : deletedAt.value,
    );
  }

  Map<String, dynamic> toStorageJson() {
    return {
      'id': id,
      'name': name,
      'nickname': nickname,
      'description': description,
      'personality': personality,
      'scenario': scenario,
      'firstMessage': firstMessage,
      'exampleMessages': exampleMessages,
      'alternateGreetings': alternateGreetings,
      'groupOnlyGreetings': groupOnlyGreetings,
      'systemPrompt': systemPrompt,
      'historyInstructions': historyInstructions,
      'depthPrompt': depthPrompt?.toJson(),
      'talkativeness': talkativeness,
      'creatorNotes': creatorNotes,
      'tags': tags,
      'creatorUserId': creatorUserId,
      if (author != null) 'author': author!.toJson(),
      'characterVersion': characterVersion,
      if (loreConditions.isNotEmpty)
        'loreConditions': loreConditions.map(
          (id, value) => MapEntry(id, value.toJson()),
        ),
      'embeddedWorldBookJson': embeddedWorldBookJson,
      'coverPath': coverPath,
      'illustrationPath': illustrationPath,
      'backgroundPath': backgroundPath,
      'avatarPath': avatarPath,
      'live2dZipPath': live2dZipPath,
      'live2dModelJsonPath': live2dModelJsonPath,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'modifiedAt': modifiedAt.toUtc().toIso8601String(),
      'lastRevisionId': lastRevisionId,
      'deletedAt': deletedAt?.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toCanonicalJson() {
    // v3 file protocol edge: `talkativeness` and `depth_prompt` live under
    // `data.extensions` in chara_card_v3, so they are re-assembled here from
    // the internal first-class fields. Third-party frontends (SillyTavern et
    // al.) only read the extensions copy.
    final extensions = <String, dynamic>{'talkativeness': talkativeness};
    if (author != null) {
      extensions['starry_asset_attribution'] = author!.toJson();
    }
    if (depthPrompt != null) {
      extensions['depth_prompt'] = <String, dynamic>{
        'prompt': depthPrompt!.text,
        'depth': depthPrompt!.depth,
        'role': depthPrompt!.role,
      };
    }
    final data = <String, dynamic>{
      'name': name,
      'nickname': nickname,
      'description': description,
      'personality': personality,
      'scenario': scenario,
      'first_mes': firstMessage,
      'mes_example': exampleMessages,
      'alternate_greetings': alternateGreetings,
      'group_only_greetings': groupOnlyGreetings,
      'system_prompt': systemPrompt,
      'post_history_instructions': historyInstructions,
      if (depthPrompt != null) 'depth_prompt': depthPrompt!.toJson(),
      'creator_notes': creatorNotes,
      'tags': tags,
      'creator_user_id': creatorUserId,
      if (author != null) 'creator': author!.name,
      'character_version': characterVersion,
      if (loreConditions.isNotEmpty)
        'lore_conditions': loreConditions.map(
          (id, value) => MapEntry(id, value.toJson()),
        ),
      'extensions': extensions,
    };
    return {'spec': 'chara_card_v3', 'spec_version': '3.0', 'data': data};
  }
}
