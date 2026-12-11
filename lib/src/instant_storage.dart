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
