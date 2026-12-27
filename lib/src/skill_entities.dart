import 'dart:convert';
import 'dart:typed_data';

import 'skill_document.dart' show CodexSkillDocument, codexParseSkill;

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

enum SkillLoadMode {
  eager('eager'),
  conditionalOnly('conditional_only');

  const SkillLoadMode(this.wireValue);
  final String wireValue;
}

class SkillConditionalPaths {
  SkillConditionalPaths({
    required this.requiresCondition,
    required List<String> files,
    List<String> requiresConditions = const [],
  }) : files = List.unmodifiable(files),
       requiresConditions = List.unmodifiable(requiresConditions) {
    if (requiresCondition.trim().isEmpty ||
        files.isEmpty ||
        files.toSet().length != files.length ||
        requiresConditions.toSet().length != requiresConditions.length ||
        requiresConditions.any((value) => value.trim().isEmpty)) {
      throw const FormatException('Invalid conditional Skill paths');
    }
    for (final path in files) {
      validateSkillPath(path);
    }
  }

  factory SkillConditionalPaths.fromJson(Map<String, dynamic> json) =>
      SkillConditionalPaths(
        requiresCondition: _text(json, 'requires_condition'),
        files: _strings(json['files']),
        requiresConditions: _strings(json['requires_conditions']),
      );

  final String requiresCondition;
  final List<String> files;
  final List<String> requiresConditions;

  Map<String, dynamic> toJson() => {
    'requires_condition': requiresCondition,
    'files': files,
    if (requiresConditions.isNotEmpty)
      'requires_conditions': requiresConditions,
  };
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

/// Unified M0 v3.3 Skill text limits across all 6 Starry repositories.
const int kMaxSkillTextEntries = 512;
const int kMaxSkillSingleEntryBytes = 256 * 1024;
const int kMaxSkillTotalTextBytes = 4 * 1024 * 1024;

const Set<String> _allowedSkillTextApplicationTypes = {
  'application/json',
  'application/yaml',
  'application/x-yaml',
  'application/toml',
  'application/xml',
  'application/javascript',
  'application/typescript',
  'application/sql',
  'application/graphql',
  'application/x-sh',
  'application/x-python-code',
};

/// Returns true iff [mediaType] is an allowed UTF-8 text media type for Skill
/// files. Binary MIME types (images, audio, archives, octet-stream) are
/// rejected; binary assets must be referenced via `asset://<uuid>`.
bool isAllowedSkillTextMediaType(String mediaType) {
  final base = mediaType.split(';').first.trim().toLowerCase();
  if (base.isEmpty) return false;
  if (base.startsWith('text/')) return true;
  if (_allowedSkillTextApplicationTypes.contains(base)) return true;
  return base.endsWith('+json') ||
      base.endsWith('+xml') ||
      base.endsWith('+yaml');
}

/// Validates UTF-8 text payload for a Skill entry (no NUL bytes, <= 256 KiB).
int validateSkillTextContent(String text) {
  if (text.contains('\x00')) {
    throw const FormatException('Skill text content must not contain NUL bytes');
  }
  final byteLen = utf8.encode(text).length;
  if (byteLen > kMaxSkillSingleEntryBytes) {
    throw const FormatException('Skill text entry exceeds 256 KiB limit');
  }
  return byteLen;
}

/// File content owned by a skill. Bytes are copied and cannot be mutated by a
/// caller after an import plan or runtime snapshot has been formed.
class SkillFile {
  SkillFile({
    required String path,
    required Uint8List bytes,
    this.mediaType = 'text/markdown',
  }) : path = validateSkillPath(path),
       bytes = Uint8List.fromList(bytes).asUnmodifiableView();

  factory SkillFile.text(String path, String text) => SkillFile(
    path: path,
    bytes: Uint8List.fromList(utf8.encode(text)),
    mediaType: 'text/markdown',
  );

