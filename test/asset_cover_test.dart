import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

void main() {
  final hash = 'a' * 64;
  SkillAsset skill(String? cover) => SkillAsset(
    id: 'skill',
    displayName: 'Name',
    summary: 'Summary',
    coverContentHash: cover,
    files: [SkillFile.text('SKILL.md', 'Body')],
  );

  test('covers survive JSON and Skill edits and can be removed', () {
    final original = skill(hash);
    expect(SkillAsset.fromJson(original.toJson()).coverContentHash, hash);
    expect(original.copyWith(summary: 'Changed').coverContentHash, hash);
    expect(
      original.copyWith(coverContentHash: const DraftField.set(null)).toJson(),
      isNot(contains('cover_content_hash')),
    );
    final collection = AssetCollection(
      id: 'collection',
      name: 'Collection',
      coverContentHash: hash,
    );
    expect(
      AssetCollection.fromJson(collection.toJson()).coverContentHash,
      hash,
    );
    expect(skill(null).toJson(), isNot(contains('cover_content_hash')));
    expect(
      AssetCollection.fromJson({'id': 'old', 'name': 'Old'}).coverContentHash,
      isNull,
    );
  });

  test('new cover identities reject paths, URLs and malformed hashes', () {
    for (final value in ['/tmp/image.webp', 'https://image', '', 'a' * 63]) {
      expect(() => skill(value), throwsFormatException);
      expect(
        () => AssetCollection(
          id: 'collection',
          name: 'Name',
          coverContentHash: value,
        ),
        throwsFormatException,
      );
    }
  });
}
