/// Pure Dart domain entities extracted from Starry (Block E).
///
/// Host-agnostic: no Flutter, no Riverpod, no I/O, no DB. Only the symbols
/// re-exported here are considered the package's public surface. Depends on
/// `starry_prompt_compiler` for the already-extracted Character/Worldbook types
/// (`CharacterDepthPrompt` is referenced by [CharacterDraft]).
library;

export 'package:starry_prompt_compiler/starry_prompt_compiler.dart'
    show CharacterDepthPrompt;

export 'src/asset_overview_projection.dart';
export 'src/publishable_asset_models.dart';
export 'src/preset_entities.dart';
export 'src/worldbook_binding_entities.dart';
export 'src/skill_entities.dart';
export 'src/collection_entities.dart';
export 'src/resource_entities.dart';
export 'src/world_book_models.dart';
export 'src/character_draft.dart';
export 'src/world_book_draft.dart';
export 'src/media_reference.dart';
export 'src/media_asset_address.dart';
