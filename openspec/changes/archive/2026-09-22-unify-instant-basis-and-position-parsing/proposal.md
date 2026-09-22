## Why

Two defects, both being "the same value means different things in different places".

**Instants.** Some sites normalize before serializing (`preset_entities.dart`,
`resource_entities.dart`, `worldbook_binding_entities.dart` all use `.toUtc()`); others do not —
`character_draft.dart:383,384,386` and `world_book_draft.dart:435,436,438` serialize whatever
they were handed, which in production is local time. A reader cannot tell which basis a stored
value used.

**Position.** Four parsers disagree on the same field.
`world_book_models.dart:11-22` `_positionStringToNumber` defaults unknown input to `0`;
`:24-35` `positionNumberToString` defaults unknown input to `'before_char'`;
`:207-211` `fromJson` branches differently again; and
`asset_overview_projection.dart:265,272` is a fourth. Measured behaviour: an input of `7`
resolves through `before_char` and lands as `0`. Every value `>= 4`, and every negative value,
collapses to `0` — silently, and the round trip is not identity.

## What Changes

- Normalize the six non-UTC instant sites to UTC. **Unify first, extract any shared helper
  second** — extracting first would freeze the current mixed behaviour into one implementation
  that then looks authoritative.
- Converge the four position parsers onto a single one; the other three become callers or go.
- Replace silent collapse-to-zero with behaviour that is decided rather than accidental.
- Add tests fed by out-of-range and negative input, which nothing currently covers.

## Capabilities

### New Capabilities

- `instant-serialization-basis` — the single time basis for any instant this package serializes.
- `position-value-interpretation` — one interpretation of a position value, and what happens to
  input outside the known set.

## Impact

- **BREAKING for stored rows** written through the non-UTC paths: one column now holds two bases.
  Not migrated here.
- Position values `>= 4` or negative currently resolve to `0`. Whatever replaces that is a
  behaviour change for any data relying on it.
- Files: `character_draft.dart`, `world_book_draft.dart`, `world_book_models.dart`,
  `asset_overview_projection.dart`, plus tests.

## Non-goals

- Migrating stored rows, for either defect.
- Choosing what out-of-range position should do — that is the user's decision and is recorded,
  not taken.
- Extracting a cross-package instant helper shared with `starry_prompt_compiler`.
