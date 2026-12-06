import 'asset_overview_projection.dart';
import 'skill_entities.dart';

enum PublishableAssetType {
  character(
    routeSegment: 'character',
    label: 'Character Card',
    shortLabel: 'Character',
    localizedLabel: '角色卡',
    apiPathSegment: 'characters',
    supportsProductRoutes: true,
  ),
  worldbook(
    routeSegment: 'worldbook',
    label: 'Worldbook',
    shortLabel: 'Worldbook',
    localizedLabel: '世界书',
    apiPathSegment: 'worldbooks',
    supportsProductRoutes: true,
  ),
  live2d(
    routeSegment: 'live2d',
    label: 'Live2D Package',
    shortLabel: 'Live2D',
    localizedLabel: 'Live2D',
    apiPathSegment: 'live2d',
    supportsProductRoutes: true,
  ),
  skill(
    routeSegment: 'skill',
    label: 'Skill',
    shortLabel: 'Skill',
    localizedLabel: '技能',
    apiPathSegment: 'skills',
    supportsProductRoutes: true,
  ),
  collection(
    routeSegment: 'collection',
    label: 'Collection',
    shortLabel: 'Collection',
    localizedLabel: '合集',
    apiPathSegment: 'collections',
    supportsProductRoutes: true,
  );

  const PublishableAssetType({
    required this.routeSegment,
    required this.label,
    required this.shortLabel,
    required this.localizedLabel,
    required this.apiPathSegment,
    required this.supportsProductRoutes,
  });

  final String routeSegment;
  final String label;

  /// Short English display label (Character/Worldbook/Live2D/Collection),
  /// distinct from the longer marketing [label] (e.g. "Character Card").
  final String shortLabel;

  /// Chinese-facing display label (角色卡/世界书/Live2D/合集).
  final String localizedLabel;

  /// Plural REST path segment used by the platform API
  /// (characters/worldbooks/live2d/collections).
  final String apiPathSegment;
  final bool supportsProductRoutes;

  /// Single source of truth for this type's Flutter-independent metadata.
  ///
  /// Presentation-layer visual metadata (icons/colors/etc.) lives separately in
  /// `publishable_asset_type_visual.dart` so the domain stays free of Flutter
  /// dependencies.
  PublishableAssetTypeDomainDescriptor get domainDescriptor =>
      PublishableAssetTypeDomainDescriptor(
        type: this,
        routeSegment: routeSegment,
        label: label,
        shortLabel: shortLabel,
        localizedLabel: localizedLabel,
        apiPathSegment: apiPathSegment,
        supportsProductRoutes: supportsProductRoutes,
      );

  static PublishableAssetType? tryParseRouteSegment(String value) {
    final normalized = value.trim().toLowerCase();
    for (final type in PublishableAssetType.values) {
      if (type.routeSegment == normalized) {
        return type;
      }
    }
    return null;
  }
}

/// Immutable bundle of a [PublishableAssetType]'s Flutter-independent metadata.
///
/// Exposed via [PublishableAssetType.domainDescriptor] so callers that only
/// need routing/label/api metadata depend on one entry point instead of
/// scattered per-field switches.
class PublishableAssetTypeDomainDescriptor {
  const PublishableAssetTypeDomainDescriptor({
    required this.type,
    required this.routeSegment,
    required this.label,
    required this.shortLabel,
    required this.localizedLabel,
    required this.apiPathSegment,
    required this.supportsProductRoutes,
  });

  final PublishableAssetType type;
  final String routeSegment;
  final String label;
  final String shortLabel;
  final String localizedLabel;
  final String apiPathSegment;
  final bool supportsProductRoutes;
}

enum PublishableAssetVisibility {
  public(wireValue: 'public', label: 'Public'),
  unlisted(wireValue: 'unlisted', label: 'Unlisted'),
  private(wireValue: 'private', label: 'Private');

  const PublishableAssetVisibility({
    required this.wireValue,
    required this.label,
  });

