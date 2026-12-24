import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:fpaint/constants/constants.dart';

/// Holds the transient label confirming a canvas gesture ("Undo", "Ellipse")
/// and clears it once it has lingered for [AppDrawingAssist.feedbackLinger].
class GestureFeedbackController extends ValueNotifier<String?> {
  /// Creates a controller showing nothing.
  GestureFeedbackController() : super(null);

  Timer? _hideTimer;

  /// Shows [label], replacing any label still up, and restarts the linger.
  void show(String label) {
    value = label;
    _hideTimer?.cancel();
    _hideTimer = Timer(AppDrawingAssist.feedbackLinger, () => value = null);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }
}
