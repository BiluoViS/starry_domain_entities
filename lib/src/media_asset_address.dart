/// A first-party media address. This describes identity, never authorization.
///
/// Only relative API routes are parsed here. A host must validate an absolute
/// URL's service origin before passing its path to this boundary.
sealed class MediaAssetAddress {
  const MediaAssetAddress();

  static MediaAssetAddress? tryParse(String route) {
    final uri = Uri.tryParse(route);
    if (uri == null ||
        uri.hasScheme ||
        uri.hasAuthority ||
        !route.startsWith('/') ||
        uri.hasQuery ||
        uri.hasFragment ||
        route.contains('\\') ||
        uri.path != route) {
      return null;
    }
    final current = _current.firstMatch(route);
    if (current != null && current.end == route.length) {
      return CurrentAssetMediaAddress(
        assetId: current.group(1)!,
        slot: current.group(2)!,
      );
    }
    final revision = _revision.firstMatch(route);
    if (revision != null && revision.end == route.length) {
      return RevisionFileMediaAddress(
        resourceType: revision.group(1)!,
        ownerId: revision.group(2)!,
        resourceId: revision.group(3)!,
        revisionId: revision.group(4)!,
        fileId: revision.group(5)!,
      );
    }
    return null;
  }

  static const _uuid =
      r'[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}';
  static final _current = RegExp(
    '^/api/v1/starry/assets/($_uuid)/(media/main|original|download)\$',
  );
  static final _revision = RegExp(
    r'^/api/v1/assets/(character|worldbook|skill|collection)/([A-Za-z0-9_-]{1,80})/([A-Za-z0-9_-]{1,128})'
    '/revisions/($_uuid)/files/($_uuid)/(?:media/main|original)\$',
  );
}

/// A mutable slot on an asset. Its delivered content can change independently
/// of the address, so this address cannot be a blob cache key.
final class CurrentAssetMediaAddress extends MediaAssetAddress {
  const CurrentAssetMediaAddress({required this.assetId, required this.slot});

  final String assetId;
  final String slot;

  @override
  bool operator ==(Object other) =>
      other is CurrentAssetMediaAddress &&
      other.assetId == assetId &&
      other.slot == slot;

  @override
  int get hashCode => Object.hash(assetId, slot);
}

/// An immutable file in a published business revision.
///
/// The publishing owner, resource, revision and file remain independent of a
/// temporary delivery URL or the content hash of a display representation.
final class RevisionFileMediaAddress extends MediaAssetAddress {
  const RevisionFileMediaAddress({
    required this.resourceType,
    required this.ownerId,
    required this.resourceId,
    required this.revisionId,
    required this.fileId,
  });

  final String resourceType;
  final String ownerId;
  final String resourceId;
  final String revisionId;
  final String fileId;

  @override
  bool operator ==(Object other) =>
      other is RevisionFileMediaAddress &&
      other.resourceType == resourceType &&
      other.ownerId == ownerId &&
      other.resourceId == resourceId &&
      other.revisionId == revisionId &&
      other.fileId == fileId;

  @override
  int get hashCode =>
      Object.hash(resourceType, ownerId, resourceId, revisionId, fileId);
}