  /// Backend policy wire value (matches `assetplatform.validatePolicyValues`).
  final String wireValue;
  final String label;

  static PublishableAssetVisibility? tryParse(String? value) {
    if (value == null) return null;
    final normalized = value.trim().toLowerCase();
    for (final visibility in PublishableAssetVisibility.values) {
      if (visibility.wireValue == normalized) {
        return visibility;
      }
    }
    return null;
  }
}

enum AssetDerivativePolicy {
  noCopy(wireValue: 'no_copy', label: 'No derivatives'),
  privateCopy(wireValue: 'private_copy', label: 'Private copies only'),
  allowPublicDerivative(
    wireValue: 'allow_public_derivative',
    label: 'Allow public derivatives',
  ),
  approvalRequired(
    wireValue: 'approval_required',
    label: 'Derivatives need approval',
  );

  const AssetDerivativePolicy({required this.wireValue, required this.label});

  final String wireValue;
  final String label;

  static AssetDerivativePolicy? tryParse(String? value) {
    if (value == null) {
      return null;
    }
    final normalized = value.trim().toLowerCase();
    for (final policy in AssetDerivativePolicy.values) {
      if (policy.wireValue == normalized) {
        return policy;
      }
    }
    return null;
  }
}

enum AssetPackageAccessPolicy {
  disabled(wireValue: 'disabled', label: 'API disabled'),
  ownerOnly(wireValue: 'owner_only', label: 'Owner only'),
  publicBasic(wireValue: 'public_basic', label: 'Public basic package'),
  publicFull(wireValue: 'public_full', label: 'Public full package');

  const AssetPackageAccessPolicy({
    required this.wireValue,
    required this.label,
  });

  final String wireValue;
  final String label;

  static AssetPackageAccessPolicy? tryParse(String? value) {
    if (value == null) {
      return null;
    }
    final normalized = value.trim().toLowerCase();
    for (final policy in AssetPackageAccessPolicy.values) {
      if (policy.wireValue == normalized) {
        return policy;
      }
    }
    return null;
  }
}

/// Which package profile actually backed a [PublishedAssetDetail]'s body.
///
/// The published package endpoint serves two profiles (`?profile=`) with two
/// different audiences, and the caller's `capabilities.can_read_basic_package` /
/// `can_read_full_package` decide which one a read may ask for:
///
/// * [full] — the whole manifest content (the 12 ontology keys included).
/// * [basic] — the card shell only (title + the 8 general keys, which since the
///   backend widened the profile also carry `nickname` and `first_message`).
///   The body keys are withheld, either because the viewer is anonymous or
///   because the author downgraded the asset to `public_basic`.
/// * [none] — the caller may read neither profile, so no package read was
///   issued at all and the detail carries the summary envelope alone.
///
/// It rides the detail so a surface can tell "the author left this field empty"
/// apart from "this field was withheld from you" instead of guessing from the
/// policy plus the session, which is the server's decision to make.
enum PublishedPackageProfile {
  none(wireValue: null),
  basic(wireValue: 'basic_package'),
  full(wireValue: 'full_package');

  const PublishedPackageProfile({required this.wireValue});

  /// `profile=` query value for the package read, or null when no read applies.
  final String? wireValue;

  /// Whether the manifest body (the 12 ontology keys) was NOT delivered.
  bool get isBodyWithheld => this != PublishedPackageProfile.full;
}

enum PublishableAssetReviewStatus {
  draft(label: 'Draft'),
  published(label: 'Published'),
  pendingReview(label: 'Pending Review'),
  rejected(label: 'Rejected'),
  takenDown(label: 'Taken Down');

  const PublishableAssetReviewStatus({required this.label});

  final String label;
}

enum AssetContractState {
  available(label: 'Contract available'),
  unavailable(label: 'Contract unavailable'),
  notFound(label: 'Asset not found');

  const AssetContractState({required this.label});

  final String label;
}

enum UnsupportedAssetReason {
  unsupportedType(label: 'Unsupported asset type'),
  missingId(label: 'Missing asset id'),
  notFound(label: 'Asset not found'),
  platformUnsupported(label: 'Platform unsupported'),
  modelJsonMissing(label: 'Model json missing');

