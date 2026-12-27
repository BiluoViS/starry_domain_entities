import 'media_asset_address.dart';
import 'media_occurrence_projection.dart';

/// Typed media reference shared by presentation, editing and Dart hosts.
///
/// Separate persisted references from temporary media produced by an editor.
sealed class AppMediaSource {
  const AppMediaSource();

  factory AppMediaSource.network(String url) = AppMediaNetworkSource;
  factory AppMediaSource.asset(String path) = AppMediaAssetSource;
  factory AppMediaSource.localFile(String path) = AppMediaLocalFileSource;
  factory AppMediaSource.assetRef(String ref) =>
      AppMediaAssetRefSource(ref, address: MediaAssetAddress.tryParse(ref));
  factory AppMediaSource.content(String contentHash) = AppMediaContentSource;

  static String profileContentRef(String hash) => 'profile-media:$hash';

  /// The editor boundary also accepts inline bytes, browser picker objects and
  /// non-image local files. Remote documents use [parseRemote] instead.
  static AppMediaSource? parseEditorInput(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri?.scheme == 'data' || uri?.scheme == 'blob') {
      return AppMediaSource.localFile(value);
    }
    final parsed = parse(value);
    if (parsed != null) return parsed;
    if (uri == null || uri.hasScheme) return null;
    return AppMediaSource.localFile(value);
  }

  /// Picker and crop results can be browser blobs or inline image bytes. Keep
  /// those on the local preview path; remote rendering does not accept them.
  static AppMediaSource? parseDraftPreview(String? raw) {
    final value = (raw ?? '').trim();
    return _draftPreviewScheme.hasMatch(value)
        ? AppMediaSource.localFile(value)
        : parse(value);
  }

  static final _draftPreviewScheme = RegExp(
    r'^(?:data:image/|blob:)',
    caseSensitive: false,
  );

  /// Remote content cannot request filesystem paths or device-local CAS bytes.
  /// Relative URLs require an explicit HTTP origin; they never become files.
  static AppMediaSource? parseRemote(String? raw, {Uri? baseUri}) {
    final value = (raw ?? '').trim();
    final uri = Uri.tryParse(value);
    if (value.isEmpty || uri == null || value.contains('\\')) return null;
    if (uri.hasScheme && uri.scheme != 'http' && uri.scheme != 'https') {
      return null;
    }
    if (uri.userInfo.isNotEmpty) return null;
    final source = parse(value);
    if (source is AppMediaNetworkSource) return source;
    if (uri.hasScheme) return null;
    if (source is AppMediaAssetSource || source is AppMediaAssetRefSource) {
      // Uri parsing normalizes dot segments; inspect the original path first.
      String path;
      try {
        path = Uri.decodeComponent(value.split(RegExp(r'[?#]')).first);
      } on FormatException catch (_) {
        return null;
      }
      final segments = path.replaceAll('\\', '/').split('/');
      if (segments.any((part) => part == '..' || part == '.')) {
        return null;
      }
      return source;
    }
    if (source is AppMediaContentSource ||
        value.startsWith('/') ||
        baseUri == null ||
        (baseUri.scheme != 'https' && baseUri.scheme != 'http') ||
        baseUri.host.isEmpty ||
        baseUri.userInfo.isNotEmpty) {
      return null;
    }
    return parseRemote(baseUri.resolveUri(uri).toString());
  }

  static AppMediaSource? parse(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return null;

    final lower = value.toLowerCase();

    final canonicalAssetId = parseCanonicalAssetUri(value);
    if (canonicalAssetId != null) {
      return AppMediaAssetRefSource('asset://$canonicalAssetId');
    }

    const profilePrefix = 'profile-media:';
    if (lower.startsWith(profilePrefix)) {
      final hash = lower.substring(profilePrefix.length);
      return _contentHash.hasMatch(hash)
          ? AppMediaContentSource(hash, inProfileLibrary: true)
          : null;
    }
    // Checked before every path heuristic below. A sha256 is 64 hex characters
    // with no separator and no extension, so it would otherwise fall through to
    // `_looksLikeRelativeLocalPath` and be classified as a bare filename — and a
    // path is exactly what a content address is not.
    if (_contentHash.hasMatch(value)) {
      return AppMediaSource.content(lower);
    }
    if (lower.startsWith('data:') ||
        lower.startsWith('blob:') ||
        lower.startsWith('ftp:') ||
        lower.startsWith('chrome:') ||
        lower.startsWith('about:')) {
      return null;
    }

    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      final uri = Uri.tryParse(value);
      if (uri == null || uri.host.trim().isEmpty) return null;
      return AppMediaSource.network(value);
    }

    if (value.startsWith('//')) {
      final uri = Uri.tryParse('https:$value');
      if (uri == null || uri.host.trim().isEmpty) return null;
      return AppMediaSource.network('https:$value');
    }

    if (value.startsWith('assets/')) {
      return AppMediaSource.asset(value);
    }

    if (lower.startsWith('file://') || _windowsDrivePath.hasMatch(value)) {
      return AppMediaSource.localFile(value);
    }

    if (value.startsWith('/')) {
      return _isBackendAbsolutePath(value)
          ? AppMediaSource.assetRef(value)
          : AppMediaSource.localFile(value);
    }

    if (_looksLikeAssetRef(value)) {
      return AppMediaSource.assetRef(value);
    }

    if (Uri.tryParse(value)?.hasScheme ?? true) return null;

    if (_looksLikeRelativeLocalPath(value)) {
      return AppMediaSource.localFile(value);
    }

    return null;
  }

  static final RegExp _windowsDrivePath = RegExp(r'^[A-Za-z]:[\\/]');
  static final RegExp _fileIdHex = RegExp(r'^[0-9a-fA-F]{32}$');

  /// A sha256 content address: 64 hex characters, exactly.
  ///
  /// Anchored and length-exact so it cannot collide with [_fileIdHex], which
  /// matches the 32-character legacy file id. The two families are the same
  /// alphabet and differ only in length, so a loose pattern would route CAS
  /// bytes at the server resolver and legacy ids at the local store — each
  /// failing in a way that looks like missing media rather than a misroute.
  static final RegExp _contentHash = RegExp(r'^[0-9a-fA-F]{64}$');
  static final RegExp _fileIdDashed = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool _isBackendAbsolutePath(String value) {
    final lower = value.toLowerCase();
    return lower.startsWith('/v1/') ||
        lower.startsWith('/api/') ||
        lower.startsWith('/static/') ||
        lower.startsWith('/uploads/') ||
        lower.startsWith('/storage/');
  }

  static bool _looksLikeAssetRef(String value) {
    final normalized = value.replaceAll('\\', '/');
    if (_fileIdHex.hasMatch(value) || _fileIdDashed.hasMatch(value)) {
      return true;
    }
    return normalized.startsWith('v1/u/');
  }

  static bool _looksLikeRelativeLocalPath(String value) {
    final normalized = value.replaceAll('\\', '/');
    return normalized.startsWith('./') ||
        normalized.startsWith('../') ||
        normalized.contains('/') ||
        RegExp(
          r'\.(png|jpe?g|webp|gif|bmp|heic|heif|avif|svg)$',
          caseSensitive: false,
        ).hasMatch(normalized);
  }
}