  factory SkillFile.fromJson(Map<String, dynamic> json) {
    final path = _text(json, 'path');
    final mediaType = _text(json, 'media_type');
    if (json.containsKey('content_text')) {
      final text = _text(json, 'content_text', allowEmpty: true);
      validateSkillTextContent(text);
      return SkillFile(
        path: path,
        bytes: Uint8List.fromList(utf8.encode(text)),
        mediaType: mediaType,
      );
    }
    return SkillFile(
      path: path,
      bytes: base64Decode(_text(json, 'content', allowEmpty: true)),
      mediaType: mediaType,
    );
  }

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
    List<String>? hostedEagerPaths,
    Map<String, SkillConditionalPaths> conditionalPaths = const {},
  }) : tags = List.unmodifiable(tags),
       eagerPaths = List.unmodifiable(eagerPaths),
       hostedEagerPaths = hostedEagerPaths == null
           ? null
           : List.unmodifiable(hostedEagerPaths),
       conditionalPaths = Map.unmodifiable(conditionalPaths),
       requiredTools = List.unmodifiable(requiredTools) {
    for (final path in [...eagerPaths, ...?hostedEagerPaths]) {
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
        hostedEagerPaths: json.containsKey('hosted_eager_paths')
            ? _requiredStrings(json['hosted_eager_paths'])
            : null,
        conditionalPaths: _conditionalPaths(json['conditional_paths']),
        requiredTools: _strings(json['required_tools']),
      );

  factory SkillReadMetadata.fromSkill(SkillAsset skill) => SkillReadMetadata(
    displayName: skill.displayName,
    summary: skill.summary,
    scope: skill.scope,
    tags: skill.tags,
    eagerPaths: skill.eagerPaths,
    hostedEagerPaths: skill.hostedEagerPaths,
    conditionalPaths: skill.conditionalPaths,
    requiredTools: skill.requiredTools,
  );

  final String displayName;
  final String summary;
  final SkillScope scope;
  final List<String> tags;
  final List<String> eagerPaths;
  final List<String>? hostedEagerPaths;
  final Map<String, SkillConditionalPaths> conditionalPaths;
  final List<String> requiredTools;
}

/// Multi-file guidance. Display metadata is independent of the original
/// standard document; runtime instructions always come from its file tree.
class SkillAsset {
  /// Forge's machine-readable path declarations use single-line JSON values
  /// inside YAML frontmatter. Invalid declarations never become unrestricted
  /// file access. Standard documents without these keys need only name/summary.
  factory SkillAsset.fromFiles({
    required String id,
    required List<SkillFile> files,
  }) {
    final entry = files.where((file) => file.path == 'SKILL.md').firstOrNull;
    final document = entry == null
        ? null
        : codexParseSkill(entry.readText()).document;
    if (document == null) {
      throw const FormatException('Invalid SKILL.md');
    }
    final fields = skillLoadingMetadata(entry!.readText());
    return SkillAsset(
      id: id,
      displayName: document.name,
      summary: document.description,
      files: files,
      scope: fields.containsKey('hosted_eager_paths')
          ? SkillScope.characterBound
          : SkillScope.general,
      eagerPaths: _strings(fields['eager_paths']),
      hostedEagerPaths: fields.containsKey('hosted_eager_paths')
          ? _requiredStrings(fields['hosted_eager_paths'])
          : null,
      conditionalPaths: _conditionalPaths(fields['conditional_paths']),
    )..validateForUse();
  }

  SkillAsset({
    required this.id,
    required this.displayName,
    required this.summary,
    required List<SkillFile> files,
    this.scope = SkillScope.general,
    List<String> tags = const [],
    List<String> eagerPaths = const [],
    List<String>? hostedEagerPaths,
    Map<String, SkillConditionalPaths> conditionalPaths = const {},
    List<String> requiredTools = const [],
    this.sourceRepositoryId,
    this.sourceRevisionId,
    String? coverContentHash,
    Map<String, dynamic> annotations = const {},
  }) : coverContentHash = validateAssetCoverHash(coverContentHash),
       files = List.unmodifiable(files),
       tags = List.unmodifiable(tags),
       eagerPaths = List.unmodifiable(eagerPaths),
       hostedEagerPaths = hostedEagerPaths == null
           ? null
           : List.unmodifiable(hostedEagerPaths),
       conditionalPaths = Map.unmodifiable(conditionalPaths),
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
    final hosted = hostedEagerPaths ?? const <String>[];
    if (hosted.toSet().length != hosted.length) {
      throw const FormatException('Duplicate hosted eager skill file');
    }
    final conditionalFiles = <String>{};
    for (final row in conditionalPaths.entries) {
      if (row.key != row.value.requiresCondition ||
          const {
            'default',
            'author_only',
            'author-only',
            'excluded',
          }.contains(row.key)) {
        throw const FormatException('Conditional Skill identity mismatch');
      }
      for (final path in row.value.files) {
        if (!conditionalFiles.add(path) ||
            eagerPaths.contains(path) ||
            hosted.contains(path) ||
            path == 'SKILL.md') {
          throw const FormatException('Overlapping conditional Skill paths');
        }
      }
    }
    void visit(String id, Set<String> active) {
      if (!active.add(id)) {
        throw const FormatException('Cyclic Skill condition prerequisites');
      }
      for (final required
          in conditionalPaths[id]?.requiresConditions ?? const <String>[]) {
        visit(required, {...active});
      }
    }

