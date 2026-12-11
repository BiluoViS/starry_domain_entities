/// Authored exclusions. Engines compare these identities with resolved units.
class PromptDisableOverlay {
  const PromptDisableOverlay({
    this.disabledUnitIds = const <String>[],
    this.disabledSourceRefs = const <String>[],
  });

  final List<String> disabledUnitIds;
  final List<String> disabledSourceRefs;
}
