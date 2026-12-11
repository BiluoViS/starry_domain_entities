/// Typed readers for canonical assets. Defaults apply only to absent values.
String assetString(
  Map<String, dynamic> json,
  String key, [
  String fallback = '',
]) => json[key] == null ? fallback : json[key] as String;

int assetInt(Map<String, dynamic> json, String key, [int fallback = 0]) =>
    json[key] == null ? fallback : json[key] as int;

bool assetBool(
  Map<String, dynamic> json,
  String key, [
  bool fallback = false,
]) => json[key] == null ? fallback : json[key] as bool;

List<String> assetStrings(Map<String, dynamic> json, String key) =>
    json[key] == null
    ? const []
    : List<String>.unmodifiable((json[key] as List).cast<String>());

Map<String, dynamic> assetMap(Map<String, dynamic> json, String key) =>
    json[key] == null ? const {} : Map<String, dynamic>.from(json[key] as Map);

DateTime assetInstant(
  Map<String, dynamic> json,
  String key,
  DateTime fallback,
) => json[key] == null ? fallback : DateTime.parse(json[key] as String).toUtc();