    for (final id in conditionalPaths.keys) {
      visit(id, {});
    }
    for (final path in [...hosted, ...conditionalFiles]) {
      validateSkillPath(path);
      if (!files.any((file) => file.path == path)) {
        throw const FormatException('Missing hosted or conditional Skill file');
      }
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
    hostedEagerPaths: json.containsKey('hosted_eager_paths')
        ? _requiredStrings(json['hosted_eager_paths'])
        : null,
    conditionalPaths: _conditionalPaths(json['conditional_paths']),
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
  final List<String>? hostedEagerPaths;
  final Map<String, SkillConditionalPaths> conditionalPaths;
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
    final declared = skillLoadingMetadata(file('SKILL.md')!.readText());
    final metadata = toJson();
    for (final field in declared.entries) {
      final stored =
          metadata[field.key] ??
          (field.key == 'conditional_paths' ? const <String, dynamic>{} : null);
      final declaredValue = field.key == 'conditional_paths'
          ? _conditionalPaths(
              field.value,
            ).map((key, value) => MapEntry(key, value.toJson()))
          : field.value;
      if (jsonEncode(_orderedSkillJson(declaredValue)) !=
          jsonEncode(_orderedSkillJson(stored))) {
        throw FormatException(
          'Skill loading metadata differs from SKILL.md: ${field.key}',
        );
      }
    }
    for (final path in {
      ...eagerPaths,
      ...?hostedEagerPaths,
      for (final branch in conditionalPaths.values) ...branch.files,
    }) {
      file(path)!.readText();
    }
  }

  SkillAsset withDocumentLoadingMetadata() {
    final entry = file('SKILL.md');
    if (entry == null) return this;
    final declared = skillLoadingMetadata(entry.readText());
    return declared.isEmpty
        ? this
        : SkillAsset.fromJson({...toJson(), ...declared});
  }

  /// Freezes the prompt-only portion; optional references remain available for
  /// explicit, scoped reads and are not silently bulk injected.
  String instructionText({
    bool hosted = false,
    SkillLoadMode loadMode = SkillLoadMode.eager,
    Set<String> unlockedConditions = const {},
    Set<String> excludedPaths = const {},
  }) {
    validateForUse();
    final paths = runtimePaths(
      hosted: hosted,
      loadMode: loadMode,
      unlockedConditions: unlockedConditions,
    );
    return [
      if (!hosted ||
          (hostedEagerPaths == null && loadMode == SkillLoadMode.eager))
        file('SKILL.md')!.readText(),
      for (final path in paths)
        if (path != 'SKILL.md' && !excludedPaths.contains(path))
          '--- reference: $path ---\n${file(path)!.readText()}',
    ].join('\n\n');
  }

  List<String> runtimePaths({
    bool hosted = false,
    SkillLoadMode loadMode = SkillLoadMode.eager,
    Set<String> unlockedConditions = const {},
  }) {
    if (!hosted) return eagerPaths;
    bool unlocked(String id) =>
        unlockedConditions.contains(id) &&
        (conditionalPaths[id]?.requiresConditions.every(unlocked) ?? true);
    return [
      if (loadMode == SkillLoadMode.eager) ...?hostedEagerPaths,
      if (loadMode == SkillLoadMode.eager && hostedEagerPaths == null)
        ...eagerPaths,
      for (final branch in conditionalPaths.values)
        if (unlocked(branch.requiresCondition)) ...branch.files,
    ];
  }

  /// The tool-visible tree obeys the same admission decision as eager text.
  /// A hosted role exposes only its incremental files and a scoped entrypoint.
  List<SkillFile> runtimeFiles({
    bool hosted = false,
    SkillLoadMode loadMode = SkillLoadMode.eager,
    Set<String> unlockedConditions = const {},
    Set<String> excludedPaths = const {},
  }) {
    validateForUse();
    final admitted = runtimePaths(
      hosted: hosted,
      loadMode: loadMode,
      unlockedConditions: unlockedConditions,
    ).toSet()..removeAll(excludedPaths);
    if (hosted &&
        (hostedEagerPaths != null ||
            loadMode == SkillLoadMode.conditionalOnly)) {
      final parsed = document!;
      return [
        SkillFile.text(
          'SKILL.md',
          '---\nname: ${parsed.name}\n'
              'description: ${parsed.description}\n---\n'
              '${instructionText(hosted: true, loadMode: loadMode, unlockedConditions: unlockedConditions, excludedPaths: excludedPaths)}',
        ),
        for (final file in files)
          if (admitted.contains(file.path) && file.path != 'SKILL.md') file,
      ];
    }
    final withheld = {
      for (final branch in conditionalPaths.values)
        for (final path in branch.files)
          if (!admitted.contains(path)) path,
    };
    return files
        .where(
          (file) =>
              !withheld.contains(file.path) &&
              !excludedPaths.contains(file.path),
        )
        .toList();
  }

