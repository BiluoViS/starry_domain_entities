/// New covers name the admitted bytes, never a device path or remote URL.
String? validateAssetCoverHash(String? value) {
  if (value != null && !RegExp(r'^[0-9a-f]{64}$').hasMatch(value)) {
    throw const FormatException('Invalid asset cover content hash');
  }
  return value;
}