  const UnsupportedAssetReason({required this.label});

  final String label;
}

enum PublishableAssetDataSource {
  publishedCatalog(label: 'Published catalog'),
  localDraft(label: 'Local draft'),
  importPreview(label: 'Import preview'),
  uiPreview(label: 'UI preview');

  const PublishableAssetDataSource({required this.label});

  final String label;
}

class AssetUnavailableState {
  const AssetUnavailableState({
    required this.title,
    required this.message,
    this.actionLabel,
  });

  final String title;
  final String message;
  final String? actionLabel;
}

class AssetStats {
  const AssetStats({
    int? stars,
    int? forks,
    this.comments = 0,
    this.apiCalls = 0,
  }) : stars = stars ?? 0,
       forks = forks ?? 0,
       starsKnown = stars != null,
       forksKnown = forks != null;

  final int stars;
  final int forks;
  final bool starsKnown;
  final bool forksKnown;
  final int comments;
  final int apiCalls;

  bool get isEmpty =>
      stars == 0 && forks == 0 && comments == 0 && apiCalls == 0;
}

class AssetPermissionSummary {
  const AssetPermissionSummary({
    required this.derivativeLabel,
    required this.apiLabel,
    this.canFork = false,
    this.canAcquireReadOnly = false,
    this.canAcquireEditable = false,
    this.canAcquireDurable = false,
    this.canUseApi = false,
    this.derivativeUnavailable,
    this.apiUnavailable,
  });

  final String derivativeLabel;
  final String apiLabel;
  final bool canFork;
  final bool canAcquireReadOnly;
  final bool canAcquireEditable;

  /// Whether the fixed source revision is eligible to enter durable planning.
  final bool canAcquireDurable;
  final bool canUseApi;
  final AssetUnavailableState? derivativeUnavailable;
  final AssetUnavailableState? apiUnavailable;
}

class LinkedAssetSummary {
  const LinkedAssetSummary({
    required this.id,
    required this.type,
    required this.title,
    required this.relation,
    this.ownerUserId,
    this.slug,
    this.revisionId,
    this.coverUrl,
    this.skillBinding,
    this.unavailable,
  });

  final String id;
  final PublishableAssetType type;
  final String title;
  final LinkedAssetRelation relation;
  final String? ownerUserId;
  final String? slug;
  final String? revisionId;
  final String? coverUrl;
  final SkillBindingConfiguration? skillBinding;
  final AssetUnavailableState? unavailable;
}

enum LinkedAssetRelation {
  embedded('Embedded asset'),
  reference('Referenced asset'),
  characterSkill('Character skill'),
  exclusiveCompanion('Exclusive companion'),
  boundCharacter('Bound character'),
  sharedCharacter('Shared character'),
  boundCharacterCard('Bound character card'),
  sharedWorldview('Shared worldview'),
  linkedLorebook('Linked lorebook'),
  linkedLive2dPackage('Linked Live2D package');

  const LinkedAssetRelation(this.displayLabel);

  final String displayLabel;
}

class AssetContributorSummary {
  const AssetContributorSummary({
    required this.id,
    required this.displayName,
    required this.role,
  });

  final String id;
  final String displayName;
  final AssetContributorRole role;
}

enum AssetContributorRole {
  owner('Owner'),
  originalCreator('Original creator'),
  collaborator('Collaborator'),
  adopter('Adopter');

  const AssetContributorRole(this.displayLabel);

  final String displayLabel;

  bool get isOwner => this == owner || this == originalCreator;
}

class AssetReleaseSummary {
  const AssetReleaseSummary({
    required this.id,
    required this.versionLabel,
    required this.createdAt,
    required this.summary,
    this.isCurrent = false,
  });

  final String id;
  final String versionLabel;
  final DateTime createdAt;
  final String summary;
  final bool isCurrent;
}

