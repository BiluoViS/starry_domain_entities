import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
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
