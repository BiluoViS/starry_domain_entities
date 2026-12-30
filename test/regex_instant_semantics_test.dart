import 'package:test/test.dart';
import '../tool/test_regex_instant_semantics.dart' as contract;

void main() {
  for (final entry in contract.cases().entries) {
    test(entry.key, entry.value);
  }
}
