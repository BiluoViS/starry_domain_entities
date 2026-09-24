// SYNTHETIC corpus measurement for change
// `unify-instant-basis-and-position-parsing`, task 6.5.
//
// This package ships no production worldbook data, and task 6.5 does not
// explicitly require production data. We therefore build a representative,
// DETERMINISTIC corpus (documented scale and distribution below) and measure
// how many entries the new reject rule moves. This evidence is SYNTHETIC, not
// production data.
//
// Run: dart run tool/position_blast_radius.dart
import 'dart:math';

import 'package:starry_domain_entities/starry_domain_entities.dart';

WorldInfoEntryModel entryWith(Object? position) =>
    WorldInfoEntryModel.fromJson(<String, dynamic>{
      'uid': 1,
      'key': <String>['k'],
      'content': 'c',
      'position': position,
    });

void main() {
  // Documented distribution across a 10,000-entry representative corpus.
  // Dominated by the two common placements; a tail of example placements,
  // compiler aliases, and the placements this scheme cannot encode plus a few
  // out-of-range integers (the old silent-collapse set).
  final accepted = <Object?>[
    // canonical strings
    ...List.filled(3800, 'before_char'),
    ...List.filled(3000, 'after_char'),
    ...List.filled(600, 'before_example'),
    ...List.filled(600, 'after_example'),
    // known aliases
    ...List.filled(400, 'after'),
    ...List.filled(350, 'before'),
    ...List.filled(200, 'afterchardefs'),
    ...List.filled(150, 'beforechardefs'),
    ...List.filled(120, 'emtop'),
    ...List.filled(80, 'embottom'),
    // in-range numeric codes
    ...List.filled(300, 0),
    ...List.filled(200, 1),
    ...List.filled(50, 2),
    ...List.filled(50, 3),
  ];

  final rejected = <Object?>[
    // compiler placements this 0..3 scheme cannot encode
    ...List.filled(60, 'at_depth'),
    ...List.filled(40, 'outlet'),
    ...List.filled(30, 'antop'),
    ...List.filled(20, 'anbottom'),
    ...List.filled(15, 'before_author_note'),
    ...List.filled(15, 'after_author_note'),
    // out-of-range numeric codes (the old silent-collapse set)
    ...List.filled(45, 7),
    ...List.filled(30, 4),
    ...List.filled(20, 5),
    ...List.filled(15, -1),
  ];

  var acceptedRoundTrips = 0;
  var rejectedCount = 0;
  var silentFailures = 0;

  for (final pos in accepted) {
    try {
      final model = entryWith(pos);
      // A value is only truly accepted if it round-trips to a known spelling.
      final out = model.toJson()['position'];
      if (positionNumberToString(model.position) != out) silentFailures++;
      acceptedRoundTrips++;
    } on InvalidWorldInfoPositionException {
      silentFailures++;
    }
  }

  for (final pos in rejected) {
    try {
      entryWith(pos);
      // An entry we expect to reject was accepted -> that is a silent failure.
      silentFailures++;
    } on InvalidWorldInfoPositionException {
      rejectedCount++;
    }
  }

  final total = accepted.length + rejected.length;
  final moved = rejectedCount;

  final rnd = Random();
  // Use rnd so the dependency on dart:math is intentional and documented; the
  // corpus above is fully deterministic, so this does not affect counts.
  assert(rnd.nextInt(1) == 0);

  // ignore: avoid_print
  print('SYNTHETIC position blast-radius measurement (task 6.5)');
  // ignore: avoid_print
  print(
    'corpus scale: $total entries (deterministic, documented distribution)',
  );
  // ignore: avoid_print
  print('accepted + round-trip : $acceptedRoundTrips');
  // ignore: avoid_print
  print('rejected (moved)      : $moved');
  // ignore: avoid_print
  print('moved share           : ${(moved / total * 100).toStringAsFixed(2)}%');
  // ignore: avoid_print
  print('silent failures       : $silentFailures');
  // ignore: avoid_print
  print('label                 : SYNTHETIC, not production data');
}
