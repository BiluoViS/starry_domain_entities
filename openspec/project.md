# Starry Domain Entities

Pure Dart shared domain entity package with no Flutter, runtime package
dependencies, service access, I/O or database ownership.

## Boundary

- Owns editing-time character, worldbook, Persona, preset, Skill, collection,
  regex, variable, media reference and publishable-asset models.
- Consumed by the Flutter host and Dart character card codec and other
  authorized Dart adapters. The Rust compiler owns its runtime input and
  output types; the host/adapters translate the domain models at that boundary.
- The public entrypoint is `lib/starry_domain_entities.dart`. Editing-time
  entities are not the compiler execution contract.

## Conventions and verification

Preserve documented JSON round trips, stable resource identifiers, explicit
persisted time semantics, and worldbook eligibility, placement and revision
binding. Reading a supported external format is not a reason to retain a
second internal storage authority. Public exports are not removable merely
because a single consumer has no current references.

Run `dart test` and `dart analyze` against the current declared SDK and
dependencies. Verify affected consumers when an entity contract changes.
Historical defect/usage/test counts are evidence, not a standing specification.
The current specifications and package manifest govern development.
