import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
  test(
    'confirmed source pins a version and unavailable source reveals no identity',
    () {
      final source = AssetPublicationSource.fromJson({
        'asset_type': 'worldbook',
        'repository_id': 'source',
        'revision_id': 'version',
        'owner_user_id': 'owner',
        'slug': 'world',
        'title': 'World',
      })!;
      expect(source.type, PublishableAssetType.worldbook);
      expect(source.revisionId, 'version');
      expect(AssetPublicationSource.fromJson(source.toJson())!.title, 'World');
      final hidden = AssetPublicationSource.fromJson({
        ...source.toJson(),
        'unavailable': true,
      })!;
      expect(hidden.assetId, isEmpty);
      expect(hidden.title, isEmpty);
      expect(hidden.toJson(), {'unavailable': true});
      expect(AssetPublicationSource.fromJson(null), isNull);
    },
  );
  test(
    'publication author preserves AI identity and delegation in round trip',
    () {
      final raw = <String, dynamic>{
        'kind': 'ai',
        'id': 'approved-ai',
        'name': 'Historical author',
        'avatar': '',
        'delegated': true,
      };
      final author = AssetPublicationAuthor.fromJson(raw);
      expect(author.toJson(), raw);
      expect(author.kind, 'ai');
      expect(
        () => AssetPublicationAuthor.fromJson({...raw, 'kind': 'integration'}),
        throwsFormatException,
      );
      expect(
        () => AssetPublicationAuthor.fromJson({...raw, 'delegated': 'true'}),
        throwsFormatException,
      );
    },
  );
}
