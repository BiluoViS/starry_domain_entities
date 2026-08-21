import 'dart:convert';

import 'package:starry_prompt_compiler/starry_prompt_compiler.dart';

import 'asset_overview_projection.dart';
import 'publishable_asset_models.dart';

class DraftField<T> {
  const DraftField._(this.value);

  const DraftField.set(T value) : this._(value);

  final T value;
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
    this.systemPrompt = '',
    this.historyInstructions = '',
    this.depthPrompt,
    this.talkativeness = 0.5,
    this.creatorNotes = '',
    this.creatorNotesMultilingual,
    this.tags = const [],
    this.creatorUserId = '',
    this.characterVersion = '1.0',
    this.embeddedWorldBookJson,
    this.coverPath,
    this.illustrationPath,
    this.backgroundPath,
    this.avatarPath,
    this.live2dZipPath,
    this.live2dModelJsonPath,
    this.lastRevisionId,
    this.deletedAt,
    this.visibility = PublishableAssetVisibility.private,
    this.derivativePolicy = AssetDerivativePolicy.noCopy,
    this.packageAccessPolicy = AssetPackageAccessPolicy.disabled,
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
      historyInstructions: json['historyInstructions']?.toString() ?? '',
      depthPrompt: json['depthPrompt'] is Map
          ? CharacterDepthPrompt.fromJson(
              (json['depthPrompt'] as Map).cast<String, dynamic>(),
            )
          : null,
      talkativeness: _parseTalkativeness(json['talkativeness']),
      creatorNotes: json['creatorNotes']?.toString() ?? '',
      creatorNotesMultilingual: (json['creatorNotesMultilingual'] as Map?)
          ?.cast<String, dynamic>(),
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      creatorUserId: json['creatorUserId']?.toString() ?? '',
      characterVersion: json['characterVersion']?.toString() ?? '1.0',
      embeddedWorldBookJson: (json['embeddedWorldBookJson'] as Map?)
          ?.cast<String, dynamic>(),
      coverPath: json['coverPath']?.toString(),
      illustrationPath: json['illustrationPath']?.toString(),
      backgroundPath: json['backgroundPath']?.toString(),
      avatarPath: json['avatarPath']?.toString(),
      live2dZipPath: json['live2dZipPath']?.toString(),
      live2dModelJsonPath: json['live2dModelJsonPath']?.toString(),
      createdAt: DateTime.parse(json['createdAt'].toString()),
      modifiedAt: DateTime.parse(json['modifiedAt'].toString()),
      lastRevisionId: json['lastRevisionId']?.toString(),
      deletedAt: json['deletedAt'] == null
          ? null
          : DateTime.parse(json['deletedAt'].toString()),
      visibility:
          PublishableAssetVisibility.tryParse(json['visibility']?.toString()) ??
          PublishableAssetVisibility.private,
      derivativePolicy:
          AssetDerivativePolicy.tryParse(
            json['derivativePolicy']?.toString(),
          ) ??
          AssetDerivativePolicy.noCopy,
      packageAccessPolicy:
          AssetPackageAccessPolicy.tryParse(
            json['packageAccessPolicy']?.toString(),
          ) ??
          AssetPackageAccessPolicy.disabled,
    );
  }

  /// Parses the first-class [talkativeness] value (0.0 - 1.0, default 0.5).
  ///
  /// No legacy `extensions` fallback on purpose: the free-form bag is deleted
  /// and the test environment is rebuilt destructively.
  static double _parseTalkativeness(Object? raw) {
    final parsed = raw is num
        ? raw.toDouble()
        : double.tryParse(raw?.toString() ?? '');
    if (parsed == null || parsed.isNaN) return 0.5;
    return parsed.clamp(0.0, 1.0).toDouble();
  }

  /// Builds a draft from a server-side character overview projection so the
  /// published detail page can hydrate an editable working copy for the owner.
  ///
  /// Media fields are intentionally left null: the projection only carries
  /// remote URLs, while the draft's *Path fields represent local files staged
  /// for upload. Editing media is a separate flow and must not mistake a remote
  /// URL for a local path.
  factory CharacterDraft.fromProjection(
    CharacterAssetOverviewProjection projection,
    String assetId, {
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final depthPromptText = projection.advanced.depthPrompt.trim();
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
      alternateGreetings: List<String>.from(projection.behavior.alternateGreetings),
      systemPrompt: projection.advanced.systemPrompt,
      historyInstructions: projection.advanced.postHistoryInstructions,
      depthPrompt: depthPromptText.isEmpty
          ? null
          : CharacterDepthPrompt(text: depthPromptText),
      tags: List<String>.from(projection.identity.tags),
      talkativeness: talkativeness,
      creatorNotes: projection.advanced.creatorNotes,
      characterVersion: projection.advanced.characterVersion.trim().isEmpty
          ? '1.0'
          : projection.advanced.characterVersion,
      createdAt: timestamp,
      modifiedAt: timestamp,
    );
  }

  /// Reverse of [CharacterDraft.fromProjection]: renders this local draft as a
  /// [CharacterAssetOverviewProjection] so the unified detail page can display
  /// (and inline-edit) an unpublished / brand-new character without a server
  /// round-trip. Media fields carry the draft's local *Path values; the detail
  /// view treats them as best-effort previews.
  CharacterAssetOverviewProjection toOverviewProjection() {
    return CharacterAssetOverviewProjection(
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
        exampleMessages: exampleMessages,
      ),
      media: CharacterOverviewMedia(
        avatarUrl: avatarPath,
        coverUrl: coverPath,
        illustrationUrl: illustrationPath,
        backgroundUrl: backgroundPath,
      ),
      advanced: CharacterOverviewAdvanced(
        systemPrompt: systemPrompt,
        postHistoryInstructions: historyInstructions,
        depthPrompt: depthPrompt?.text ?? '',
        groupChatTalkativeness: talkativeness,
        creatorNotes: creatorNotes,
        characterVersion: characterVersion,
      ),
    );
  }

  /// Single source of truth for the draft -> [PublishedAssetDetail] editable
  /// field mapping. Overlays the draft's editable "drift surface"
  /// (overview/title/summary/description/tags/version/policies/updatedAt) onto
  /// [base] while preserving base's publish envelope (id/slug/owner/stats/
  /// releases/reviewStatus/...). Both the 保存 read-after-save arm in
  /// asset_detail_page.dart and the draft editor route
  /// (character_editor_route_page.dart) flow through here, so the mapping can
  /// never drift between the two sites.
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
      currentVersion: characterVersion,
      visibility: visibility,
      derivativePolicy: derivativePolicy,
      packageAccessPolicy: packageAccessPolicy,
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
  final String systemPrompt;
  final String historyInstructions;
  final CharacterDepthPrompt? depthPrompt;

  /// Group-chat speaking eagerness (0.0 - 1.0). First-class field; the v3
  /// `data.extensions.talkativeness` wording only exists at the codec edge.
  final double talkativeness;
  final String creatorNotes;
  final Map<String, dynamic>? creatorNotesMultilingual;
  final List<String> tags;
  final String creatorUserId;
  final String characterVersion;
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

  /// Pre-publish policy staging. For an unpublished draft (no slug) these carry
  /// the owner's chosen policy so the first Release can be created with them;
  /// they are cached locally and never PATCHed (an unpublished asset has no
  /// addressable slug). After publish, policy edits go through the server PATCH
  /// path and these fields are no longer authoritative.
  final PublishableAssetVisibility visibility;
  final AssetDerivativePolicy derivativePolicy;
  final AssetPackageAccessPolicy packageAccessPolicy;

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
    String? systemPrompt,
    String? historyInstructions,
    DraftField<CharacterDepthPrompt?>? depthPrompt,
    double? talkativeness,
    String? creatorNotes,
    DraftField<Map<String, dynamic>?>? creatorNotesMultilingual,
    List<String>? tags,
    String? creatorUserId,
    String? characterVersion,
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
    PublishableAssetVisibility? visibility,
    AssetDerivativePolicy? derivativePolicy,
    AssetPackageAccessPolicy? packageAccessPolicy,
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
      systemPrompt: systemPrompt ?? this.systemPrompt,
      historyInstructions: historyInstructions ?? this.historyInstructions,
      depthPrompt: depthPrompt == null ? this.depthPrompt : depthPrompt.value,
      talkativeness: talkativeness ?? this.talkativeness,
      creatorNotes: creatorNotes ?? this.creatorNotes,
      creatorNotesMultilingual: creatorNotesMultilingual == null
          ? this.creatorNotesMultilingual
          : creatorNotesMultilingual.value,
      tags: tags ?? this.tags,
      creatorUserId: creatorUserId ?? this.creatorUserId,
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
      visibility: visibility ?? this.visibility,
      derivativePolicy: derivativePolicy ?? this.derivativePolicy,
      packageAccessPolicy: packageAccessPolicy ?? this.packageAccessPolicy,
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
      'systemPrompt': systemPrompt,
      'historyInstructions': historyInstructions,
      'depthPrompt': depthPrompt?.toJson(),
      'talkativeness': talkativeness,
      'creatorNotes': creatorNotes,
      'creatorNotesMultilingual': creatorNotesMultilingual,
      'tags': tags,
      'creatorUserId': creatorUserId,
      'characterVersion': characterVersion,
      'embeddedWorldBookJson': embeddedWorldBookJson,
      'coverPath': coverPath,
      'illustrationPath': illustrationPath,
      'backgroundPath': backgroundPath,
      'avatarPath': avatarPath,
      'live2dZipPath': live2dZipPath,
      'live2dModelJsonPath': live2dModelJsonPath,
      'createdAt': createdAt.toIso8601String(),
      'modifiedAt': modifiedAt.toIso8601String(),
      'lastRevisionId': lastRevisionId,
      'deletedAt': deletedAt?.toIso8601String(),
      'visibility': visibility.wireValue,
      'derivativePolicy': derivativePolicy.wireValue,
      'packageAccessPolicy': packageAccessPolicy.wireValue,
    };
  }

  Map<String, dynamic> toCanonicalJson() {
    // v3 file protocol edge: `talkativeness` and `depth_prompt` live under
    // `data.extensions` in chara_card_v3, so they are re-assembled here from
    // the internal first-class fields. Third-party frontends (SillyTavern et
    // al.) only read the extensions copy.
    final extensions = <String, dynamic>{'talkativeness': talkativeness};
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
      'system_prompt': systemPrompt,
      'post_history_instructions': historyInstructions,
      if (depthPrompt != null) 'depth_prompt': depthPrompt!.toJson(),
      'creator_notes': creatorNotes,
      'tags': tags,
      'creator_user_id': creatorUserId,
      'character_version': characterVersion,
      'extensions': extensions,
    };
    if (creatorNotesMultilingual != null &&
        creatorNotesMultilingual!.isNotEmpty) {
      data['creator_notes_multilingual'] = creatorNotesMultilingual;
    }
    return {'spec': 'chara_card_v3', 'spec_version': '3.0', 'data': data};
  }

  String toPrettyEmbeddedWorldBookJson() {
    if (embeddedWorldBookJson == null || embeddedWorldBookJson!.isEmpty) {
      return '';
    }
    return const JsonEncoder.withIndent('  ').convert(embeddedWorldBookJson);
  }
}
