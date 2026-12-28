/// The part of the side panel the compact layout shows.
///
/// A phone has no room for both at a usable size, so its panel shows one at a
/// time behind two tabs, where the wider layouts stack them.
enum CompactPanelSection {
  /// The brushes, effects and elements, with the active tool's options.
  tools,

  /// The layer list.
  layers,
}
