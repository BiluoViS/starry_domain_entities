import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
  const asset = '12345678-1234-4234-8234-123456789abc';
  const revision = '22345678-1234-4234-8234-123456789abc';
  const file = '32345678-1234-4234-8234-123456789abc';
  const current = '/api/v1/starry/assets/$asset/media/main';
  const published =
      '/api/v1/assets/character/owner/resource/revisions/$revision/files/$file/media/main';

  test(
    'current slots and immutable published files carry different identities',
    () {
      final cover = AppMediaSource.parse(current) as AppMediaAssetRefSource;
      expect(
        cover.address,
        const CurrentAssetMediaAddress(assetId: asset, slot: 'media/main'),
      );
      final media = AppMediaSource.parse(published) as AppMediaAssetRefSource;
      expect(
        media.address,
        const RevisionFileMediaAddress(
          resourceType: 'character',
          ownerId: 'owner',
          resourceId: 'resource',
          revisionId: revision,
          fileId: file,
        ),
      );
      expect(
        MediaAssetAddress.tryParse('$published?signature=rotated'),
        isNull,
      );
      expect(
        MediaAssetAddress.tryParse(
          published.replaceFirst('/owner/', '/other/'),
        ),
        isNot(media.address),
      );
      expect(
        MediaAssetAddress.tryParse(published.replaceFirst(revision, asset)),
        isNot(media.address),
      );
      expect(
        MediaAssetAddress.tryParse(published.replaceFirst(file, asset)),
        isNot(media.address),
      );
    },
  );

  test(
    'retired owner selectors are not valid identities, and raw actions are exact',
    () {
      for (final path in [
        '/api/v1/starry/assets/$asset/cover',
        '/api/v1/starry/assets/$asset/redirect',
        '/api/v1/starry/assets/$asset/profile-image',
        '/api/v1/starry/assets/$asset/download?x=1',
        '/api/v1/starry/assets/invalid/download',
      ]) {
        expect(MediaAssetAddress.tryParse(path), isNull, reason: path);
      }
      expect(
        MediaAssetAddress.tryParse('/api/v1/starry/assets/$asset/download'),
        const CurrentAssetMediaAddress(assetId: asset, slot: 'download'),
      );
      expect(
        MediaAssetAddress.tryParse('/api/v1/starry/assets/$asset/original'),
        const CurrentAssetMediaAddress(assetId: asset, slot: 'original'),
      );
    },
  );

  test('an absolute external URL does not acquire first-party identity', () {
    expect(
      MediaAssetAddress.tryParse('https://third-party.test$current'),
      isNull,
    );
    expect(MediaAssetAddress.tryParse('//third-party.test$current'), isNull);
    expect(
      AppMediaSource.parse('https://third-party.test$current'),
      isA<AppMediaNetworkSource>(),
    );
  });

  test(
    'content hashes retain their library scope independently of byte identity',
    () {
      final hash = 'a' * 64;
      final local = AppMediaSource.parse(hash);
      final profile = AppMediaSource.parse(
        AppMediaSource.profileContentRef(hash),
      );
      expect(local, AppMediaSource.content(hash));
      expect(profile, AppMediaContentSource(hash, inProfileLibrary: true));
      expect(local, isNot(profile));
      expect(AppMediaSource.parse('profile-media:invalid'), isNull);
    },
  );

  test('only the editor boundary admits temporary byte and picker sources', () {
    for (final input in [
      'data:image/png;base64,AQID',
      'data:,%01%02%03',
      'blob:https://picker.test/selection',
    ]) {
      expect(
        AppMediaSource.parseEditorInput(input),
        isA<AppMediaLocalFileSource>(),
      );
      expect(AppMediaSource.parseRemote(input), isNull);
    }
    expect(
      AppMediaSource.parseEditorInput('bundle.zip'),
      isA<AppMediaLocalFileSource>(),
    );
    for (final input in [
      'javascript:private.png',
      'ftp://third-party.test/private.png',
      'unsupported:private.png',
    ]) {
      expect(AppMediaSource.parse(input), isNull);
      expect(AppMediaSource.parseEditorInput(input), isNull);
    }
  });

  test('official references never become local editor filenames', () {
    for (final input in [
      current,
      published,
      '0123456789abcdef0123456789abcdef',
      'v1/u/owner/avatar/0123456789abcdef0123456789abcdef/file.png',
    ]) {
      expect(
        AppMediaSource.parseEditorInput(input),
        isA<AppMediaAssetRefSource>(),
      );
    }
  });
}