class AssetCommentSummary {
  const AssetCommentSummary({
    required this.id,
    required this.author,
    required this.avatar,
    required this.date,
    required this.content,
    required this.likes,
    this.replies = const <AssetCommentReply>[],
  });

  final String id;
  final String author;
  final String avatar;
  final String date;
  final String content;
  final int likes;
  final List<AssetCommentReply> replies;
}

class AssetCommentReply {
  const AssetCommentReply({
    required this.author,
    required this.avatar,
    required this.date,
    required this.content,
  });

  final String author;
  final String avatar;
  final String date;
  final String content;
}

class AssetForkNode {
  const AssetForkNode({
    required this.id,
    required this.name,
    required this.creator,
    required this.avatar,
    required this.date,
    required this.forkCount,
    required this.stars,
    required this.licenseType,
    this.children = const <AssetForkNode>[],
  });

  final String id;
  final String name;
  final String creator;
  final String avatar;
  final String date;
  final int forkCount;
  final int stars;
  final String licenseType;
  final List<AssetForkNode> children;
}

/// Trusted publication-time author; resource ownership remains separate.
class AssetPublicationAuthor {
  const AssetPublicationAuthor({
    required this.kind,
    required this.id,
    required this.name,
    required this.avatar,
    required this.delegated,
  });

  factory AssetPublicationAuthor.fromJson(Map<String, dynamic> json) {
    if (!const ['user', 'ai', 'external'].contains(json['kind']) ||
        json['id'] is! String ||
        (json['kind'] != 'external' && (json['id'] as String).isEmpty) ||
        json['name'] is! String ||
        json['avatar'] is! String ||
        json['delegated'] is! bool ||
        (json['kind'] == 'external' &&
            (json['id'] != '' ||
                (json['name'] as String).trim().isEmpty ||
                json['avatar'] != '' ||
                json['delegated'] != false))) {
      throw const FormatException('Invalid asset publication author');
    }
    return AssetPublicationAuthor(
      kind: json['kind'] as String,
      id: json['id'] as String,
      name: json['name'] as String,
      avatar: json['avatar'] as String,
      delegated: json['delegated'] as bool,
    );
  }

  final String kind, id, name, avatar;
  final bool delegated;

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'id': id,
    'name': name,
    'avatar': avatar,
    'delegated': delegated,
  };
}

/// A source attribution explicitly confirmed at publication time.
class AssetPublicationSource {
  const AssetPublicationSource({
    required this.type,
    required this.assetId,
    required this.revisionId,
    required this.ownerUserId,
    required this.slug,
    required this.title,
    this.own = false,
    this.unavailable = false,
  });
  final PublishableAssetType type;
  final String assetId, revisionId, ownerUserId, slug, title;
  final bool own, unavailable;

  Map<String, dynamic> toJson() => unavailable
      ? {'unavailable': true}
      : {
          'asset_type': type.routeSegment,
          'repository_id': assetId,
          'revision_id': revisionId,
          'owner_user_id': ownerUserId,
          'slug': slug,
          'title': title,
        };

  static AssetPublicationSource? fromJson(Object? value) {
    if (value is! Map) return null;
    final unavailable = value['unavailable'] == true;
    if (unavailable) {
      return const AssetPublicationSource(
        type: PublishableAssetType.character,
        assetId: '',
        revisionId: '',
        ownerUserId: '',
        slug: '',
        title: '',
        unavailable: true,
      );
    }
    final type = PublishableAssetType.values
        .where((type) => type.routeSegment == value['asset_type'])
        .firstOrNull;
    if (!unavailable &&
        (type == null ||
            value['repository_id'] is! String ||
            value['revision_id'] is! String ||
            value['owner_user_id'] is! String ||
            value['slug'] is! String)) {
      throw const FormatException('Publication source is incomplete');
    }
    return AssetPublicationSource(
      type: type ?? PublishableAssetType.character,
      assetId: value['repository_id'] as String? ?? '',
      revisionId: value['revision_id'] as String? ?? '',
      ownerUserId: value['owner_user_id'] as String? ?? '',
      slug: value['slug'] as String? ?? '',
      title: value['title'] as String? ?? '',
      own: value['own'] == true,
      unavailable: unavailable,
    );
  }
}

