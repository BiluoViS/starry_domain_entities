import 'instant_storage.dart';

enum PersonaLockType { none, chat, character, defaultLock }

enum PersonaDescriptionPosition {
  beforeChar,
  afterChar,
  atDepth,
  inSystemPrompt,
  topAN,
  bottomAN,
}

enum PersonaDescriptionRole { system, user, assistant }

const _unchanged = Object();

class PersonaConnection {
  const PersonaConnection({
    this.characterId,
    this.groupId,
    this.lockType = PersonaLockType.none,
  });

  factory PersonaConnection.fromJson(Map<String, dynamic> json) =>
      PersonaConnection(
        characterId: json['characterId'] as String?,
        groupId: json['groupId'] as String?,
        lockType: _enumValue(
          json['lockType'],
          PersonaLockType.values,
          PersonaLockType.none,
        ),
      );

  final String? characterId;
  final String? groupId;
  final PersonaLockType lockType;

  PersonaConnection copyWith({
    Object? characterId = _unchanged,
    Object? groupId = _unchanged,
    PersonaLockType? lockType,
  }) => PersonaConnection(
    characterId: identical(characterId, _unchanged)
        ? this.characterId
        : characterId as String?,
    groupId: identical(groupId, _unchanged) ? this.groupId : groupId as String?,
    lockType: lockType ?? this.lockType,
  );

  Map<String, dynamic> toJson() => {
    'characterId': characterId,
    'groupId': groupId,
    'lockType': lockType.name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PersonaConnection &&
          characterId == other.characterId &&
          groupId == other.groupId &&
          lockType == other.lockType;

  @override
  int get hashCode => Object.hash(characterId, groupId, lockType);
}

class PersonaDescriptionSettings {
  const PersonaDescriptionSettings({
    this.position = PersonaDescriptionPosition.beforeChar,
    this.depth = 0,
    this.role = PersonaDescriptionRole.system,
  });

  factory PersonaDescriptionSettings.fromJson(Map<String, dynamic> json) =>
      PersonaDescriptionSettings(
        position: _enumValue(
          json['position'],
          PersonaDescriptionPosition.values,
          PersonaDescriptionPosition.beforeChar,
        ),
        depth: (json['depth'] as num?)?.toInt() ?? 0,
        role: _enumValue(
          json['role'],
          PersonaDescriptionRole.values,
          PersonaDescriptionRole.system,
        ),
      );

  final PersonaDescriptionPosition position;
  final int depth;
  final PersonaDescriptionRole role;

  PersonaDescriptionSettings copyWith({
    PersonaDescriptionPosition? position,
    int? depth,
    PersonaDescriptionRole? role,
  }) => PersonaDescriptionSettings(
    position: position ?? this.position,
    depth: depth ?? this.depth,
    role: role ?? this.role,
  );

  Map<String, dynamic> toJson() => {
    'position': position.name,
    'depth': depth,
    'role': role.name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PersonaDescriptionSettings &&
          position == other.position &&
          depth == other.depth &&
          role == other.role;

  @override
  int get hashCode => Object.hash(position, depth, role);
}

/// Complete user persona asset. Hosts own IDs, timestamps and binding resources.
class Persona {
  const Persona({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.avatarPath,
    this.isDefault = false,
    List<PersonaConnection> connections = const [],
    this.descriptionSettings = const PersonaDescriptionSettings(),
    this.systemPromptOverride,
    this.postHistoryInstructions,
    List<String> tags = const [],
    this.creatorNotes = '',
    this.isFavorite = false,
  }) : _connections = connections,
       _tags = tags;

