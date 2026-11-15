import 'dart:convert';
import 'dart:typed_data';

import 'package:starry_prompt_compiler/starry_prompt_compiler.dart'
    show CodexSkillDocument, codexParseSkill;

import 'asset_cover.dart';
import 'character_draft.dart' show DraftField;

enum SkillScope {
  general('general'),
  characterBound('character_bound');

  const SkillScope(this.wireValue);
  final String wireValue;
}

enum SkillActivation {
  always('always'),
  onDemand('on_demand'),
  manual('manual');

  const SkillActivation(this.wireValue);
  final String wireValue;
}

/// A portable relative path. Reject ambiguous cross-platform spellings instead
/// of rewriting them: two different archive entries must never become one file.
String validateSkillPath(String path) {
  final segments = path.split('/');
  if (path.isEmpty ||
      path != path.trim() ||
      path.contains(r'\') ||
      path.contains(':') ||
      RegExp(r'[\x00-\x1f\x7f]').hasMatch(path) ||
      segments.any(
        (segment) =>
            segment.isEmpty ||
            segment == '.' ||
            segment == '..' ||
            segment.endsWith('.') ||
            segment.endsWith(' '),
      )) {
    throw const FormatException('Invalid skill relative path');
  }
  for (final segment in segments) {
    final stem = segment.split('.').first.toUpperCase();
    if (RegExp(r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$').hasMatch(stem) ||
        RegExp(r'[<>\"|?*]').hasMatch(segment)) {
      throw const FormatException('Non-portable skill relative path');
    }
  }
  return path;
}

/// File content owned by a skill. Bytes are copied and cannot be mutated by a
/// caller after an import plan or runtime snapshot has been formed.
class SkillFile {
  SkillFile({
    required String path,
    required Uint8List bytes,
    this.mediaType = 'application/octet-stream',
  }) : path = validateSkillPath(path),
       bytes = Uint8List.fromList(bytes).asUnmodifiableView();

  factory SkillFile.text(String path, String text) => SkillFile(
    path: path,
    bytes: Uint8List.fromList(utf8.encode(text)),
    mediaType: 'text/markdown',
  );

  factory SkillFile.fromJson(Map<String, dynamic> json) => SkillFile(
    path: _text(json, 'path'),
    bytes: base64Decode(_text(json, 'content', allowEmpty: true)),
    mediaType: _text(json, 'media_type'),
  );

  final String path;
  final Uint8List bytes;
  final String mediaType;

  String readText() => utf8.decode(bytes);

  Map<String, dynamic> toJson() => {
    'path': path,
    'content': base64Encode(bytes),
    'media_type': mediaType,
  };
}

/// Reader metadata does not imply that files are available for execution.
class SkillReadMetadata {
  SkillReadMetadata({
    required this.displayName,
    required this.summary,
    required this.scope,
    required List<String> tags,
    required List<String> eagerPaths,
    required List<String> requiredTools,
  }) : tags = List.unmodifiable(tags),
       eagerPaths = List.unmodifiable(eagerPaths),
       requiredTools = List.unmodifiable(requiredTools) {
    for (final path in eagerPaths) {
      validateSkillPath(path);
    }
  }

  factory SkillReadMetadata.fromJson(Map<String, dynamic> json) =>
      SkillReadMetadata(
        displayName: _text(json, 'display_name', allowEmpty: true),
        summary: _text(json, 'summary', allowEmpty: true),
        scope: _enumValue(
          SkillScope.values,
          json['scope'],
          (value) => value.wireValue,
          SkillScope.general,
        ),
        tags: _strings(json['tags']),
        eagerPaths: _strings(json['eager_paths']),
        requiredTools: _strings(json['required_tools']),
      );

  factory SkillReadMetadata.fromSkill(SkillAsset skill) => SkillReadMetadata(
    displayName: skill.displayName,
    summary: skill.summary,
    scope: skill.scope,
    tags: skill.tags,
    eagerPaths: skill.eagerPaths,
    requiredTools: skill.requiredTools,
  );

  final String displayName;
  final String summary;
  final SkillScope scope;
  final List<String> tags;
  final List<String> eagerPaths;
  final List<String> requiredTools;
}

/// Multi-file guidance. Display metadata is independent of the original
/// standard document; runtime instructions always come from its file tree.
class SkillAsset {
  SkillAsset({
    required this.id,
    required this.displayName,
    required this.summary,
    required List<SkillFile> files,
    this.scope = SkillScope.general,
    List<String> tags = const [],
    List<String> eagerPaths = const [],
    List<String> requiredTools = const [],
    this.sourceRepositoryId,
    this.sourceRevisionId,
    String? coverContentHash,
    Map<String, dynamic> annotations = const {},
  }) : coverContentHash = validateAssetCoverHash(coverContentHash),
       files = List.unmodifiable(files),
       tags = List.unmodifiable(tags),
       eagerPaths = List.unmodifiable(eagerPaths),
       requiredTools = List.unmodifiable(requiredTools),
       annotations = _freezeSkillJson(annotations) as Map<String, dynamic> {
    final paths = <String>{};
    for (final file in files) {
      if (!paths.add(file.path.toLowerCase())) {
        throw const FormatException('Duplicate skill file path');
      }
    }
    for (final path in eagerPaths) {
      validateSkillPath(path);
      if (!files.any((file) => file.path == path)) {
        throw const FormatException('Missing eager skill file');
      }
    }
    if (eagerPaths.toSet().length != eagerPaths.length) {
      throw const FormatException('Duplicate eager skill file');
    }
    if ((sourceRepositoryId == null) != (sourceRevisionId == null)) {
      throw const FormatException('Incomplete skill source revision');
    }
  }

  factory SkillAsset.fromJson(Map<String, dynamic> json) => SkillAsset(
    id: _text(json, 'id'),
    displayName: _text(json, 'display_name', allowEmpty: true),
    summary: _text(json, 'summary', allowEmpty: true),
    files: _objects(json['files'], 'files').map(SkillFile.fromJson).toList(),
    scope: _enumValue(
      SkillScope.values,
      json['scope'],
      (value) => value.wireValue,
      SkillScope.general,
    ),
    tags: _strings(json['tags']),
    eagerPaths: _strings(json['eager_paths']),
    requiredTools: _strings(json['required_tools']),
    sourceRepositoryId: json['source_repository_id'] as String?,
    sourceRevisionId: json['source_revision_id'] as String?,
    coverContentHash: json['cover_content_hash'] as String?,
    annotations: (json['annotations'] as Map?)?.cast<String, dynamic>() ?? {},
  );

  final String id;
  final String displayName;
  final String summary;
  final List<SkillFile> files;
  final SkillScope scope;
  final List<String> tags;
  final List<String> eagerPaths;
  final List<String> requiredTools;
  final String? sourceRepositoryId;
  final String? sourceRevisionId;
  final String? coverContentHash;
  final Map<String, dynamic> annotations;

  SkillFile? file(String path) {
    validateSkillPath(path);
    for (final file in files) {
      if (file.path == path) return file;
    }
    return null;
  }

  CodexSkillDocument? get document {
    final entry = file('SKILL.md');
    return entry == null ? null : codexParseSkill(entry.readText()).document;
  }

  void validateForUse() {
    if (document == null) {
      throw const FormatException('Supply a valid SKILL.md document');
    }
    for (final path in eagerPaths) {
      file(path)!.readText();
    }
  }

  /// Freezes the prompt-only portion; optional references remain available for
  /// explicit, scoped reads and are not silently bulk injected.
  String instructionText() {
    validateForUse();
    return [
      file('SKILL.md')!.readText(),
      for (final path in eagerPaths)
        if (path != 'SKILL.md')
          '--- reference: $path ---\n${file(path)!.readText()}',
    ].join('\n\n');
  }

  SkillAsset copyWith({
    String? id,
    String? displayName,
    String? summary,
    List<SkillFile>? files,
    SkillScope? scope,
    List<String>? tags,
    List<String>? eagerPaths,
    List<String>? requiredTools,
    DraftField<String?>? coverContentHash,
  }) => SkillAsset(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    summary: summary ?? this.summary,
    files: files ?? this.files,
    scope: scope ?? this.scope,
    tags: tags ?? this.tags,
    eagerPaths: eagerPaths ?? this.eagerPaths,
    requiredTools: requiredTools ?? this.requiredTools,
    sourceRepositoryId: sourceRepositoryId,
    sourceRevisionId: sourceRevisionId,
    coverContentHash: coverContentHash == null
        ? this.coverContentHash
        : coverContentHash.value,
    annotations: annotations,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'summary': summary,
    'scope': scope.wireValue,
    'tags': tags,
    'eager_paths': eagerPaths,
    'required_tools': requiredTools,
    'files': files.map((file) => file.toJson()).toList(),
    if (sourceRepositoryId != null) 'source_repository_id': sourceRepositoryId,
    if (sourceRevisionId != null) 'source_revision_id': sourceRevisionId,
    if (coverContentHash != null) 'cover_content_hash': coverContentHash,
    'annotations': annotations,
  };
}

/// Sparse settings applied in order: author, user, session, then current turn.
class SkillBindingConfiguration {
  const SkillBindingConfiguration({
    this.enabled,
    this.activation,
    this.required,
    this.sortOrder,
    this.purpose,
  });

  factory SkillBindingConfiguration.fromJson(Map<String, dynamic> json) {
    final activation = json['activation'];
    return SkillBindingConfiguration(
      enabled: json['enabled'] == null ? null : _bool(json, 'enabled', true),
      activation: activation == null
          ? null
          : _enumValue<SkillActivation>(
              SkillActivation.values,
              activation,
              (value) => value.wireValue,
              SkillActivation.always,
            ),
      required: json['required'] == null
          ? null
          : _bool(json, 'required', false),
      sortOrder: json['sort_order'] as int?,
      purpose: json['purpose'] as String?,
    );
  }

  final bool? enabled;
  final SkillActivation? activation;
  final bool? required;
  final int? sortOrder;
  final String? purpose;

  SkillBindingConfiguration overlay(SkillBindingConfiguration next) =>
      SkillBindingConfiguration(
        enabled: next.enabled ?? enabled,
        activation: next.activation ?? activation,
        required: next.required ?? required,
        sortOrder: next.sortOrder ?? sortOrder,
        purpose: next.purpose ?? purpose,
      );

  Map<String, dynamic> toJson() => {
    if (enabled != null) 'enabled': enabled,
    if (activation != null) 'activation': activation!.wireValue,
    if (required != null) 'required': required,
    if (sortOrder != null) 'sort_order': sortOrder,
    if (purpose != null) 'purpose': purpose,
  };
}

/// The confirmed file tree belongs to the binding. Editing the library Skill
/// does not change it; adopting another version explicitly replaces the tree.
class CharacterSkillBinding {
  CharacterSkillBinding({
    required this.id,
    required this.characterId,
    required this.skillId,
    required this.skillSnapshot,
    SkillBindingConfiguration? recommendedConfiguration,
    bool? enabled,
    SkillActivation? activation,
    bool? required,
    int? sortOrder,
    String? purpose,
  }) : recommendedConfiguration =
           recommendedConfiguration ??
           SkillBindingConfiguration.fromJson(
             (skillSnapshot.annotations['binding_defaults'] as Map? ?? const {})
                 .cast<String, dynamic>(),
           ),
       userConfiguration = SkillBindingConfiguration(
         enabled: enabled,
         activation: activation,
         required: required,
         sortOrder: sortOrder,
         purpose: purpose,
       ) {
    if (skillSnapshot.id != skillId) {
      throw const FormatException('Skill binding snapshot target mismatch');
    }
  }

  factory CharacterSkillBinding.fromJson(
    Map<String, dynamic> json,
  ) => CharacterSkillBinding(
    id: _text(json, 'id'),
    characterId: _text(json, 'character_id'),
    skillId: _text(json, 'skill_id'),
    skillSnapshot: SkillAsset.fromJson({
      ..._snapshotObject(json),
      'id': _text(json, 'skill_id'),
    }),
    recommendedConfiguration: SkillBindingConfiguration.fromJson(
      (json['recommended_config'] as Map? ?? const {}).cast<String, dynamic>(),
    ),
    enabled: json['enabled'] == null ? null : _bool(json, 'enabled', true),
    activation: SkillBindingConfiguration.fromJson(json).activation,
    required: json['required'] == null ? null : _bool(json, 'required', false),
    sortOrder: json['sort_order'] as int?,
    purpose: json['purpose'] as String?,
  );

  final String id;
  final String characterId;
  final String skillId;
  final SkillAsset skillSnapshot;
  final SkillBindingConfiguration recommendedConfiguration;
  final SkillBindingConfiguration userConfiguration;

  SkillBindingConfiguration effectiveConfiguration({
    SkillBindingConfiguration session = const SkillBindingConfiguration(),
    SkillBindingConfiguration turn = const SkillBindingConfiguration(),
  }) => recommendedConfiguration
      .overlay(userConfiguration)
      .overlay(session)
      .overlay(turn);

  bool get enabled => effectiveConfiguration().enabled ?? true;
  SkillActivation get activation =>
      effectiveConfiguration().activation ?? SkillActivation.always;
  bool get required => effectiveConfiguration().required ?? false;
  int get sortOrder => effectiveConfiguration().sortOrder ?? 0;
  String get purpose => effectiveConfiguration().purpose ?? '';

  CharacterSkillBinding copyWith({
    String? id,
    String? characterId,
    String? skillId,
    SkillAsset? skillSnapshot,
    SkillBindingConfiguration? recommendedConfiguration,
    bool? enabled,
    SkillActivation? activation,
    bool? required,
    int? sortOrder,
    String? purpose,
  }) => CharacterSkillBinding(
    id: id ?? this.id,
    characterId: characterId ?? this.characterId,
    skillId: skillId ?? this.skillId,
    skillSnapshot: (skillSnapshot ?? this.skillSnapshot).copyWith(
      id: skillId ?? this.skillId,
    ),
    recommendedConfiguration:
        recommendedConfiguration ?? this.recommendedConfiguration,
    enabled: enabled ?? userConfiguration.enabled,
    activation: activation ?? userConfiguration.activation,
    required: required ?? userConfiguration.required,
    sortOrder: sortOrder ?? userConfiguration.sortOrder,
    purpose: purpose ?? userConfiguration.purpose,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'character_id': characterId,
    'skill_id': skillId,
    'skill_snapshot': skillSnapshot.toJson()..remove('id'),
    'recommended_config': recommendedConfiguration.toJson(),
    ...userConfiguration.toJson(),
  };
}

Map<String, dynamic> _snapshotObject(Map<String, dynamic> json) {
  final value = json['skill_snapshot'];
  if (value is! Map || value.containsKey('id')) {
    throw const FormatException('Invalid fixed Skill snapshot');
  }
  return value.cast<String, dynamic>();
}

dynamic _freezeSkillJson(dynamic value) {
  if (value is Map) {
    return Map<String, dynamic>.unmodifiable({
      for (final entry in value.entries)
        entry.key as String: _freezeSkillJson(entry.value),
    });
  }
  if (value is List) {
    return List<dynamic>.unmodifiable(value.map(_freezeSkillJson));
  }
  return value;
}

String _text(Map<String, dynamic> json, String key, {bool allowEmpty = false}) {
  final value = json[key];
  if (value is String && (allowEmpty || value.trim().isNotEmpty)) return value;
  throw FormatException('Invalid skill $key');
}

List<Map<String, dynamic>> _objects(Object? raw, String field) {
  if (raw is! List || raw.any((item) => item is! Map)) {
    throw FormatException('Invalid skill $field');
  }
  return raw.map((item) => (item as Map).cast<String, dynamic>()).toList();
}

List<String> _strings(Object? raw) {
  if (raw == null) return const [];
  if (raw is! List || raw.any((item) => item is! String)) {
    throw const FormatException('Invalid skill string list');
  }
  return raw.cast<String>();
}

bool _bool(Map<String, dynamic> json, String key, bool defaultValue) {
  final value = json[key];
  if (value == null) return defaultValue;
  if (value is bool) return value;
  throw FormatException('Invalid skill $key');
}

T _enumValue<T>(
  List<T> values,
  Object? raw,
  String Function(T) wire,
  T defaultValue,
) {
  if (raw == null) return defaultValue;
  for (final value in values) {
    if (wire(value) == raw) return value;
  }
  throw const FormatException('Unknown skill enum value');
}
