import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
  group('parseCanonicalAssetUri & AppMediaSource', () {
    test('normalizes valid asset://<uuid> URIs and rejects malformed inputs', () {
      const id = '11111111-1111-4111-8111-111111111111';
      expect(parseCanonicalAssetUri('asset://$id'), id);
      expect(parseCanonicalAssetUri('ASSET://${id.toUpperCase()}'), id);
      expect(parseCanonicalAssetUri('asset://not-a-uuid'), isNull);
      expect(parseCanonicalAssetUri('/api/v1/starry/assets/$id/media/main'), isNull);

      final parsed = AppMediaSource.parse('ASSET://${id.toUpperCase()}');
      expect(parsed, isA<AppMediaAssetRefSource>());
      expect((parsed as AppMediaAssetRefSource).ref, 'asset://$id');
    });
  });

  group('MediaMapProjection M0-FIX-02 & M0-FIX-03', () {
    test('separates SKILL.md:md:0 and references/guide.md:md:0 without collision', () {
      final map = MediaMapProjection([
        MediaOccurrenceProjection(
          revisionId: 'rev-1',
          documentKey: 'SKILL.md',
          occurrenceKey: 'md:0',
          visible: true,
          specs: {
            'tile640': MediaOccurrenceSpec(
              spec: 'tile640',
              visibility: 'public',
              mime: 'image/webp',
              sha256: 'a' * 64,
              byteSize: 1200,
              width: 640,
              height: 480,
              url: 'https://cdn.example.test/pub/1',
              publicationId: 'pub-1',
            ),
          },
        ),
        MediaOccurrenceProjection(
          revisionId: 'rev-1',
          documentKey: 'references/guide.md',
          occurrenceKey: 'md:0',
          visible: true,
          specs: {
            'main': MediaOccurrenceSpec(
              spec: 'main',
              visibility: 'private',
              mime: 'image/png',
              sha256: 'b' * 64,
              byteSize: 2400,
              width: 1280,
              height: 720,
              fileRef: 'files://obj/2',
              requiresGrant: true,
            ),
          },
        ),
      ]);

      expect(map.length, 2);
      final skillSpec = map.lookupSpec('SKILL.md', 'md:0', 'tile640');
      final guideSpec = map.lookupSpec('references/guide.md', 'md:0', 'main');
      expect(skillSpec?.isPublic, isTrue);
      expect(skillSpec?.url, 'https://cdn.example.test/pub/1');
      expect(skillSpec?.fileRef, isNull);
      expect(guideSpec?.isPrivate, isTrue);
      expect(guideSpec?.fileRef, 'files://obj/2');
      expect(guideSpec?.url, isNull);
    });

    test('enforces strict url vs file_ref mutual exclusion and invisible empty specs', () {
      expect(
        () => MediaOccurrenceSpec(
          spec: 'tile640',
          visibility: 'public',
          mime: 'image/webp',
          sha256: 'a' * 64,
          byteSize: 100,
          width: 100,
          height: 100,
          url: 'https://cdn.example.test/pub/1',
          fileRef: 'files://illegal',
        ),
        throwsFormatException,
      );
      expect(
        () => MediaOccurrenceSpec(
          spec: 'main',
          visibility: 'private',
          mime: 'image/png',
          sha256: 'b' * 64,
          byteSize: 100,
          width: 100,
          height: 100,
          url: 'https://cdn.example.test/leak',
          fileRef: 'files://obj/2',
          requiresGrant: true,
        ),
        throwsFormatException,
      );
      expect(
        () => MediaOccurrenceProjection(
          revisionId: 'rev-1',
          documentKey: 'references/guide.md',
          occurrenceKey: 'md:1',
          visible: false,
          specs: {
            'tile640': MediaOccurrenceSpec(
              spec: 'tile640',
              visibility: 'public',
              mime: 'image/webp',
              sha256: 'a' * 64,
              byteSize: 100,
              width: 100,
              height: 100,
              url: 'https://cdn.example.test/pub/1',
            ),
          },
        ),
        throwsFormatException,
      );
    });

    test('preserves structured list entry_id and position pairing (M0-FIX-03)', () {
      final entry = MediaOccurrenceProjection(
        revisionId: 'rev-2',
        documentKey: 'gallery',
        occurrenceKey: 'entry:ent_01',
        visible: true,
        entryId: 'ent_01',
        position: 0,
      );
      expect(entry.entryId, 'ent_01');
      expect(entry.position, 0);
      expect(
        () => MediaOccurrenceProjection(
          revisionId: 'rev-2',
          documentKey: 'gallery',
          occurrenceKey: 'entry:ent_02',
          visible: true,
          entryId: 'ent_02',
        ),
        throwsFormatException,
      );
    });
  });
}