  factory Persona.fromJson(Map<String, dynamic> json) => Persona(
    id: json['id'] as String,
    name: json['name'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
    updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
    description: json['description'] as String? ?? '',
    avatarPath: json['avatarPath'] as String?,
    isDefault: json['isDefault'] as bool? ?? false,
    connections:
        (json['connections'] as List?)
            ?.map(
              (value) => PersonaConnection.fromJson(
                Map<String, dynamic>.from(value as Map),
              ),
            )
            .toList() ??
        const [],
    descriptionSettings: json['descriptionSettings'] == null
        ? const PersonaDescriptionSettings()
        : PersonaDescriptionSettings.fromJson(
            Map<String, dynamic>.from(json['descriptionSettings'] as Map),
          ),
    systemPromptOverride: json['systemPromptOverride'] as String?,
    postHistoryInstructions: json['postHistoryInstructions'] as String?,
    tags: (json['tags'] as List?)?.cast<String>() ?? const [],
    creatorNotes: json['creatorNotes'] as String? ?? '',
    isFavorite: json['isFavorite'] as bool? ?? false,
  );

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String description;
  final String? avatarPath;
  final bool isDefault;
  final List<PersonaConnection> _connections;
  List<PersonaConnection> get connections => List.unmodifiable(_connections);
  final PersonaDescriptionSettings descriptionSettings;
  final String? systemPromptOverride;
  final String? postHistoryInstructions;
  final List<String> _tags;
  List<String> get tags => List.unmodifiable(_tags);
  final String creatorNotes;
  final bool isFavorite;

  Persona copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? description,
    Object? avatarPath = _unchanged,
    bool? isDefault,
    List<PersonaConnection>? connections,
    PersonaDescriptionSettings? descriptionSettings,
    Object? systemPromptOverride = _unchanged,
    Object? postHistoryInstructions = _unchanged,
    List<String>? tags,
    String? creatorNotes,
    bool? isFavorite,
  }) => Persona(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    description: description ?? this.description,
    avatarPath: identical(avatarPath, _unchanged)
        ? this.avatarPath
        : avatarPath as String?,
    isDefault: isDefault ?? this.isDefault,
    connections: connections ?? _connections,
    descriptionSettings: descriptionSettings ?? this.descriptionSettings,
    systemPromptOverride: identical(systemPromptOverride, _unchanged)
        ? this.systemPromptOverride
        : systemPromptOverride as String?,
    postHistoryInstructions: identical(postHistoryInstructions, _unchanged)
        ? this.postHistoryInstructions
        : postHistoryInstructions as String?,
    tags: tags ?? _tags,
    creatorNotes: creatorNotes ?? this.creatorNotes,
    isFavorite: isFavorite ?? this.isFavorite,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': instantToStorageString(createdAt),
    'updatedAt': instantToStorageString(updatedAt),
    'description': description,
    'avatarPath': avatarPath,
    'isDefault': isDefault,
    'connections': _connections.map((value) => value.toJson()).toList(),
    'descriptionSettings': descriptionSettings.toJson(),
    'systemPromptOverride': systemPromptOverride,
    'postHistoryInstructions': postHistoryInstructions,
    'tags': _tags,
    'creatorNotes': creatorNotes,
    'isFavorite': isFavorite,
  };

  bool isConnectedToCharacter(String id) =>
      _connections.any((connection) => connection.characterId == id);
  bool isConnectedToGroup(String id) =>
      _connections.any((connection) => connection.groupId == id);
  PersonaConnection? getCharacterConnection(String id) {
    for (final connection in _connections) {
      if (connection.characterId == id) return connection;
    }
    return null;
  }

  PersonaConnection? getGroupConnection(String id) {
    for (final connection in _connections) {
      if (connection.groupId == id) return connection;
    }
    return null;
  }

  bool get isLockedToChat => _connections.any(
    (connection) => connection.lockType == PersonaLockType.chat,
  );
  bool get isLockedToCharacter => _connections.any(
    (connection) => connection.lockType == PersonaLockType.character,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Persona &&
          id == other.id &&
          name == other.name &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          description == other.description &&
          avatarPath == other.avatarPath &&
          isDefault == other.isDefault &&
          _listEquals(_connections, other._connections) &&
          descriptionSettings == other.descriptionSettings &&
          systemPromptOverride == other.systemPromptOverride &&
          postHistoryInstructions == other.postHistoryInstructions &&
          _listEquals(_tags, other._tags) &&
          creatorNotes == other.creatorNotes &&
          isFavorite == other.isFavorite;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    createdAt,
    updatedAt,
    description,
    avatarPath,
    isDefault,
    Object.hashAll(_connections),
    descriptionSettings,
    systemPromptOverride,
    postHistoryInstructions,
    Object.hashAll(_tags),
    creatorNotes,
    isFavorite,
  );
}

bool _listEquals<T>(List<T> left, List<T> right) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

T _enumValue<T extends Enum>(Object? raw, List<T> values, T defaultValue) {
  if (raw == null) return defaultValue;
  for (final value in values) {
    if (raw == value.name) return value;
  }
  throw const FormatException('Invalid persona enum value');
}
