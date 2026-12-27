/// Canonical M0 v4.1 per-occurrence media projection model.
///
/// Write-side bindings are keyed by the three-tuple
/// `(revisionId, documentKey, occurrenceKey)`. Read-time display projections
/// extend that key with `spec` into `(revisionId, documentKey, occurrenceKey, spec)`.
final RegExp _canonicalAssetUuidPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Parses a canonical `asset://<uuid>` URI and returns the normalized lowercase
/// UUID, or `null` if [raw] is not a valid canonical asset URI.
String? parseCanonicalAssetUri(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return null;
  if (!value.toLowerCase().startsWith('asset://')) return null;
  final candidate = value.substring('asset://'.length);
  if (!_canonicalAssetUuidPattern.hasMatch(candidate)) return null;
  return candidate.toLowerCase();
}

/// Formats a canonical `asset://<uuid>` URI from [assetId].
String formatCanonicalAssetUri(String assetId) {
  final normalized = assetId.trim().toLowerCase();
  if (!_canonicalAssetUuidPattern.hasMatch(normalized)) {
    throw FormatException('Invalid canonical asset_id: $assetId');
  }
  return 'asset://$normalized';
}

/// Read-time projection of a single spec under `(revisionId, documentKey, occurrenceKey, spec)`.
///
/// Public specs carry [url] and [publicationId] and NEVER carry [fileRef] or
/// `requiresGrant == true`. Private specs carry [fileRef] and `requiresGrant == true`
/// and NEVER carry [url] or [publicationId].
final class MediaOccurrenceSpec {
  MediaOccurrenceSpec({
    required this.spec,
    required this.visibility,
    required this.mime,
    required this.sha256,
    required this.byteSize,
    required this.width,
    required this.height,
    this.url,
    this.publicationId,
    this.fileRef,
    this.requiresGrant = false,
  }) {
    if (spec.trim().isEmpty) {
      throw const FormatException('MediaOccurrenceSpec.spec must not be empty');
    }
    if (visibility == 'public') {
      if ((url ?? '').trim().isEmpty) {
        throw const FormatException('Public spec must provide url');
      }
      if (fileRef != null && fileRef!.trim().isNotEmpty) {
        throw const FormatException('Public spec must not carry file_ref');
      }
      if (requiresGrant) {
        throw const FormatException('Public spec must not require grant');
      }
    } else if (visibility == 'private') {
      if ((fileRef ?? '').trim().isEmpty || !requiresGrant) {
        throw const FormatException(
          'Private spec must provide file_ref and requires_grant=true',
        );
      }
      if ((url ?? '').trim().isNotEmpty ||
          (publicationId ?? '').trim().isNotEmpty) {
        throw const FormatException(
          'Private spec must not carry public url or publication_id',
        );
      }
    } else {
      throw FormatException('Unsupported spec visibility: $visibility');
    }
  }

  factory MediaOccurrenceSpec.fromJson(Map<String, Object?> json) {
    return MediaOccurrenceSpec(
      spec: (json['spec'] as String?) ?? '',
      visibility: (json['visibility'] as String?) ?? '',
      mime: (json['mime'] as String?) ?? '',
      sha256: (json['sha256'] as String?) ?? '',
      byteSize: (json['byte_size'] as num?)?.toInt() ?? 0,
      width: (json['width'] as num?)?.toInt() ?? 0,
      height: (json['height'] as num?)?.toInt() ?? 0,
      url: json['url'] as String?,
      publicationId: json['publication_id'] as String?,
      fileRef: json['file_ref'] as String?,
      requiresGrant: (json['requires_grant'] as bool?) ?? false,
    );
  }

  final String spec;
  final String visibility;
  final String mime;
  final String sha256;
  final int byteSize;
  final int width;
  final int height;
  final String? url;
  final String? publicationId;
  final String? fileRef;
  final bool requiresGrant;

  bool get isPublic => visibility == 'public';
  bool get isPrivate => visibility == 'private';

