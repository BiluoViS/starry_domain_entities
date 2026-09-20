## Context

### Instants

| Site | Basis |
|---|---|
| `preset_entities.dart` | `.toUtc()` — UTC |
| `resource_entities.dart` | `.toUtc()` — UTC |
| `worldbook_binding_entities.dart` | `.toUtc()` — UTC |
| `character_draft.dart:383,384,386` | bare — whatever it was handed |
| `world_book_draft.dart:435,436,438` | bare — whatever it was handed |

In production the bare sites receive local time, so a stored value's basis depends on which model
wrote it.

### Position

Four parsers, none equivalent:

1. `world_book_models.dart:11-22` `_positionStringToNumber` — no `trim`, no lowercase, does not
   know the 8 aliases (`at_depth`, `outlet`, `antop`, …) that the compiler side knows, and
   defaults unknown input to `0`.
2. `world_book_models.dart:24-35` `positionNumberToString` — defaults unknown input to
   `'before_char'`.
3. `world_book_models.dart:207-211` — the `fromJson` branch, different again.
4. `asset_overview_projection.dart:265,272` — a fourth.

Measured: input `7` goes through `before_char` and lands as `0`. Every integer `>= 4` and every
negative collapses to `0`. So `7 → toJson → fromJson` is not identity, and the same worldbook
imported two ways ends up in two different places.

Note the shape of the bug: the two directions have *different* defaults (`0` vs `'before_char'`),
which is what turns a lossy conversion into a value-changing one.

`AGENTS.md` §2 already states the constraint: align the four implementations' behaviour —
especially the alias table and unknown-value handling — *before* discussing merging them.

## Goals / Non-Goals

Goals:

- One basis for serialized instants here.
- One interpretation for position, with round-trip identity.
- Unrecognized input handled by a rule someone chose.

Non-Goals:

- Merging `WorldInfoEntryModel` with the compiler's `WorldbookEntry`. `AGENTS.md` §2 records this
  as deliberate: editing-time and runtime models are different things, and merging would let
  editing-state intermediates leak into the runtime contract.
- Removing the numeric `id`. §2 records this as an evaluated, deliberate retention for JSON
  round-trip fidelity on the SillyTavern import path — not legacy residue.
- Migrating stored data for either defect.

## Decisions

**Decision: UTC for instants, and unify before extracting.** Same reasoning as the compiler's
sibling change: three sites already do it, and a helper extracted while sites disagree would
enshrine the wrong behaviour in the single place reviewers scrutinize least. The two packages
should also not share a helper until each is individually unified.

**Decision: treat position as a correctness defect, not a duplication cleanup.** The tempting
framing is "four parsers, deduplicate them". But deduplicating by picking one and deleting three
silently changes behaviour for whichever paths used the others. Align behaviour first, with tests
pinning each decision, then converge the implementations.

**Decision: the alias table is the compiler's, not this package's.** The compiler recognizes the
8 aliases this package does not. Narrowing the compiler to match this package would break imports
that currently work; widening this package is additive. If any alias should *not* be recognized
here, that becomes a recorded decision rather than a table that was simply never updated.

**Decision (user-authorized, 2026-09-20): unrecognized position input is REJECTED at the
parse/import boundary, not silently coerced.** At the `fromJson` boundary an unknown position
string — and a numeric code outside `0..3` — raises a typed, diagnosable
`InvalidWorldInfoPositionException` instead of collapsing to `before_char`. There is no sentinel,
no preservation of the raw token, and no silent default. The adapter layer maps known aliases
(and the canonical 0..3 numeric codes) only; an unknown value still fails. Rationale: no legacy
external contract needs preserving, and keeping an unknown value — or a sentinel — would push
illegal state into the domain model where it is indistinguishable from a position the caller
deliberately chose, creating new compatibility debt. Both directions now follow the SAME rule
(the parser throws on an unrecognized string; the formatter throws on an out-of-range code), which
removes the `0` vs `'before_char'` disagreement that turned a lossy conversion into a
value-changing one. Alternatives considered and rejected: preserve the raw value (keeps illegal
state in the model); a distinguishable sentinel (new compatibility debt, no caller needs it).

**Decision: fix the round-trip before touching call sites.** Identity is the property the tests
can pin. Once round-trip holds, converging the implementations is verifiable.

## Risks / Trade-offs

- **Data that currently resolves to `0` starts to fail at import instead of silently landing.** →
  That is the intended behaviour change: an unrecognized position now surfaces as a diagnosable
  structured error at the boundary rather than being silently mis-positioned. Downstream hosts
  that already pass a valid 0..3 code (or a recognized alias) are unaffected. `codec` and
  `injection_service` were re-analyzed clean against this change.
- **Widening the alias table changes import results.** → Only for input that currently fails
  silently. Named in tasks as something to measure rather than assume.
- **Downstream packages depend on the current behaviour.** → `codec` and `injection_service`
  depend on this package; `AGENTS.md` §3 requires running `dart analyze` in both plus the host
  application. Listed as tasks.
- **The two defects are unrelated and could be separate changes.** → They share the same shape
  and the same files' test suites, and splitting them would mean two passes over the same
  round-trip tests. Kept together deliberately.

## Migration Plan

1. Add failing-capable tests: a non-UTC instant; position `7`, `>= 4`, and a negative.
2. Confirm they fail.
3. Normalize the six instant sites to UTC.
4. Align the four position parsers' behaviour — alias table, trimming, casing.
5. Verify round-trip identity.
6. Converge the parser and formatter onto one canonical table (single source of truth), with the
   unknown-input rule now decided as structured rejection at the boundary.
7. Verify in `codec`, `injection_service` and the host application.

## Open Questions

- **What happens to entries already collapsed to `0`?** They are indistinguishable from entries
  the user genuinely set to `0`, so no automated repair can be correct.
- **Should any of the compiler's 8 aliases deliberately not be recognized here?**
- **Rows already written in local time** — same question as the compiler package; their
  originating zone was never recorded.
- **Should the unify-before-extract ordering be enforced mechanically** across both packages, or
  is the written requirement enough?
