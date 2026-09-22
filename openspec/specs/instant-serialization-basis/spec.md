# instant-serialization-basis Specification

## Purpose
Defines the single time basis this package uses whenever an instant leaves memory, so that a
stored value cannot be ambiguous about which basis produced it, and so that the order of
unification versus consolidation is fixed rather than left to whoever implements it first.

## Requirements

### Requirement: A Serialized Instant MUST Carry One Unambiguous Basis

Every instant this package writes to JSON MUST be serialized in a single, explicitly marked time
basis. A value whose basis is implicit cannot be read back correctly by anyone who does not know
which code path wrote it.

#### Scenario: A draft is serialized

- **GIVEN** an instant held on a draft model
- **WHEN** it is converted to its JSON form
- **THEN** it MUST be normalized to the package's declared basis first
- **AND** the resulting string MUST carry the marker that identifies that basis

#### Scenario: The value came from the ambient clock

- **GIVEN** an instant obtained from the ambient clock, which yields the host's local time
- **WHEN** it is serialized
- **THEN** the stored form MUST NOT vary with the host's configured time zone

#### Scenario: The same field is written by two different models

- **GIVEN** the same logical field serialized by two different models in this package
- **WHEN** both results are read back
- **THEN** they MUST be indistinguishable in basis

### Requirement: A Shared Helper MUST NOT Be Extracted Before The Basis Is Unified

Consolidation of the serialization sites into a shared helper MUST happen only after every site
already produces the same basis. Extracting first would give a single implementation carrying
whichever behaviour the author started from, and that implementation would then look
authoritative in the one place reviewers are least likely to question.

#### Scenario: Consolidation is attempted while sites still disagree

- **GIVEN** call sites that do not yet agree on the time basis
- **WHEN** extraction of a shared helper is attempted
- **THEN** it MUST be deferred until the basis is unified

#### Scenario: Consolidation proceeds after unification

- **GIVEN** every site already producing the declared basis
- **WHEN** the shared helper is extracted
- **THEN** the serialized output MUST be byte-identical before and after

#### Scenario: A sibling package has the same split

- **GIVEN** another package in the family with the same mixed basis
- **WHEN** a helper shared across both is considered
- **THEN** it MUST NOT be introduced until both packages are individually unified

### Requirement: Round-Trip Coverage MUST Include An Input That Can Fail

A round-trip test MUST be fed at least one instant that is not already in the target basis. A
suite whose inputs are all pre-normalized passes whether or not the normalization exists, and
therefore proves nothing about it.

#### Scenario: A round-trip test is written

- **GIVEN** a test asserting instant round-trip fidelity
- **WHEN** its inputs are chosen
- **THEN** at least one MUST be in a basis other than the target basis

#### Scenario: The normalization is hypothetically removed

- **GIVEN** the coverage described above
- **WHEN** the normalization step is removed from the code
- **THEN** at least one test MUST fail
