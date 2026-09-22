# position-value-interpretation Specification

## Purpose
Defines how a worldbook entry's position value is interpreted, so that the same value carries the
same meaning on every import path, and so that a value outside the known set produces a decided
outcome rather than a silent default.

## Requirements

### Requirement: One Position Value MUST Have One Interpretation

A given position value MUST resolve to the same position regardless of which code path reads it.
Multiple parsers that disagree mean the same worldbook lands in different places depending on how
it was imported, which is a data-correctness defect rather than a stylistic duplication.

#### Scenario: The same value arrives by two import paths

- **GIVEN** one position value
- **WHEN** it is read through two different import paths
- **THEN** both MUST resolve to the same position

#### Scenario: A textual form varies in whitespace or case

- **GIVEN** a textual position differing only in surrounding whitespace or letter case
- **WHEN** it is parsed
- **THEN** it MUST resolve identically to its canonical form, or be rejected — but the same way
  on every path

#### Scenario: A known alias is supplied

- **GIVEN** a position alias recognized anywhere in the product family
- **WHEN** it is parsed by this package
- **THEN** it MUST be recognized here too, or its non-recognition MUST be a recorded decision
  rather than an omission from one alias table

### Requirement: A Position Round Trip MUST Be Identity

Converting a position out of its stored form and back MUST return the original value. A
conversion pair that loses information silently rewrites a user's data every time it is loaded
and saved.

#### Scenario: A value is written and read back

- **GIVEN** any position value the package accepts
- **WHEN** it is serialized and then deserialized
- **THEN** the result MUST equal the original

#### Scenario: A value outside the known set is round-tripped

- **GIVEN** an integer position outside the known set, including a negative one
- **WHEN** it is round-tripped
- **THEN** it MUST NOT silently become a different valid position

### Requirement: Unrecognized Position Input MUST Produce A Decided Outcome

Input that does not correspond to a known position MUST be handled by an explicit, documented
rule. Defaulting to a valid-looking value hides the failure: the data appears to import
successfully and is wrong, which is worse than refusing it.

#### Scenario: An unknown value is parsed

- **GIVEN** a position value the parser does not recognize
- **WHEN** it is parsed
- **THEN** the outcome MUST follow the documented rule for unrecognized input
- **AND** it MUST NOT silently coerce to a position that is indistinguishable from one the user
  actually chose

#### Scenario: Two conversion directions disagree on their default

- **GIVEN** the forward and reverse conversions for position
- **WHEN** each meets unrecognized input
- **THEN** their handling MUST be consistent with one another

#### Scenario: Coverage for out-of-range input

- **GIVEN** the position parsing tests
- **WHEN** their inputs are chosen
- **THEN** they MUST include at least one out-of-range integer and one negative integer
