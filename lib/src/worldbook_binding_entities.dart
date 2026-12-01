import 'package:starry_prompt_compiler/starry_prompt_compiler.dart'
    show Worldbook, worldbookContentDigest;

/// How a bound worldbook is attached to its owner.
///
/// This is the binding's identity, not one of its attributes: `embedded` means
/// the book is a constituent part of the card and an export must carry its
/// content, `reference` means the book is independent and shared, so an export
/// only points at it. Re-attaching a book differently is a delete plus a create,
/// which is why the backend lists `reference_type` among the binding's immutable
/// anchors.
///
/// The vocabulary is deliberately the backend's own: `asset_bindings.reference_type`
/// already answers the identical "in what capacity is this attached" question for
/// media, with `reference` as its column default. Reusing the names keeps one
/// mental model instead of inventing a second one for worldbooks.
enum WorldbookBindingReferenceType {
  /// The worldbook exists independently; the binding only points at it.
  reference('reference'),

  /// The worldbook is part of the owning card and travels with it on export.
  embedded('embedded');

  const WorldbookBindingReferenceType(this.wireValue);

  /// The value written to and read from storage, the catalog API, and packages.
  final String wireValue;

  /// Resolves a stored value, treating anything unrecognised as [reference].
  ///
  /// Absent resolves to [reference] because that is what a binding written
  /// before this field existed means, and it is the safe direction to be wrong
  /// in: treating an embedded book as a reference exports one book too few,
  /// which the owner can see and fix, whereas the opposite would pack every book
  /// they merely linked into a card they hand out.
  static WorldbookBindingReferenceType fromWire(Object? value) {
    if (value is String) {
      final normalized = value.trim();
      for (final candidate in WorldbookBindingReferenceType.values) {
        if (candidate.wireValue == normalized) {
          return candidate;
        }
      }
    }
    return WorldbookBindingReferenceType.reference;
  }
}

/// One character → worldbook attachment.
///
/// Lives in the shared entity package rather than in the app because three
/// independent consumers need the same shape: durable storage, the catalog API,
/// and the `.starry` exchange package. A second declaration for the packaging
/// layer would be two representations of one fact.
///
/// Scoped to the **character**, not to a preset. What a character knows is not a
/// per-preset presentation choice — unlike artwork or a Live2D model, which two
/// presets of one character can legitimately swap.
class CharacterWorldbookBinding {
  const CharacterWorldbookBinding({
    required this.id,
    required this.characterId,
    required this.worldbookId,
    required this.createdAt,
    required this.updatedAt,
    this.enabled = true,
    this.referenceType = WorldbookBindingReferenceType.reference,
    this.pinnedRevision,
    this.pinnedContentDigest,
  });

  /// Reads a binding from its wire form, as written by [toJson].
  ///
  /// Tolerant in exactly one direction: a missing or unknown `reference_type`
  /// resolves to `reference` rather than failing, while a missing id, character
  /// or worldbook is fatal — a binding that names no worldbook is not a
  /// degraded binding, it is not a binding.
  factory CharacterWorldbookBinding.fromJson(Map<String, dynamic> json) {
    final revision = json['pinned_revision'];
    final digest = json['pinned_content_digest'];
    if ((revision == null) != (digest == null)) {
      throw const FormatException('Pinned revision requires a content digest');
    }
    return CharacterWorldbookBinding(
      id: _requiredString(json['id'], 'characterWorldbookBinding.id'),
      characterId: _requiredString(
        json['character_id'],
        'characterWorldbookBinding.character_id',
      ),
      worldbookId: _requiredString(
        json['worldbook_id'],
        'characterWorldbookBinding.worldbook_id',
      ),
      // Absent means enabled: the backend column defaults to true, and a binding
      // that exists but does nothing is not a state any writer produces.
      enabled: json['enabled'] != false,
      pinnedRevision: revision == null
          ? null
          : _requiredString(revision, 'pinned_revision'),
      pinnedContentDigest: digest == null
          ? null
          : _requiredString(digest, 'pinned_content_digest'),
      referenceType: WorldbookBindingReferenceType.fromWire(
        json['reference_type'],
      ),
      createdAt: _requiredTimestamp(
        json['created_at'],
        'characterWorldbookBinding.created_at',
      ),
      updatedAt: _requiredTimestamp(
        json['updated_at'],
        'characterWorldbookBinding.updated_at',
      ),
    );
  }

  final String id;
  final String characterId;
  final String worldbookId;
  final bool enabled;

  /// Whether the bound worldbook is part of this character or referenced by it.
  final WorldbookBindingReferenceType referenceType;
  final String? pinnedRevision;
  final String? pinnedContentDigest;

  bool matchesPinnedContent(Worldbook book) => pinnedRevision == null
      ? pinnedContentDigest == null
      : pinnedRevision!.isNotEmpty &&
            pinnedContentDigest == worldbookContentDigest(book);
  final DateTime createdAt;
  final DateTime updatedAt;

  /// [referenceType] is intentionally absent: it is the binding's identity, so
  /// changing it means deleting this binding and creating another one. The
  /// backend rejects an in-place change with an immutable-field error.
  CharacterWorldbookBinding copyWith({
    String? characterId,
    String? worldbookId,
    bool? enabled,
    DateTime? updatedAt,
  }) {
    return CharacterWorldbookBinding(
      id: id,
      characterId: characterId ?? this.characterId,
      worldbookId: worldbookId ?? this.worldbookId,
      enabled: enabled ?? this.enabled,
      referenceType: referenceType,
      pinnedRevision: pinnedRevision,
      pinnedContentDigest: pinnedContentDigest,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// The wire form, shared by storage, the catalog API and `.starry` packages.
  ///
  /// `reference_type` is always written, including its default value: a catalog
  /// update is a full replacement, so a key omitted here would be deleted
  /// server side.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'character_id': characterId,
      'worldbook_id': worldbookId,
      'enabled': enabled,
      'reference_type': referenceType.wireValue,
      if (pinnedRevision != null) 'pinned_revision': pinnedRevision,
      if (pinnedContentDigest != null)
        'pinned_content_digest': pinnedContentDigest,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is CharacterWorldbookBinding &&
      other.id == id &&
      other.characterId == characterId &&
      other.worldbookId == worldbookId &&
      other.enabled == enabled &&
      other.referenceType == referenceType &&
      other.pinnedRevision == pinnedRevision &&
      other.pinnedContentDigest == pinnedContentDigest &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    characterId,
    worldbookId,
    enabled,
    referenceType,
    pinnedRevision,
    pinnedContentDigest,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'CharacterWorldbookBinding($id: $characterId -> $worldbookId, '
      'enabled: $enabled, referenceType: ${referenceType.wireValue})';

  static String _requiredString(Object? value, String field) {
    if (value is String && value.trim().isNotEmpty) {
      return value;
    }
    throw FormatException('$field must be a non-empty string', value);
  }

  static DateTime _requiredTimestamp(Object? value, String field) {
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) {
        return parsed.toUtc();
      }
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    throw FormatException('$field must be a timestamp', value);
  }
}
