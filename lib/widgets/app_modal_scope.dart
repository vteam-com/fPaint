import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// How a dialog is drawn, which follows from the room it opens in.
enum AppModalForm {
  /// Attached to the bottom edge, under the thumb: a phone.
  sheet,

  /// Floating, with a margin all round: a tablet or a computer.
  card,
}

/// Tells a dialog, and the controls inside it, how they are being shown.
///
/// Installed by the functions that open a dialog, so no call site ever picks a
/// form. Outside of a dialog (the side panel, a widget preview) the controls
/// take their [AppModalForm.card] layout.
class AppModalScope extends InheritedWidget {
  /// Describes the dialog in [child].
  const AppModalScope({
    super.key,
    required this.form,
    required this.isShort,
    required this.keepsCanvasInView,
    required super.child,
  });

  /// Describes the dialog in [child], opened over an area of [size].
  AppModalScope.fromSize(
    Size size, {
    super.key,
    required this.keepsCanvasInView,
    required super.child,
  }) : form = WindowSizeClass.fromSize(size) == WindowSizeClass.compact ? AppModalForm.sheet : AppModalForm.card,
       isShort = size.height < AppLayout.compactHeightBreakpoint;

  /// Whether the dialog is a sheet or a card.
  final AppModalForm form;

  /// Whether there is little height, a phone on its side: the buttons then
  /// join the title, and tall content goes in two columns.
  final bool isShort;

  /// Whether the dialog adjusts what the canvas shows, so it stays low and
  /// narrow instead of taking the middle of the screen.
  final bool keepsCanvasInView;

  /// The scope of the dialog around [context], or null outside of one.
  static AppModalScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppModalScope>();

  /// Whether [context] is inside a sheet.
  static bool isSheet(BuildContext context) => maybeOf(context)?.form == AppModalForm.sheet;

  /// Padding for a full-width row (a list tile, a menu item) in [context].
  ///
  /// A dialog insets its content by [AppSpacing.large] already, so a row
  /// inside one takes none horizontally and lines up with the title; outside
  /// a dialog the row supplies the inset itself. Vertical padding is always
  /// [AppSpacing.medium].
  static EdgeInsets rowPadding(BuildContext context) => EdgeInsets.symmetric(
    horizontal: maybeOf(context) == null ? AppSpacing.large : 0,
    vertical: AppSpacing.medium,
  );

  @override
  bool updateShouldNotify(AppModalScope oldWidget) =>
      form != oldWidget.form || isShort != oldWidget.isShort || keepsCanvasInView != oldWidget.keepsCanvasInView;
}