class SquareAssetSummary {
  const SquareAssetSummary({
    required this.id,
    required this.type,
    required this.title,
    required this.creatorName,
    required this.summary,
    required this.currentVersion,
    required this.updatedAt,
    this.creatorUserId,
    this.author,
    this.slug,
    this.coverUrl,
    this.avatarUrl,
    this.tags = const <String>[],
    this.stats = const AssetStats(),
    this.permission = const AssetPermissionSummary(
      derivativeLabel: 'Fork unavailable',
      apiLabel: 'API unavailable',
    ),
    this.dataSource = PublishableAssetDataSource.publishedCatalog,
    this.linkedAssets = const <LinkedAssetSummary>[],
    this.isFeatured = false,
    this.detailUnavailable,
  });

  final String id;
  final PublishableAssetType type;
  final String title;
  final String creatorName;
  final String? creatorUserId;
  final AssetPublicationAuthor? author;
  final String? slug;
  final String summary;
  final String currentVersion;
  final DateTime updatedAt;
  final String? coverUrl;
  final String? avatarUrl;
  final List<String> tags;
  final AssetStats stats;
  final AssetPermissionSummary permission;
  final PublishableAssetDataSource dataSource;
  final List<LinkedAssetSummary> linkedAssets;
  final bool isFeatured;
  final AssetUnavailableState? detailUnavailable;
}

enum AssetReadFieldState { unloaded, empty, value, restricted }

class PublishedAssetDetail {
  PublishedAssetDetail({
    required this.id,
    required this.type,
    required this.title,
    required this.ownerUserId,
    required this.creatorName,
    required this.summary,
    required this.description,
    required this.visibility,
    required this.reviewStatus,
    required this.currentVersion,
    required this.updatedAt,
    required this.overview,
    this.slug,
    this.draftId,
    this.author,
    this.coverUrl,
    this.avatarUrl,
    this.tags = const <String>[],
    this.stats = const AssetStats(),
    this.permission = const AssetPermissionSummary(
      derivativeLabel: 'Fork unavailable',
      apiLabel: 'API unavailable',
    ),
    this.dataSource = PublishableAssetDataSource.publishedCatalog,
    this.linkedAssets = const <LinkedAssetSummary>[],
    this.contributors = const <AssetContributorSummary>[],
    this.releases = const <AssetReleaseSummary>[],
    this.comments = const <AssetCommentSummary>[],
    this.forkTree,
    this.latestRevisionId,
    this.sourceAttribution,
    this.publicationSource,
    this.language = '',
    this.derivativePolicy,
    this.packageAccessPolicy,
    this.policyVersion,
    this.packageProfile = PublishedPackageProfile.full,
    this.bodyLoaded = true,
    Set<String>? loadedContentFields,
  }) : loadedContentFields = loadedContentFields == null
           ? null
           : Set.unmodifiable(loadedContentFields) {
    if (!_overviewMatchesType(type, overview)) {
      throw ArgumentError.value(
        overview,
        'overview',
        'PublishedAssetDetail.type must match overview projection subtype.',
      );
    }
  }

  final String id;
  final PublishableAssetType type;
  final String title;
  final String ownerUserId;
  final String creatorName;
  final AssetPublicationAuthor? author;
  final String? slug;

  /// The owner's mutable catalog address, never a repository id or slug.
  final String? draftId;
  final String summary;
  final String description;
  final PublishableAssetVisibility visibility;
  final PublishableAssetReviewStatus reviewStatus;
  final String currentVersion;
  final DateTime updatedAt;
  final AssetOverviewProjection overview;
  final String? coverUrl;
  final String? avatarUrl;
  final List<String> tags;
  final AssetStats stats;
  final AssetPermissionSummary permission;
  final PublishableAssetDataSource dataSource;
  final List<LinkedAssetSummary> linkedAssets;
  final List<AssetContributorSummary> contributors;
  final List<AssetReleaseSummary> releases;
  final List<AssetCommentSummary> comments;
  final AssetForkNode? forkTree;
  final String? latestRevisionId;
  final String? sourceAttribution;
  final AssetPublicationSource? publicationSource;
  final String language;
  final AssetDerivativePolicy? derivativePolicy;
  final AssetPackageAccessPolicy? packageAccessPolicy;
  final int? policyVersion;

