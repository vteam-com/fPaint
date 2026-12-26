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
/// The first time, a painting makes itself and then fades behind an invitation
/// to draw, which stays until the user draws or opens something. After that the
/// web app shows the invitation alone, and an installed app shows nothing.
class WelcomeController extends ChangeNotifier {
  /// Creates a [WelcomeController] watching [layers] and [shell].
  WelcomeController({
    required this.layers,
    required this.shell,
    required this.preferences,
    this.invitesEveryVisit = kIsWeb,
  });

  /// Whether the invitation returns once the painting has played: on the web,
  /// where a visitor may come back rarely. Someone who opens an installed app
  /// every day does not need telling to draw.
  final bool invitesEveryVisit;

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

  /// Whether the user already knows this installed app: the painting has played,
  /// or they opened files with a version that had no welcome.
  bool get _isReturningAppUser =>
      !invitesEveryVisit && (preferences.welcomePaintingSeen || preferences.recentFiles.isNotEmpty);

  bool get _isDocumentUntouched => !layers.hasChanged && shell.loadedFileName.isEmpty;

  @override
  void dispose() {
    _document.removeListener(_handleDocumentChanged);
    activeTool.dispose();
    super.dispose();
  }

  /// Shows the welcome, unless the document already holds work such as a
  /// restored draft or the user already knows the installed app.
  void start() {
    if (_phase != WelcomePhase.off || !_isDocumentUntouched || _isReturningAppUser) {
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