  SkillAsset copyWith({
    String? id,
    String? displayName,
    String? summary,
    List<SkillFile>? files,
    SkillScope? scope,
    List<String>? tags,
    List<String>? eagerPaths,
    DraftField<List<String>?>? hostedEagerPaths,
    Map<String, SkillConditionalPaths>? conditionalPaths,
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
    hostedEagerPaths: hostedEagerPaths == null
        ? this.hostedEagerPaths
        : hostedEagerPaths.value,
    conditionalPaths: conditionalPaths ?? this.conditionalPaths,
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
    if (hostedEagerPaths != null) 'hosted_eager_paths': hostedEagerPaths,
    if (conditionalPaths.isNotEmpty)
      'conditional_paths': {
        for (final row in conditionalPaths.entries) row.key: row.value.toJson(),
      },
    'required_tools': requiredTools,
    'files': files.map((file) => file.toJson()).toList(),
    if (sourceRepositoryId != null) 'source_repository_id': sourceRepositoryId,
    if (sourceRevisionId != null) 'source_revision_id': sourceRevisionId,
    if (coverContentHash != null) 'cover_content_hash': coverContentHash,
    'annotations': annotations,
  };
}

Map<String, dynamic> skillLoadingMetadata(String source) {
  const keys = {'eager_paths', 'hosted_eager_paths', 'conditional_paths'};
  final lines = source.trimLeft().split('\n');
  if (lines.isEmpty || lines.first.trim() != '---') return {};
  final fields = <String, dynamic>{};
  for (final line in lines.skip(1)) {
    if (line.trim() == '---') break;
    if (line.startsWith(' ') || line.startsWith('\t')) continue;
    final colon = line.indexOf(':');
    if (colon < 0) continue;
    final key = line.substring(0, colon).trim();
    if (!keys.contains(key)) continue;
    if (fields.containsKey(key)) {
      throw FormatException('Duplicate Skill loading field: $key');
    }
    final value = jsonDecode(line.substring(colon + 1).trim());
    if (value == null) {
      throw FormatException('Invalid Skill loading field: $key');
    }
    fields[key] = value;
  }
  return fields;
}

/// Sparse settings applied in order: author, user, session, then current turn.
class SkillBindingConfiguration {
  const SkillBindingConfiguration({
    this.enabled,
    this.activation,
    this.required,
    this.sortOrder,
    this.purpose,
    this.loadMode,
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
      loadMode: json['load_mode'] == null
          ? null
          : _enumValue<SkillLoadMode>(
              SkillLoadMode.values,
              json['load_mode'],
              (value) => value.wireValue,
              SkillLoadMode.eager,
            ),
    );
  }

  final bool? enabled;
  final SkillActivation? activation;
  final bool? required;
  final int? sortOrder;
  final String? purpose;
  final SkillLoadMode? loadMode;

  SkillBindingConfiguration overlay(SkillBindingConfiguration next) =>
      SkillBindingConfiguration(
        enabled: next.enabled ?? enabled,
        activation: next.activation ?? activation,
        required: next.required ?? required,
        sortOrder: next.sortOrder ?? sortOrder,
        purpose: next.purpose ?? purpose,
        loadMode: next.loadMode ?? loadMode,
      );

  Map<String, dynamic> toJson() => {
    if (enabled != null) 'enabled': enabled,
    if (activation != null) 'activation': activation!.wireValue,
    if (required != null) 'required': required,
    if (sortOrder != null) 'sort_order': sortOrder,
    if (purpose != null) 'purpose': purpose,
    if (loadMode != null) 'load_mode': loadMode!.wireValue,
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
    SkillLoadMode? loadMode,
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
         loadMode: loadMode,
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
    loadMode: SkillBindingConfiguration.fromJson(json).loadMode,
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
  SkillLoadMode get loadMode =>
      effectiveConfiguration().loadMode ?? SkillLoadMode.eager;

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
    SkillLoadMode? loadMode,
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
    loadMode: loadMode ?? userConfiguration.loadMode,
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

Object? _orderedSkillJson(Object? value) {
  if (value is Map) {
    final keys = value.keys.cast<String>().toList()..sort();
    return {for (final key in keys) key: _orderedSkillJson(value[key])};
  }
  if (value is List) return value.map(_orderedSkillJson).toList();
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

List<String> _requiredStrings(Object? raw) {
  if (raw == null) {
    throw const FormatException('Expected explicit Skill path array');
  }
  return _strings(raw);
}

Map<String, SkillConditionalPaths> _conditionalPaths(Object? raw) {
  if (raw == null) return {};
  if (raw is! Map ||
      raw.keys.any((key) => key is! String) ||
      raw.values.any((value) => value is! Map)) {
    throw const FormatException('Invalid conditional Skill map');
  }
  return {
    for (final entry in raw.entries)
      entry.key as String: SkillConditionalPaths.fromJson(
        (entry.value as Map).cast<String, dynamic>(),
      ),
  };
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