  /// Which package profile backed this detail's body fields.
  ///
  /// Defaults to [PublishedPackageProfile.full] because every non-catalog
  /// source (local draft, fork preparation, tests) materializes the complete
  /// body; only the published-catalog read can degrade it, and it sets this
  /// explicitly from the caller's package capabilities.
  final PublishedPackageProfile packageProfile;

  /// Summary reads have not fetched body fields, even when access is granted.
  /// Local drafts and explicit editor imports contain their complete body.
  final bool bodyLoaded;
  final Set<String>? loadedContentFields;

  AssetReadFieldState fieldState(String field, Object? value) {
    if (!bodyLoaded) {
      return packageProfile == PublishedPackageProfile.none
          ? AssetReadFieldState.restricted
          : AssetReadFieldState.unloaded;
    }
    if (packageProfile.isBodyWithheld &&
        !(loadedContentFields?.contains(field) ?? false)) {
      return AssetReadFieldState.restricted;
    }
    return value == null || value == '' || (value is Iterable && value.isEmpty)
        ? AssetReadFieldState.empty
        : AssetReadFieldState.value;
  }

  /// Rebuilds the detail with selected editable fields replaced while the
  /// "publish envelope" (id/slug/owner/stats/releases/reviewStatus/...) is
  /// preserved. Reuses the primary constructor so the overview<->type
  /// validation stays intact.
  PublishedAssetDetail copyWith({
    AssetOverviewProjection? overview,
    String? coverUrl,
    String? avatarUrl,
    List<LinkedAssetSummary>? linkedAssets,
    String? title,
    String? summary,
    String? description,
    List<String>? tags,
    String? currentVersion,
    PublishableAssetVisibility? visibility,
    AssetDerivativePolicy? derivativePolicy,
    AssetPackageAccessPolicy? packageAccessPolicy,
    int? policyVersion,
    PublishedPackageProfile? packageProfile,
    DateTime? updatedAt,
    bool? bodyLoaded,
    Set<String>? loadedContentFields,
  }) {
    return PublishedAssetDetail(
      id: id,
      type: type,
      title: title ?? this.title,
      ownerUserId: ownerUserId,
      creatorName: creatorName,
      author: author,
      summary: summary ?? this.summary,
      description: description ?? this.description,
      visibility: visibility ?? this.visibility,
      reviewStatus: reviewStatus,
      currentVersion: currentVersion ?? this.currentVersion,
      updatedAt: updatedAt ?? this.updatedAt,
      overview: overview ?? this.overview,
      slug: slug,
      draftId: draftId,
      coverUrl: coverUrl ?? this.coverUrl,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      tags: tags ?? this.tags,
      stats: stats,
      permission: permission,
      dataSource: dataSource,
      linkedAssets: linkedAssets ?? this.linkedAssets,
      contributors: contributors,
      releases: releases,
      comments: comments,
      forkTree: forkTree,
      latestRevisionId: latestRevisionId,
      sourceAttribution: sourceAttribution,
      publicationSource: publicationSource,
      language: language,
      derivativePolicy: derivativePolicy ?? this.derivativePolicy,
      packageAccessPolicy: packageAccessPolicy ?? this.packageAccessPolicy,
      policyVersion: policyVersion ?? this.policyVersion,
      packageProfile: packageProfile ?? this.packageProfile,
      bodyLoaded: bodyLoaded ?? this.bodyLoaded,
      loadedContentFields: loadedContentFields ?? this.loadedContentFields,
    );
  }

