/// Owner-scoped prompt preset metadata.
library;

import 'instant_storage.dart';

class PromptProfileResource {
  const PromptProfileResource({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.extensions = const <String, dynamic>{},
    this.isDefault = false,
    this.isBuiltIn = false,
  });

  factory PromptProfileResource.fromJson(Map<String, dynamic> json) {
    return PromptProfileResource(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: json['description'] as String?,
      extensions: Map<String, dynamic>.from(
        json['extensions'] as Map? ?? const {},
      ),
      isDefault: json['isDefault'] == true,
      isBuiltIn: json['isBuiltIn'] == true,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          (throw const FormatException('Invalid prompt profile createdAt')),
      updatedAt:
          DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          (throw const FormatException('Invalid prompt profile updatedAt')),
    );
  }

  final String id;
  final String name;
  final String? description;
  final Map<String, dynamic> extensions;
  final bool isDefault;
  final bool isBuiltIn;
  final DateTime createdAt;
  final DateTime updatedAt;

  PromptProfileResource copyWith({
    String? id,
    String? name,
    String? description,
    Map<String, dynamic>? extensions,
    bool? isDefault,
    bool? isBuiltIn,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PromptProfileResource(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      extensions: extensions ?? this.extensions,
      isDefault: isDefault ?? this.isDefault,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    if (extensions.isNotEmpty) 'extensions': extensions,
    'isDefault': isDefault,
    'isBuiltIn': isBuiltIn,
    'createdAt': instantToStorageString(createdAt),
    'updatedAt': instantToStorageString(updatedAt),
  };
}
