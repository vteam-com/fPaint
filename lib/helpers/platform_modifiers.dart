import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Whether [platform] is an Apple platform (macOS or iOS), where the primary
/// modifier is Command and the alternate modifier is Option.
bool isApplePlatformFor(TargetPlatform platform) {
  return platform == TargetPlatform.macOS || platform == TargetPlatform.iOS;
}

/// Whether the app is running on an Apple platform (see [isApplePlatformFor]).
bool get isApplePlatform => isApplePlatformFor(defaultTargetPlatform);

/// Whether the platform's alternate-action modifier is held: Option on Apple
/// platforms, Ctrl elsewhere.
///
/// Drives duplicate-on-drag for selections and origin-based flood fill.
bool isPrimaryAltModifierPressed() => CanvasModifierChords.current().primaryAlt;

/// A snapshot of the held modifier keys, read as fPaint's canvas chords.
///
/// The one place that maps keys to chords, so the gesture handler, the
/// keyboard shortcuts and the tools cannot disagree about which keys arm what.
/// Chords that share a key are ordered by escalation: Alt alone is the
/// eyedropper, adding the platform's primary key makes it the brush-size drag.
class CanvasModifierChords {
  /// Creates a snapshot of the given keys on [platform].
  const CanvasModifierChords({
    required this.platform,
    this.isAltPressed = false,
    this.isControlPressed = false,
    this.isMetaPressed = false,
    this.isShiftPressed = false,
  });

  /// The keys currently held on the hardware keyboard.
  factory CanvasModifierChords.current() {
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    return CanvasModifierChords(
      platform: defaultTargetPlatform,
      isAltPressed: keyboard.isAltPressed,
      isControlPressed: keyboard.isControlPressed,
      isMetaPressed: keyboard.isMetaPressed,
      isShiftPressed: keyboard.isShiftPressed,
    );
  }

  /// The platform whose key conventions apply.
  final TargetPlatform platform;

  /// Whether Alt (Option) is held.
  final bool isAltPressed;

  /// Whether Control is held.
  final bool isControlPressed;

  /// Whether Meta (Command) is held.
  final bool isMetaPressed;

  /// Whether Shift is held.
  final bool isShiftPressed;

  bool get _isApple => isApplePlatformFor(platform);

  /// The platform's primary modifier: Command on Apple platforms, Ctrl elsewhere.
  bool get _primary => _isApple ? isMetaPressed : isControlPressed;

  /// Option on Apple platforms, Ctrl elsewhere: duplicate-on-drag for
  /// selections and origin-based flood fill.
  bool get primaryAlt => _isApple ? isAltPressed : isControlPressed;

  /// Ctrl or Cmd on any platform: sample every visible layer (eyedropper,
  /// wand, fill) instead of only the selected one.
  bool get sampleAllLayers => isControlPressed || isMetaPressed;

  /// Alt alone: the momentary eyedropper. Adding Ctrl/Cmd escalates the chord
  /// into [brushSizeDrag], so the eyedropper must give way.
  bool get eyedropper => isAltPressed && !sampleAllLayers;

  /// Cmd+Option on Apple platforms, Ctrl+Alt elsewhere: hold-and-drag brush
  /// resize. Both keys are required so neither single-key chord arms it, and
  /// Ctrl+Alt stays inert on a Mac, where Ctrl+click is the secondary click.
  bool get brushSizeDrag => _primary && isAltPressed;

  /// Shift+Alt: clicking selects the topmost layer owning the pixel instead of
  /// drawing. Shift alone is selection math and Alt alone the eyedropper.
  bool get layerPicker => isShiftPressed && isAltPressed;
}
