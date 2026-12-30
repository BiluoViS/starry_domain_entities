/// UTC storage representation shared by authored assets.
library;

/// Serializes [instant] for storage on an unambiguous UTC basis.
///
/// The returned string always carries the `Z` marker, whatever the basis of
/// the input: `toUtc()` is a no-op on a value that is already UTC, so this is
/// safe to apply at every site regardless of how the [DateTime] was built.
///
/// This is the storage form only. Display formatting is a separate concern and
/// deliberately not handled here — code that renders a timestamp to a user
/// should convert to the viewer's zone at the point of display, not rely on
/// the basis it happens to be stored in.
String instantToStorageString(DateTime instant) =>
    instant.toUtc().toIso8601String();

final _persistedInstantPattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d{1,9})?(Z|[+-]\d{2}:?\d{2})$',
);

/// Reads a required persisted instant without guessing the writer's zone or
/// today's time. Explicit offsets normalize to UTC. Calendar overflow is
/// rejected instead of accepting DateTime.parse's normalization of bad dates.
/// External import boundaries must supply the new working-copy instant
/// explicitly; this reader never invents it.
DateTime requiredInstantFromStorage(Object? value, String field) {
  final match = value is String
      ? _persistedInstantPattern.firstMatch(value)
      : null;
  if (match == null) {
    throw FormatException('Missing or ambiguous persisted instant: $field');
  }
  int part(int index) => int.parse(match[index]!);
  final year = part(1);
  final month = part(2);
  final day = part(3);
  final hour = part(4);
  final minute = part(5);
  final second = part(6);
  final offset = match[7]!;
  if (month < 1 ||
      month > 12 ||
      day < 1 ||
      day > DateTime.utc(year, month + 1, 0).day ||
      hour > 23 ||
      minute > 59 ||
      second > 59 ||
      (offset != 'Z' &&
          (int.parse(offset.substring(1, 3)) > 23 ||
              int.parse(offset.substring(offset.length - 2)) > 59))) {
    throw FormatException('Invalid persisted instant: $field');
  }
  return DateTime.parse(value as String).toUtc();
}
