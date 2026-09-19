# Starry Domain Entities

Pure Dart package holding shared domain models for the Starry product family.

## Boundary

- Owns character drafts, worldbook entry models and publishable asset descriptors.
- Consumed by the Flutter host application, the prompt compiler and the character card codec.
- Editing-time models here are deliberately distinct from the compiler runtime models.

## Conventions

- JSON round-trip behaviour is contract-relevant: changes need explicit test coverage.
- Tests: `dart test` (39 cases as of 2026-09-19) must stay green; `dart analyze` must be clean.

## Known governance context (2026-09-19)

- Timestamp helpers carry two semantics: 6 occurrences in this package use local time.
- Worldbook entries keep both a numeric `id` and a string `uid`; the numeric one is mostly null
  under the current UUID production chain yet still participates in JSON round-trips.
- `position` parsing exists in four non-equivalent variants: a real run shows `7` mapping to
  `before_char` then to `0`, and every integer >= 4 as well as negatives collapse to `0`.
