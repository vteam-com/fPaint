import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/shell_provider.dart';

/// Publishes the active [InteractionLayoutProfile] so shared controls (icons,
/// icon buttons) size themselves for the current input: compact,
/// desktop-density controls under a mouse, larger targets under touch or pen.
///
/// [EditorInteractionDensity] installs it wherever the editor's controller
/// scopes are provided, so every page, dialog, and popup follows the same
/// density, in the app and inside a host app alike, and re-lays out when the
/// input modality or the control-size setting changes.
class InteractionDensity extends InheritedWidget {
  /// Creates a scope publishing [profile] to [child].
  const InteractionDensity({
    super.key,
    required this.profile,
    required super.child,
  });

  /// Profile used where no [InteractionDensity] is installed (tests, widget
  /// previews): the roomier touch sizing the controls were designed with.
  static const InteractionLayoutProfile fallback = AppInteractionProfiles.touch;

  /// The sizing profile for the current input modality.
  final InteractionLayoutProfile profile;

  /// The nearest profile, registering [context] to rebuild when it changes.
  static InteractionLayoutProfile of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<InteractionDensity>()?.profile ?? fallback;
  }

  @override
  bool updateShouldNotify(InteractionDensity oldWidget) => !identical(profile, oldWidget.profile);
}

/// Publishes [shell]'s [ShellProvider.interactionLayoutProfile] as an
/// [InteractionDensity], and keeps [ShellProvider.controlSize] in step with
/// the persisted [AppPreferences.controlSize] when [preferences] is given.
///
/// Part of `provideEditorControllerScopes`, so the binding lives in the
/// package: an embedding host gets the same density as the app without wiring
/// anything.
class EditorInteractionDensity extends StatefulWidget {
  /// Creates the density scope for [shell] around [child].
  const EditorInteractionDensity({
    super.key,
    required this.shell,
    required this.child,
    this.preferences,
  });

  /// The subtree that sizes its controls from the published profile.
  final Widget child;

  /// Persisted settings holding the control-size choice, when available.
  final AppPreferences? preferences;

  /// Shell state that resolves the profile.
  final ShellProvider shell;
  @override
  State<EditorInteractionDensity> createState() => _EditorInteractionDensityState();
}

class _EditorInteractionDensityState extends State<EditorInteractionDensity> {
  @override
  void initState() {
    super.initState();
    _bind(widget.preferences);
  }

  @override
  void dispose() {
    widget.preferences?.removeListener(_syncControlSize);
    super.dispose();
  }

  @override
  void didUpdateWidget(EditorInteractionDensity oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preferences != widget.preferences || oldWidget.shell != widget.shell) {
      oldWidget.preferences?.removeListener(_syncControlSize);
      _bind(widget.preferences);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.shell,
      builder: (BuildContext _, Widget? child) => InteractionDensity(
        profile: widget.shell.interactionLayoutProfile,
        child: child!,
      ),
      child: widget.child,
    );
  }

  /// Listens to [preferences] and adopts its current setting. Done silently:
  /// this runs while the tree builds, before anything below reads the profile.
  void _bind(AppPreferences? preferences) {
    if (preferences == null) {
      return;
    }
    preferences.addListener(_syncControlSize);
    widget.shell.syncControlSize(preferences.controlSize);
  }

  /// Applies a changed setting, which rebuilds everything sized by it.
  void _syncControlSize() {
    final AppPreferences? preferences = widget.preferences;
    if (preferences != null) {
      widget.shell.controlSize = preferences.controlSize;
    }
  }
}
