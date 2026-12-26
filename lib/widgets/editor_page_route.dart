import 'package:flutter/widgets.dart';
import 'package:fpaint/providers/editor_scopes.dart';

/// Pushes [page] over the editor at [context], with the editor's controllers.
///
/// The page is pushed directly, not by route name: a host app embedding the
/// editor has none of fPaint's named routes, and inserts the editor's scopes
/// below its navigator.
Future<void> pushEditorPage(BuildContext context, Widget page) {
  final Widget scopedPage = reprovideEditorControllerScopes(context, page);
  return Navigator.push<void>(
    context,
    PageRouteBuilder<void>(
      pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => scopedPage,
    ),
  );
}
