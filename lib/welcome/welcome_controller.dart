import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/welcome/welcome_constants.dart';
import 'package:fpaint/welcome/welcome_phase.dart';

/// Decides when the welcome shows over the canvas, and what it shows.
///
/// Only the standalone app creates one, so an embedded editor never shows it.
/// On a first visit a painting makes itself and then fades behind an
/// invitation to draw; later visits get the invitation alone. It stays until
/// the user draws or opens something, so an empty canvas always says what to
/// do.
class WelcomeController extends ChangeNotifier {
  /// Creates a [WelcomeController] watching [layers] and [shell]; [start] does
  /// nothing unless [enabled].
  WelcomeController({
    required this.layers,
    required this.shell,
    required this.preferences,
    this.enabled = kIsWeb,
  });

  /// Whether this build greets the user: the web app, where a visitor lands on
  /// an empty canvas without having looked for a painting app.
  final bool enabled;

  /// The document the welcome shows over.
  final LayersProvider layers;

  /// Remembers whether the painting has played.
  final AppPreferences preferences;

  /// Knows whether the document came from a file.
  final ShellProvider shell;

  /// The tool the painting is using right now, for the side panel to point out.
  final ValueNotifier<ToolKind?> activeTool = ValueNotifier<ToolKind?>(null);

  /// How far the animation has run, from 0 to 1. Kept here so it carries on
  /// when the canvas view is rebuilt, as collapsing the side panel does.
  double progress = 0;

  late final Listenable _document = Listenable.merge(<Listenable>[layers, shell]);
  WelcomePhase _phase = WelcomePhase.off;
  bool _showsPainting = false;
  DateTime _startedAt = DateTime.now();

  /// Where the welcome stands.
  WelcomePhase get phase => _phase;

  /// Whether the painting plays, rather than the invitation alone.
  bool get showsPainting => _showsPainting;

  /// When the welcome started: the time of day it paints and signs.
  DateTime get startedAt => _startedAt;

  bool get _isDocumentUntouched => !layers.hasChanged && shell.loadedFileName.isEmpty;

  @override
  void dispose() {
    _document.removeListener(_handleDocumentChanged);
    activeTool.dispose();
    super.dispose();
  }

  /// Shows the welcome, unless the document already holds work such as a
  /// restored draft.
  void start() {
    if (!enabled || _phase != WelcomePhase.off || !_isDocumentUntouched) {
      return;
    }
    _startedAt = DateTime.now();
    _showsPainting = !preferences.welcomePaintingSeen;
    progress = _showsPainting ? 0 : WelcomeStyle.invitationStart;
    _phase = WelcomePhase.showing;
    _document.addListener(_handleDocumentChanged);
    unawaited(preferences.setWelcomePaintingSeen(true));
    notifyListeners();
  }

  /// Starts clearing the welcome: the user has begun.
  void leave() {
    if (_phase != WelcomePhase.showing) {
      return;
    }
    _document.removeListener(_handleDocumentChanged);
    _phase = WelcomePhase.leaving;
    activeTool.value = null;
    notifyListeners();
  }

  /// Removes the welcome once it has cleared.
  void finish() {
    if (_phase != WelcomePhase.leaving) {
      return;
    }
    _phase = WelcomePhase.off;
    notifyListeners();
  }

  void _handleDocumentChanged() {
    if (!_isDocumentUntouched) {
      leave();
    }
  }
}
