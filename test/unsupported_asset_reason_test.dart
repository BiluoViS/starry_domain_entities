import 'package:starry_domain_entities/starry_domain_entities.dart';
import 'package:test/test.dart';

/// [UnsupportedAssetReason] is the single source of truth for unsupported /
/// missing-asset reason copy, so the labels are asserted explicitly.
void main() {
  group('UnsupportedAssetReason', () {
    test('exposes labels for the new reasons', () {
      expect(
        UnsupportedAssetReason.platformUnsupported.label,
        'Platform unsupported',
      );
      expect(
        UnsupportedAssetReason.modelJsonMissing.label,
        'Model json missing',
      );
    });

    test('keeps the pre-existing labels stable', () {
      expect(
        UnsupportedAssetReason.unsupportedType.label,
        'Unsupported asset type',
      );
      expect(UnsupportedAssetReason.missingId.label, 'Missing asset id');
      expect(UnsupportedAssetReason.notFound.label, 'Asset not found');
    });

    test('covers exactly five reasons', () {
      expect(UnsupportedAssetReason.values, hasLength(5));
    });
  });
}