  Map<String, Object?> toJson() => {
    'spec': spec,
    'visibility': visibility,
    'mime': mime,
    'sha256': sha256,
    'byte_size': byteSize,
    'width': width,
    'height': height,
    if (url != null) 'url': url,
    if (publicationId != null) 'publication_id': publicationId,
    if (fileRef != null) 'file_ref': fileRef,
    if (requiresGrant) 'requires_grant': requiresGrant,
  };
}

/// Read-time projection entry for one `(revisionId, documentKey, occurrenceKey)`.
final class MediaOccurrenceProjection {
  MediaOccurrenceProjection({
    required this.revisionId,
    required this.documentKey,
    required this.occurrenceKey,
    required this.visible,
    this.entryId,
    this.position,
    Map<String, MediaOccurrenceSpec> specs = const {},
  }) : specs = Map.unmodifiable(specs) {
    if (revisionId.trim().isEmpty ||
        documentKey.trim().isEmpty ||
        occurrenceKey.trim().isEmpty) {
      throw const FormatException(
        'revision_id, document_key, and occurrence_key are required',
      );
    }
    if ((entryId == null) != (position == null)) {
      throw const FormatException(
        'entry_id and position must be both set or both null',
      );
    }
    if (!visible && this.specs.isNotEmpty) {
      throw const FormatException(
        'Invisible media occurrence must not expose specs',
      );
    }
  }

  factory MediaOccurrenceProjection.fromJson(Map<String, Object?> json) {
    final rawSpecs = (json['specs'] as Map?)?.cast<String, Object?>() ?? const {};
    final parsedSpecs = <String, MediaOccurrenceSpec>{};
    for (final entry in rawSpecs.entries) {
      final value = (entry.value as Map).cast<String, Object?>();
      parsedSpecs[entry.key] = MediaOccurrenceSpec.fromJson({
        'spec': entry.key,
        ...value,
      });
    }
    return MediaOccurrenceProjection(
      revisionId: (json['revision_id'] as String?) ?? '',
      documentKey: (json['document_key'] as String?) ?? '',
      occurrenceKey: (json['occurrence_key'] as String?) ?? '',
      visible: (json['visible'] as bool?) ?? false,
      entryId: json['entry_id'] as String?,
      position: (json['position'] as num?)?.toInt(),
      specs: parsedSpecs,
    );
  }

  final String revisionId;
  final String documentKey;
  final String occurrenceKey;
  final bool visible;
  final String? entryId;
  final int? position;
  final Map<String, MediaOccurrenceSpec> specs;

  /// Composite lookup key `(documentKey, occurrenceKey)` preventing collisions
  /// across multi-file Skill documents (e.g. `SKILL.md:md:0` vs `references/guide.md:md:0`).
  String get compositeKey => '$documentKey::$occurrenceKey';

  Map<String, Object?> toJson() => {
    'revision_id': revisionId,
    'document_key': documentKey,
    'occurrence_key': occurrenceKey,
    'visible': visible,
    if (entryId != null) 'entry_id': entryId,
    if (position != null) 'position': position,
    'specs': {
      for (final entry in specs.entries) entry.key: entry.value.toJson(),
    },
  };
}

/// Collection of per-occurrence projections indexed by `(documentKey, occurrenceKey)`.
final class MediaMapProjection {
  MediaMapProjection(Iterable<MediaOccurrenceProjection> entries)
    : _byKey = Map.unmodifiable({
        for (final entry in entries) entry.compositeKey: entry,
      });

  factory MediaMapProjection.fromJsonList(List<Object?> items) {
    return MediaMapProjection(
      items.map(
        (raw) => MediaOccurrenceProjection.fromJson(
          (raw as Map).cast<String, Object?>(),
        ),
      ),
    );
  }

  final Map<String, MediaOccurrenceProjection> _byKey;

  Iterable<MediaOccurrenceProjection> get entries => _byKey.values;
  int get length => _byKey.length;

  MediaOccurrenceProjection? lookup(String documentKey, String occurrenceKey) =>
      _byKey['$documentKey::$occurrenceKey'];

  MediaOccurrenceSpec? lookupSpec(
    String documentKey,
    String occurrenceKey,
    String spec,
  ) => lookup(documentKey, occurrenceKey)?.specs[spec];
}