  static bool _overviewMatchesType(
    PublishableAssetType type,
    AssetOverviewProjection overview,
  ) {
    return switch (type) {
      PublishableAssetType.character =>
        overview is CharacterAssetOverviewProjection,
      PublishableAssetType.worldbook =>
        overview is WorldbookAssetOverviewProjection,
      PublishableAssetType.live2d => overview is Live2dAssetOverviewProjection,
      PublishableAssetType.skill => overview is SkillAssetOverviewProjection,
      PublishableAssetType.collection =>
        overview is CollectionAssetOverviewProjection,
    };
  }
}

class AssetDraft {
  const AssetDraft({
    required this.assetId,
    required this.type,
    required this.draftId,
    required this.isOwnerEditable,
    this.dataSource = PublishableAssetDataSource.localDraft,
    this.sourceRevisionId,
    this.unavailable,
  });

  final String assetId;
  final PublishableAssetType type;
  final String draftId;
  final bool isOwnerEditable;
  final PublishableAssetDataSource dataSource;
  final String? sourceRevisionId;
  final AssetUnavailableState? unavailable;

  bool get canEdit => isOwnerEditable && unavailable == null;
}

enum ImportResultStatus {
  parsed(label: 'Parsed'),
  partial(label: 'Needs Review'),
  failed(label: 'Failed'),
  unsupported(label: 'Unsupported');

  const ImportResultStatus({required this.label});

  final String label;
}

class ImportRecognizedField {
  const ImportRecognizedField({required this.label, required this.value});

  final String label;
  final String value;
}

class ImportResult {
  const ImportResult({
    required this.id,
    required this.type,
    required this.fileName,
    required this.status,
    required this.summary,
    this.fileSizeLabel,
    this.recognizedFields = const <ImportRecognizedField>[],
    this.missingRequiredFields = const <String>[],
    this.warnings = const <String>[],
    this.dataSource = PublishableAssetDataSource.importPreview,
    this.unavailable,
  });

  final String id;
  final PublishableAssetType type;
  final String fileName;
  final String? fileSizeLabel;
  final ImportResultStatus status;
  final String summary;
  final List<ImportRecognizedField> recognizedFields;
  final List<String> missingRequiredFields;
  final List<String> warnings;
  final PublishableAssetDataSource dataSource;
  final AssetUnavailableState? unavailable;

  bool get canCreateDraft {
    final hasParsedPayload =
        status == ImportResultStatus.parsed ||
        status == ImportResultStatus.partial;
    return hasParsedPayload &&
        missingRequiredFields.isEmpty &&
        unavailable == null;
  }
}

class RevisionSummary {
  const RevisionSummary({
    required this.id,
    required this.versionLabel,
    required this.editorName,
    required this.createdAt,
    required this.summary,
    this.revisionNumber,
    this.changedFieldCount,
    this.dataSource = PublishableAssetDataSource.publishedCatalog,
    this.isCurrent = false,
    this.isLatest = false,
  });

  final String id;
  final String versionLabel;
  final String editorName;
  final DateTime createdAt;
  final String summary;
  final int? revisionNumber;

  /// Present only when a business diff was explicitly computed.
  final int? changedFieldCount;
  final PublishableAssetDataSource dataSource;
  final bool isCurrent;
  final bool isLatest;
}

enum BusinessDiffChangeType {
  added(label: 'Added'),
  removed(label: 'Removed'),
  modified(label: 'Modified'),
  unchanged(label: 'Unchanged');

  const BusinessDiffChangeType({required this.label});

  final String label;
}

class BusinessDiffEntry {
  const BusinessDiffEntry({
    required this.label,
    required this.changeType,
    this.beforeValue,
    this.afterValue,
  });

  final String label;
  final BusinessDiffChangeType changeType;
  final String? beforeValue;
  final String? afterValue;
}

class BusinessDiffSection {
  const BusinessDiffSection({required this.title, required this.entries});

  final String title;
  final List<BusinessDiffEntry> entries;
}

