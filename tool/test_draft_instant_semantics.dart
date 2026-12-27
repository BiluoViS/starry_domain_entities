import 'dart:io';
import 'package:starry_domain_entities/starry_domain_entities.dart';

void check(bool ok, String message) {
  if (!ok) throw StateError(message);
}

void rejects(void Function() body) {
  try {
    body();
  } on FormatException {
    return;
  }
  throw StateError('Invalid persisted instant accepted');
}

final authorTime = DateTime.utc(2025, 4, 3, 2, 1);
final workingTime = DateTime.utc(2026, 7, 8, 9, 10);
final originalCharacter = CharacterDraft.empty(id: 'source', now: authorTime);
final originalWorldBook = WorldBookDraft.empty(id: 'source', now: authorTime);
Map<String, void Function()> cases() => {
  'character projection uses explicit actual local copy time': () {
    final draft = CharacterDraft.fromProjection(
      originalCharacter.toOverviewProjection(),
      'working',
      workingCopyCreatedAt: workingTime,
    );
    check(
      draft.createdAt == workingTime && draft.modifiedAt == workingTime,
      'Working timestamp not preserved',
    );
    check(originalCharacter.createdAt == authorTime, 'Source mutated');
    check(
      CharacterDraft.fromStorageJson(draft.toStorageJson()).createdAt ==
          workingTime,
      'Recovery changed original working creation',
    );
  },
  'worldbook projection uses explicit actual local copy time': () {
    final draft = WorldBookDraft.fromProjection(
      originalWorldBook.toOverviewProjection(),
      'working',
      workingCopyCreatedAt: workingTime,
    );
    check(
      draft.createdAt == workingTime && draft.modifiedAt == workingTime,
      'Working timestamp not preserved',
    );
    check(originalWorldBook.createdAt == authorTime, 'Source mutated');
    check(
      WorldBookDraft.fromStorageJson(draft.toStorageJson()).createdAt ==
          workingTime,
      'Recovery changed original working creation',
    );
  },
  'character offset roundtrip and optional delete instant': () {
    final decoded = CharacterDraft.fromStorageJson({
      ...originalCharacter.toStorageJson(),
      'createdAt': '2026-07-08T17:10:00+08:00',
      'deletedAt': '2026-07-08T17:10:00+08:00',
    });
    check(
      decoded.createdAt == workingTime && decoded.deletedAt == workingTime,
      'Offset changed actual instant',
    );
    check(decoded.createdAt.isUtc, 'UTC expected');
  },
  'worldbook offset roundtrip and optional delete instant': () {
    final decoded = WorldBookDraft.fromStorageJson({
      ...originalWorldBook.toStorageJson(),
      'createdAt': '2026-07-08T17:10:00+08:00',
      'deletedAt': '2026-07-08T17:10:00+08:00',
    });
    check(
      decoded.createdAt == workingTime && decoded.deletedAt == workingTime,
      'Offset changed actual instant',
    );
    check(decoded.createdAt.isUtc, 'UTC expected');
  },
  for (final key in ['createdAt', 'modifiedAt', 'deletedAt'])
    for (final bad in ['', '2026-07-08T09:10:00', '2026-02-30T09:10:00Z', 1234])
      'character rejects malformed $key=$bad': () => rejects(
        () => CharacterDraft.fromStorageJson({
          ...originalCharacter.toStorageJson(),
          key: bad,
        }),
      ),
  for (final key in ['createdAt', 'modifiedAt', 'deletedAt'])
    for (final bad in ['', '2026-07-08T09:10:00', '2026-02-30T09:10:00Z', 1234])
      'worldbook rejects malformed $key=$bad': () => rejects(
        () => WorldBookDraft.fromStorageJson({
          ...originalWorldBook.toStorageJson(),
          key: bad,
        }),
      ),
  for (final key in ['createdAt', 'modifiedAt'])
    'character rejects omitted $key': () => rejects(
      () => CharacterDraft.fromStorageJson(
        originalCharacter.toStorageJson()..remove(key),
      ),
    ),
  for (final key in ['createdAt', 'modifiedAt'])
    'worldbook rejects omitted $key': () => rejects(
      () => WorldBookDraft.fromStorageJson(
        originalWorldBook.toStorageJson()..remove(key),
      ),
    ),
};
void main() {
  final tests = cases();
  for (final entry in tests.entries) {
    entry.value();
    stdout.writeln('PASS: ${entry.key}');
  }
  stdout.writeln('${tests.length}/${tests.length} passed');
}
