import 'package:flutter/widgets.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/providers/undo_provider.dart';

/// Captures the editor controllers in scope at [hostContext] and returns
/// [child] wrapped in [InheritedControllerScope]s that re-provide them.
///
/// Routes and overlays build under the root navigator, which can sit *above*
/// the scopes a host app inserts around the embedded editor. Wrapping their
/// content with this helper lets it resolve the controllers exactly as widgets
/// inside the editor do. Controllers not in scope at [hostContext] are skipped.
Widget reprovideEditorControllerScopes(BuildContext hostContext, Widget child) {
  return provideEditorControllerScopes(
    shell: InheritedControllerScope.maybeOf<ShellProvider>(hostContext, listen: false),
    preferences: InheritedControllerScope.maybeOf<AppPreferences>(hostContext, listen: false),
    app: InheritedControllerScope.maybeOf<AppProvider>(hostContext, listen: false),
    layers: InheritedControllerScope.maybeOf<LayersProvider>(hostContext, listen: false),
    undo: InheritedControllerScope.maybeOf<UndoProvider>(hostContext, listen: false),
    child: child,
  );
}

/// Wraps [child] in the editor's controller scopes, outermost first: [shell],
/// [preferences], [app], [layers], [undo]. A null controller adds no scope.
///
/// With a [shell], [child] also gets an [EditorInteractionDensity], so the
/// editor's controls follow the input and the control-size setting wherever
/// the scopes are provided.
///
/// The one place that nesting is spelled out: the app shell, widget previews,
/// routes re-providing a host's scopes and test harnesses all build on it.
Widget provideEditorControllerScopes({
  required Widget child,
  ShellProvider? shell,
  AppPreferences? preferences,
  AppProvider? app,
  LayersProvider? layers,
  UndoProvider? undo,
}) {
  Widget content = shell == null
      ? child
      : EditorInteractionDensity(
          shell: shell,
          preferences: preferences,
          child: child,
        );
  content = _wrapInScope<UndoProvider>(undo, content);
  content = _wrapInScope<LayersProvider>(layers, content);
  content = _wrapInScope<AppProvider>(app, content);
  content = _wrapInScope<AppPreferences>(preferences, content);
  content = _wrapInScope<ShellProvider>(shell, content);
  return content;
}

/// Wraps [child] in an [InheritedControllerScope] exposing [controller], or
/// returns [child] unchanged when the caller had no such controller in scope.
Widget _wrapInScope<T extends Listenable>(T? controller, Widget child) {
  return controller == null
      ? child
      : InheritedControllerScope<T>(
          controller: controller,
          child: child,
        );
}