final class AppMediaNetworkSource extends AppMediaSource {
  const AppMediaNetworkSource(this.url);

  final String url;

  @override
  bool operator ==(Object other) =>
      other is AppMediaNetworkSource && other.url == url;

  @override
  int get hashCode => Object.hash(AppMediaNetworkSource, url);
}

final class AppMediaAssetSource extends AppMediaSource {
  const AppMediaAssetSource(this.path);

  final String path;

  @override
  bool operator ==(Object other) =>
      other is AppMediaAssetSource && other.path == path;

  @override
  int get hashCode => Object.hash(AppMediaAssetSource, path);
}

final class AppMediaLocalFileSource extends AppMediaSource {
  const AppMediaLocalFileSource(this.path);

  final String path;

  @override
  bool operator ==(Object other) =>
      other is AppMediaLocalFileSource && other.path == path;

  @override
  int get hashCode => Object.hash(AppMediaLocalFileSource, path);
}

final class AppMediaAssetRefSource extends AppMediaSource {
  const AppMediaAssetRefSource(this.ref, {this.address});

  final String ref;

  /// First-party object/slot or immutable revision-file identity. The caller
  /// still verifies the configured origin and current access before reading.
  final MediaAssetAddress? address;

  @override
  bool operator ==(Object other) =>
      other is AppMediaAssetRefSource && other.ref == ref;

  @override
  int get hashCode => Object.hash(AppMediaAssetRefSource, ref);
}

/// Bytes held in the content-addressed store, named by their sha256.
///
/// Distinct from [AppMediaLocalFileSource] because there is no path to give:
/// the CAS addresses blobs by hash and deliberately exposes no filesystem
/// location, since a path is not an identity and the previous
/// `localPath`-in-the-row design is what made assets impossible to share or to
/// reattach after a reinstall.
///
/// Distinct from [AppMediaAssetRefSource] because that one names a *server*
/// object to be resolved into a URL, while these bytes are already on the
/// device and readable offline.
final class AppMediaContentSource extends AppMediaSource {
  const AppMediaContentSource(
    this.contentHash, {
    this.inProfileLibrary = false,
  });

  final String contentHash;
  final bool inProfileLibrary;

  @override
  bool operator ==(Object other) =>
      other is AppMediaContentSource &&
      other.contentHash == contentHash &&
      other.inProfileLibrary == inProfileLibrary;

  @override
  int get hashCode =>
      Object.hash(AppMediaContentSource, contentHash, inProfileLibrary);
}
