import 'world_book_draft.dart';
import 'world_book_models.dart';
import 'worldbook_entities.dart';
import 'world_info_position.dart';

/// Converts authored content; the host supplies row identity and storage state.
Worldbook canonicalWorldbookFromDraft(
  WorldBookDraft draft, {
  required String ownerUserId,
  required DateTime updatedAt,
  required DateTime localUpdatedAt,
  required String Function(String uid) entryId,
  String syncState = 'draft',
}) => Worldbook(
  id: draft.id,
  ownerUserId: ownerUserId,
  name: draft.name,
  description: draft.description,
  scanDepth: draft.scanDepth,
  tokenBudget: draft.tokenBudget,
  recursiveScanning: draft.recursiveScanning,
  maxRecursionDepth: draft.maxRecursionDepth,
  allowEntryCascade: draft.allowEntryCascade,
  tags: List<String>.from(draft.tags),
  creatorNotes: draft.creatorNotes,
  extensions: Map<String, dynamic>.from(draft.extensions),
  isSystem: false,
  visibilityScope: 'private',
  createdAt: draft.createdAt,
  updatedAt: updatedAt,
  syncState: syncState,
  localUpdatedAt: localUpdatedAt,
  entries: [
    for (final indexed in draft.entries.asMap().entries)
      canonicalWorldbookEntryFromModel(
        model: indexed.value,
        id: entryId(indexed.value.uid),
        worldbookId: draft.id,
        createdAt: draft.createdAt,
        updatedAt: updatedAt,
        syncState: syncState,
        localUpdatedAt: localUpdatedAt,
        insertionOrder: indexed.value.insertionOrder,
      ),
  ],
);

WorldBookDraft worldbookDraftFromAsset(Worldbook book) => WorldBookDraft(
  id: book.id,
  name: book.name,
  description: book.description,
  scanDepth: book.scanDepth,
  tokenBudget: book.tokenBudget,
  recursiveScanning: book.recursiveScanning,
  maxRecursionDepth: book.maxRecursionDepth,
  allowEntryCascade: book.allowEntryCascade,
  tags: List<String>.from(book.tags),
  creatorNotes: book.creatorNotes,
  extensions: Map<String, dynamic>.from(book.extensions),
  entries: book.entries.map(worldbookEntryModelFromAsset).toList(),
  createdAt: book.createdAt,
  modifiedAt: book.updatedAt,
);

WorldbookEntry canonicalWorldbookEntryFromModel({
  required WorldInfoEntryModel model,
  required String id,
  required String worldbookId,
  required DateTime createdAt,
  required DateTime updatedAt,
  required DateTime localUpdatedAt,
  required String syncState,
  required int insertionOrder,
}) {
  // The authored row already has typed fields for the advanced editor values.
  // Only the external exporter packs those values into st_extra. Persisting
  // that export shape here would create a second, competing source of truth.
  final extensions = Map<String, dynamic>.from(model.unmodeledExtensions);
  final extra = <String, dynamic>{
    ...?(extensions['st_extra'] as Map?)?.cast<String, dynamic>(),
    // The durable id is a resource id, not the imported numeric legacy id.
    if (model.id != null) 'id': model.id,
    // The typed durable vectorized column is a string. A matching bool marker
    // alone is needed to retain a foreign JSON boolean's original type.
    if (model.vectorized is bool) 'vectorized': model.vectorized,
  };
  final output = <String, dynamic>{
    ...?(extensions['outputPolicy'] as Map?)?.cast<String, dynamic>(),
  };
  if (model.outletName.isEmpty) {
    output.remove('outlet');
  } else {
    output['outlet'] = model.outletName;
  }
  extensions.remove('outletName');
  if (output.isEmpty) {
    extensions.remove('outputPolicy');
  } else {
    extensions['outputPolicy'] = output;
  }
  if (extra.isEmpty) {
    extensions.remove('st_extra');
  } else {
    extensions['st_extra'] = extra;
  }
  return WorldbookEntry(
    id: id,
    worldbookId: worldbookId,
    entryUid: model.uid,
    comment: model.comment,
    content: model.content,
    keys: List<String>.from(model.keys),
    secondaryKeys: List<String>.from(model.secondaryKeys),
    enabled: model.enabled,
    position: canonicalWorldInfoPosition(model.position),
    role: model.role,
    entryOrder: model.order,
    depth: model.depth,
    probability: model.probability,
    useProbability: model.useProbability,
    sticky: model.sticky,
    cooldown: model.cooldown,
    delay: model.delay,
    selectiveLogic: model.selectiveLogic,
    caseSensitive: model.caseSensitive,
    matchWholeWords: model.matchWholeWords,
    constant: model.constant,
    selective: model.selective,
    groupName: model.group,
    groupWeight: model.groupWeight,
    groupOverride: model.groupOverride,
    useGroup: model.useGroup,
    useGroupScoring: model.useGroupScoring,
    preventRecursion: model.preventRecursion,
    excludeRecursion: model.excludeRecursion,
    delayUntilRecursion: model.delayUntilRecursion,
    automationId: model.automationId,
    addMemo: model.addMemo,
    characterFilter: Map<String, dynamic>.from(
      model.characterFilter ?? const {},
    ),
    entryScanDepth: model.scanDepth,
    insertionOrder: insertionOrder,
    budgetPriority: model.budgetPriority,
    eligibility: model.eligibility,
    unitProjections: model.unitProjections,
    vectorizedValue: model.vectorized?.toString(),
    displayIndex: model.displayIndex,
    isFavorite: model.isFavorite,
    extensions: extensions,
    createdAt: createdAt,
    updatedAt: updatedAt,
    syncState: syncState,
    localUpdatedAt: localUpdatedAt,
  );
}

WorldInfoEntryModel worldbookEntryModelFromAsset(WorldbookEntry entry) {
  final extra = (entry.extensions['st_extra'] as Map?)?.cast<String, dynamic>();
  final output = (entry.extensions['outputPolicy'] as Map?)
      ?.cast<String, dynamic>();
  final legacyVectorized = extra?['vectorized'];
  final canonicalVectorized = entry.vectorizedValue;
  final vectorized = canonicalVectorized == null
      ? legacyVectorized
      : legacyVectorized is bool &&
            legacyVectorized.toString() == canonicalVectorized
      ? legacyVectorized
      : canonicalVectorized;
  return WorldInfoEntryModel.fromJson({
    ...entry.toJson(),
    'id': extra?['id'],
    'outlet_name':
        output?['outlet'] ??
        extra?['outlet_name'] ??
        entry.extensions['outletName'],
    // A historical bool type marker must agree with the canonical string.
    // Otherwise a stale extension copy must not overwrite the current value.
    'vectorized': vectorized,
  });
}