class BusinessDiff {
  const BusinessDiff({
    required this.assetType,
    required this.fromRevisionId,
    required this.toRevisionId,
    required this.fromVersionLabel,
    required this.toVersionLabel,
    required this.sections,
    this.dataSource = PublishableAssetDataSource.publishedCatalog,
    this.restoreUnavailable,
  });

  final PublishableAssetType assetType;
  final String fromRevisionId;
  final String toRevisionId;
  final String fromVersionLabel;
  final String toVersionLabel;
  final List<BusinessDiffSection> sections;
  final PublishableAssetDataSource dataSource;
  final AssetUnavailableState? restoreUnavailable;

  int get changeCount {
    return sections.fold<int>(
      0,
      (total, section) =>
          total +
          section.entries
              .where(
                (entry) => entry.changeType != BusinessDiffChangeType.unchanged,
              )
              .length,
    );
  }
}

enum LinkedAssetForkMode {
  copy(label: 'Copy'),
  link(label: 'Link'),
  omit(label: 'Omit');

  const LinkedAssetForkMode({required this.label});

  final String label;
}

/// Lifecycle status of a suggestion (改良建议), mirroring the backend
/// `isValidSuggestionStatus` set. [unknown] is a forward-compat fallback for any
/// status string the client does not recognize; it is never sent to the server.
enum SuggestionStatus {
  open(wire: 'open', label: '待处理'),
  adopted(wire: 'adopted', label: '已采纳'),
  rejected(wire: 'rejected', label: '已拒绝'),
  withdrawn(wire: 'withdrawn', label: '已撤回'),
  superseded(wire: 'superseded', label: '已过期'),
  unknown(wire: '', label: '未知');

  const SuggestionStatus({required this.wire, required this.label});

  final String wire;
  final String label;

  static SuggestionStatus fromWire(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    for (final status in SuggestionStatus.values) {
      if (status != SuggestionStatus.unknown && status.wire == normalized) {
        return status;
      }
    }
    return SuggestionStatus.unknown;
  }
}

/// One suggestion targeting a base asset, mirroring the backend `SuggestionView`
/// JSON. Used for both the list rows and the detail view (the shape is
/// identical; the detail view additionally renders the proposal↔base diff read
/// separately through [PublishedAssetCatalogRepository.loadBusinessDiff]).
class SuggestionSummary {
  const SuggestionSummary({
    required this.suggestionId,
    required this.baseContentItemId,
    required this.proposalContentItemId,
    required this.proposalRevisionId,
    required this.authorUserId,
    required this.title,
    required this.body,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.targetHeadAtOpen,
    this.adoptedRevisionId,
    this.decidedBy,
    this.decidedAt,
    this.correlationKey,
  });

  final String suggestionId;
  final String baseContentItemId;
  final String proposalContentItemId;
  final String proposalRevisionId;
  final String authorUserId;
  final String title;
  final String body;
  final SuggestionStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? targetHeadAtOpen;
  final String? adoptedRevisionId;
  final String? decidedBy;
  final DateTime? decidedAt;
  final String? correlationKey;
}

/// Result of adopting a suggestion, mirroring the backend
/// `AdoptSuggestionResult` JSON. The squash-merge materializes the proposal as a
/// new revision on the base content item; [revisionId]/[revisionNumber] identify
/// that new base revision, and [status] is the suggestion's post-decision state.
class AdoptSuggestionResult {
  const AdoptSuggestionResult({
    required this.suggestionId,
    required this.revisionId,
    required this.revisionNumber,
    required this.manifestId,
    required this.status,
  });

  final String suggestionId;
  final String revisionId;
  final int revisionNumber;
  final String manifestId;
  final SuggestionStatus status;
}

class ForkLinkedAssetChoice {
  const ForkLinkedAssetChoice({
    required this.asset,
    required this.mode,
    this.canChange = true,
    this.unavailable,
  });

  final LinkedAssetSummary asset;
  final LinkedAssetForkMode mode;
  final bool canChange;
  final AssetUnavailableState? unavailable;
}
