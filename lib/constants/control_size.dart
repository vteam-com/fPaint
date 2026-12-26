/// The control-size setting: follow the input in use, or keep one size.
enum ControlSize {
  /// Follows the input in use: compact under a mouse or trackpad, large under
  /// touch or a pen.
  automatic,

  /// Always the compact, desktop-density controls.
  compact,

  /// Always the large, touch-sized controls.
  large;

  /// The value stored under [name], or [automatic] when [name] is unknown.
  static ControlSize fromName(String? name) => ControlSize.values.asNameMap()[name] ?? ControlSize.automatic;
}
