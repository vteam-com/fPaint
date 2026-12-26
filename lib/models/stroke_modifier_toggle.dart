import 'package:flutter/foundation.dart';

/// A stroke modifier that is switched on and off as a whole: symmetry or the
/// ruler.
///
/// The narrow face the shared tool-options row needs, so the row depends on
/// this rather than on either modifier's full settings.
abstract interface class StrokeModifierToggle implements Listenable {
  /// Whether the modifier changes new strokes.
  bool get enabled;

  /// Turns the modifier on or off.
  void setEnabled(bool value);
}
