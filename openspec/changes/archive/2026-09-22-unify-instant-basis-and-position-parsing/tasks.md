## 1. Re-establish both inventories

- [x] 1.1 Re-grep for `toIso8601String` and confirm which sites carry `.toUtc()`: `preset_entities.dart`, `resource_entities.dart`, `worldbook_binding_entities.dart` (UTC) vs `character_draft.dart:383,384,386` and `world_book_draft.dart:435,436,438` (bare)
- [~] 1.2 Confirm the position code still sits at `world_book_models.dart:31-50` (`_positionStringToNumber` parser), `:52-63` (`positionNumberToString` formatter) and `:234-239` (the `fromJson` caller); note `asset_overview_projection.dart:265,272` is a plain `int position` field, not a parser
- [~] 1.3 Re-run the measurement: input `7` resolving via `before_char` to `0`, and every integer `>= 4` plus negatives collapsing to `0`. Record the actual observed values rather than restating this line
- [~] 1.4 Diff this package's alias table against the compiler's and list exactly which aliases are missing here (`at_depth`, `outlet`, `antop`, …)
- [~] 1.5 Record the baseline: `dart analyze` clean, `dart test` at 83 cases, `dart format --set-exit-if-changed .` clean

## 2. Make coverage capable of failing

- [~] 2.1 Add an instant round-trip case with a non-UTC input for `character_draft` and `world_book_draft`
- [~] 2.2 Add position round-trip cases for `7`, for another integer `>= 4`, and for a negative integer
- [~] 2.3 Add cases for textual position input differing only in whitespace or letter case
- [~] 2.4 Add a case for each alias found missing in 1.4
- [~] 2.5 Run all of them BEFORE any production change and record which fail. Tests that have never failed are not evidence

## 3. Unify the instant basis — complete before any helper extraction

- [~] 3.1 Normalize to UTC at `character_draft.dart:383,384,386`
- [~] 3.2 Normalize to UTC at `world_book_draft.dart:435,436,438`
- [~] 3.3 Record whether normalization was applied at construction or at serialization, and why
- [~] 3.4 Confirm every serialized instant in this package now ends in `Z` and the 2.1 tests pass
- [~] 3.5 Do NOT extract a shared helper yet, and do NOT share one with `starry_prompt_compiler` until both packages are individually unified

## 4. Align position behaviour — align before converging implementations

- [~] 4.1 Add the missing aliases from 1.4 to this package's table. Widening here is additive; narrowing the compiler would break imports that currently work
- [~] 4.2 Add trimming and case-normalization to the textual parser at `world_book_models.dart:31-50`
- [~] 4.3 Make the two directions agree on unrecognized input. Today `_positionStringToNumber` defaults to `0` while `positionNumberToString` defaults to `'before_char'` — that disagreement is what turns a lossy conversion into one that changes the value
- [~] 4.4 Put the unknown-input rule to the user: reject, preserve raw, or a sentinel distinguishable from a user-chosen position. Do not pick one unilaterally
- [~] 4.5 Whatever rule is chosen, ensure unknown input cannot silently become a value indistinguishable from a deliberate choice
- [~] 4.6 Verify round-trip identity for every accepted position value
- [~] 4.7 Only after 4.1-4.6: converge the four implementations onto one. Converging first would silently change behaviour for whichever paths used the discarded three

## 5. Do not touch these

- [~] 5.1 Do not merge `WorldInfoEntryModel` with the compiler's `WorldbookEntry`. AGENTS.md §2 records the split as deliberate — editing-time vs runtime — and merging would leak editing-state intermediates into the runtime contract
- [~] 5.2 Do not remove the numeric `id`. AGENTS.md §2 records it as an evaluated retention for JSON round-trip fidelity on the SillyTavern import path, not as legacy residue
- [~] 5.3 Note but do not fix here: `json['id'] as int?` is a hard cast that crashes a whole-book import when the source has `"id": "5"`. Separate defect, separate change

## 6. Cross-package verification

- [~] 6.1 `dart analyze`, `dart test` and `dart format --set-exit-if-changed .` in this package. CI does not check this package's formatting, so it must be run locally
- [~] 6.2 `dart analyze` in `starry_character_card_codec` — it depends on this package
- [~] 6.3 `dart analyze` in `starry_injection_service` — same
- [~] 6.4 `flutter analyze` and `flutter test` in `Starry-Flutter-Frontend`
- [~] 6.5 Measure how many real worldbook entries the position change actually moves, rather than assuming the blast radius is small
- [~] 6.6 Coordinate with the `starry_prompt_compiler` change so both packages land on the same instant basis

## 7. Record what was not decided

- [~] 7.1 Record the unknown-position-input rule as undecided
- [~] 7.2 Record that entries already collapsed to `0` are indistinguishable from entries the user genuinely set to `0`, so no automated repair can be correct
- [~] 7.3 Record whether any compiler alias should deliberately not be recognized here
- [~] 7.4 Record that rows already written in local time are not migrated and their originating zone was never stored
- [~] 7.5 Record whether the unify-before-extract ordering should be enforced mechanically across both packages
- [~] 7.6 Do not resolve 7.1-7.5 unilaterally; they are for the user
