import 'dart:io';
import 'package:starry_domain_entities/src/regex_profile.dart';
import 'package:starry_domain_entities/src/regex_script.dart';

void check(bool value, String reason) {
  if (!value) throw StateError(reason);
}

void rejects(void Function() operation) {
  try {
    operation();
  } on FormatException {
    return;
  }
  throw StateError('Missing or invalid persisted instant was accepted');
}

Map<String, dynamic> script() => {
  'id': 'synthetic',
  'scriptName': 'replace',
  'findRegex': 'x',
  'replaceString': 'y',
  'createdAt': '2026-04-05T12:30:00+08:00',
  'updatedAt': '2026-04-05T05:00:00Z',
};

Map<String, dynamic> profile() => {
  'id': 'synthetic',
  'name': 'regex',
  'createdAt': '2026-04-05T12:30:00+08:00',
  'updatedAt': '2026-04-05T05:00:00Z',
};

Map<String, void Function()> cases() => {
  'script explicit offset preserves actual UTC instant': () {
    final value = RegexScript.fromJson(script());
    check(value.createdAt == DateTime.utc(2026, 4, 5, 4, 30), 'Wrong instant');
    check(
      value.toJson()['createdAt'] == '2026-04-05T04:30:00.000Z',
      'Wrong basis',
    );
  },
  'profile explicit offset preserves actual UTC instant': () {
    final value = RegexProfileResource.fromJson(profile());
    check(value.createdAt == DateTime.utc(2026, 4, 5, 4, 30), 'Wrong instant');
    check(
      value.toJson()['updatedAt'] == '2026-04-05T05:00:00.000Z',
      'Wrong basis',
    );
  },
  for (final key in ['createdAt', 'updatedAt'])
    for (final (name, value) in [
      ('null', null),
      ('invalid', 'not an instant'),
      ('zone absent', '2026-04-05T12:30:00'),
      ('overflow date', '2026-02-30T12:30:00Z'),
      ('invalid offset', '2026-04-05T12:30:00+99:00'),
      ('numeric', 123),
    ]) ...{
      'script rejects $key $name': () => rejects(() {
        RegexScript.fromJson({...script(), key: value});
      }),
      'profile rejects $key $name': () => rejects(() {
        RegexProfileResource.fromJson({...profile(), key: value});
      }),
    },
  for (final key in ['createdAt', 'updatedAt']) ...{
    'script rejects omitted $key': () => rejects(() {
      RegexScript.fromJson(script()..remove(key));
    }),
    'profile rejects omitted $key': () => rejects(() {
      RegexProfileResource.fromJson(profile()..remove(key));
    }),
  },
  'external import without source time uses explicit new working time': () {
    final source = script()
      ..remove('createdAt')
      ..remove('updatedAt');
    final time = DateTime.utc(2026, 6, 1, 9, 10);
    final value = RegexScript.fromExternalImport(
      source,
      workingCopyCreatedAt: time,
    );
    check(
      value.createdAt == time && value.updatedAt == time,
      'Wrong copy time',
    );
    check(
      !source.containsKey('createdAt') && !source.containsKey('updatedAt'),
      'External source was mutated',
    );
  },
  'external author date is not a new working-copy timestamp': () {
    final time = DateTime.utc(2026, 6, 1, 9, 10);
    final value = RegexScript.fromExternalImport(
      script(),
      workingCopyCreatedAt: time,
    );
    check(
      value.createdAt == time && value.updatedAt == time,
      'Mixed source/copy time',
    );
  },
};

void main() {
  final tests = cases();
  for (final entry in tests.entries) {
    entry.value();
  }
  stdout.writeln(
    'Regex persisted/working-copy instants: ${tests.length}/${tests.length}',
  );
}
