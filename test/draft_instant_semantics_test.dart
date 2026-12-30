import 'package:test/test.dart';
import '../tool/test_draft_instant_semantics.dart' as draft_instants;

void main() {
  for (final entry in draft_instants.cases().entries) {
    test(entry.key, entry.value);
  }
}
