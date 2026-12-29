import 'dart:math' as math;

import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/providers/undo_provider.dart';
import 'package:fpaint/widgets/app_button_row.dart';
import 'package:fpaint/widgets/app_modal_scope.dart';
import 'package:fpaint/widgets/app_overlay.dart';
import 'package:fpaint/widgets/app_sheet_handle.dart';

/// The one frame every dialog in the app has: a title, scrolling content, and
/// a row of buttons that stays in view.
///
/// It is a sheet on a phone and a card elsewhere (see [AppModalScope]). A sheet
/// closes when its top is dragged down, which counts as tapping outside of it.
class AppDialog extends StatefulWidget {
  /// Creates a dialog; every part of it is optional.
  const AppDialog({
    super.key,
    this.title,
    this.titleIcon,
    this.titleTrailing,
    this.content,
    this.actions = const <Widget>[],
    this.onCancel,
    this.maxWidth,
  });

  /// The buttons, which [AppButtonRow] puts in the app's standard order.
  final List<Widget> actions;

  /// What the dialog asks or adjusts.
  final Widget? content;

  /// The width of the card, when not the standard one.
  final double? maxWidth;

  /// What the Escape key does, when that differs from tapping outside: a
  /// dialog that keeps its changes on leaving gives them up here.
  final VoidCallback? onCancel;

  /// What the dialog is for, in a few words.
  final String? title;

  /// An optional icon shown before the title text.
  final Widget? titleIcon;

  /// An optional control at the end of the title row, such as the switch that
  /// turns the whole feature on.
  final Widget? titleTrailing;

  @override
  State<AppDialog> createState() => _AppDialogState();
}

class _AppDialogState extends State<AppDialog> {
  /// How far down the finger has dragged the sheet.
  double _dragOffset = 0;
  bool _isDragging = false;
  final GlobalKey _surfaceKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final AppModalScope? scope = AppModalScope.maybeOf(context);
    final Widget dialog = scope?.form == AppModalForm.sheet
        ? _buildSheet(context, isShort: scope!.isShort)
        : _buildCard(context, isDocked: scope?.keepsCanvasInView ?? false);
    final VoidCallback? onCancel = widget.onCancel;
    if (onCancel == null) {
      return dialog;
    }
    return Actions(
      actions: <Type, Action<Intent>>{
        DismissIntent: CallbackAction<DismissIntent>(
          onInvoke: (DismissIntent _) {
            onCancel();
            return null;
          },
        ),
      },
      // Escape is answered from where the focus is, so it has to be in here. A
      // scope still lets a text field inside take the focus for itself.
      child: FocusScope(autofocus: true, child: dialog),
    );
  }

  /// The body of either form: [header], the content and the buttons, each
  /// inset by [insets]. The content scrolls between the other two.
  Widget _buildBody(Widget? header, EdgeInsets insets, {required bool hasActionRow}) {
    final Widget? content = widget.content;

    return DefaultTextStyle(
      style: AppTextStyle.body,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ?header,
          if (content != null)
            Flexible(
              child: SingleChildScrollView(
                padding: insets.copyWith(top: 0, bottom: hasActionRow ? AppSpacing.large : 0),
                child: _buildCentered(content),
              ),
            ),
          if (hasActionRow)
            Padding(
              padding: insets.copyWith(top: 0, bottom: 0),
              child: _buildCentered(AppButtonRow(actions: widget.actions)),
            ),
          SizedBox(height: insets.bottom),
        ],
      ),
    );
  }

  /// A card in the middle of the screen, or [isDocked] low so the canvas stays
  /// in view above it.
  Widget _buildCard(BuildContext context, {required bool isDocked}) {
    const EdgeInsets insets = EdgeInsets.all(AppSpacing.large);
    final double maxWidth = widget.maxWidth ?? (isDocked ? AppLayout.modalDockedMaxWidth : AppLayout.dialogWidth);

    return SafeArea(
      minimum: const EdgeInsets.all(AppSpacing.medium),
      child: Container(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        alignment: isDocked ? Alignment.bottomCenter : Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: AppOverlaySurface(
            borderRadius: BorderRadius.circular(AppRadius.large),
            child: _buildBody(
              Padding(
                padding: insets.copyWith(bottom: _hasTitleRow ? AppSpacing.large : 0),
                child: _buildTitleRow(const <Widget>[]),
              ),
              insets,
              hasActionRow: widget.actions.isNotEmpty,
            ),
          ),
        ),
      ),
    );
  }

  /// Keeps [section] a comfortable width where a sheet is much wider.
  Widget _buildCentered(Widget section) {
    if (!AppModalScope.isSheet(context)) {
      return section;
    }
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.modalSheetContentMaxWidth),
        child: section,
      ),
    );
  }

  /// A sheet on the bottom edge, above the on-screen keyboard so the field
  /// being typed in and the buttons stay in view.
  Widget _buildSheet(BuildContext context, {required bool isShort}) {
    final MediaQueryData media = MediaQuery.of(context);
    final double keyboardHeight = media.viewInsets.bottom;
    final double maxHeight = math.min(
      media.size.height * AppLayout.modalSheetMaxHeightFactor,
      media.size.height - media.padding.top - keyboardHeight,
    );
    final double bottomInset = isShort ? AppSpacing.medium : AppSpacing.large;
    final EdgeInsets insets = EdgeInsets.only(
      left: math.max(media.padding.left, AppSpacing.large),
      right: math.max(media.padding.right, AppSpacing.large),
      bottom: math.max(media.padding.bottom, bottomInset),
    );
    final bool isAnimated = !media.disableAnimations;

    final Widget sheet = AnimatedContainer(
      duration: isAnimated && !_isDragging ? AppDefaults.compactSheetAnimationDuration : Duration.zero,
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(0, _dragOffset, 0),
      child: AppOverlaySurface(
        key: _surfaceKey,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
        border: const Border(
          top: BorderSide(color: AppColors.overlayBorder, width: AppStroke.thin),
        ),
        child: _buildBody(
          _buildSheetHeader(insets, isShort: isShort),
          insets,
          hasActionRow: widget.actions.isNotEmpty && !isShort,
        ),
      ),
    );
    final Animation<double>? animation = ModalRoute.of(context)?.animation;

    return Container(
      alignment: Alignment.bottomCenter,
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: math.max(0, maxHeight)),
        child: animation == null || !isAnimated
            ? sheet
            : SlideTransition(
                position: animation.drive(
                  Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).chain(CurveTween(curve: Curves.easeOut)),
                ),
                child: sheet,
              ),
      ),
    );
  }

  /// The handle and the title, which drag the sheet. Only they do: everywhere
  /// else a drag belongs to a slider, a color wheel or the scrolling content.
  Widget _buildSheetHeader(EdgeInsets insets, {required bool isShort}) {
    final List<Widget> actions = isShort ? AppButtonRow.inOrder(widget.actions) : const <Widget>[];

    return GestureDetector(
      key: Keys.appSheetHandle,
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (DragStartDetails _) => setState(() => _isDragging = true),
      onVerticalDragUpdate: (DragUpdateDetails details) => setState(() {
        _dragOffset = math.max(0, _dragOffset + details.delta.dy);
      }),
      onVerticalDragEnd: (DragEndDetails details) => _settle(details.primaryVelocity ?? 0),
      onVerticalDragCancel: () => _settle(0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const AppSheetHandle(),
          if (_hasTitleRow || actions.isNotEmpty)
            Padding(
              padding: insets.copyWith(top: 0, bottom: isShort ? AppSpacing.medium : AppSpacing.large),
              child: _buildCentered(_buildTitleRow(actions)),
            ),
        ],
      ),
    );
  }

  /// The title and what sits beside it, ending with [actions] when the buttons
  /// have no row of their own.
  Widget _buildTitleRow(List<Widget> actions) {
    if (!_hasTitleRow && actions.isEmpty) {
      return const SizedBox.shrink();
    }
    return DefaultTextStyle(
      style: AppTextStyle.title,
      child: Row(
        spacing: AppSpacing.medium,
        children: <Widget>[
          ?widget.titleIcon,
          Expanded(child: Text(widget.title ?? '')),
          ?widget.titleTrailing,
          ...actions,
        ],
      ),
    );
  }

  bool get _hasTitleRow => widget.title != null || widget.titleIcon != null || widget.titleTrailing != null;

  /// Closes the released sheet when it was dragged far or flicked down at
  /// [velocity]; otherwise it returns to its place.
  void _settle(double velocity) {
    final double height = _surfaceKey.currentContext?.size?.height ?? 0;
    final bool isDismissed =
        velocity > AppLayout.modalSheetDismissVelocity || _dragOffset > height * AppLayout.modalSheetDismissFactor;
    setState(() {
      _isDragging = false;
      if (!isDismissed) {
        _dragOffset = 0;
      }
    });
    if (isDismissed) {
      Navigator.maybePop(context);
    }
  }
}

/// Opens a dialog that asks for something before it happens: a name, a size, a
/// file, a confirmation.
///
/// The canvas behind it is dimmed, and leaving it without pressing a button
/// changes nothing.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => _showModal<T>(context: context, builder: builder, keepsCanvasInView: false);

/// Opens a dialog that adjusts what the canvas shows, or what the next stroke
/// looks like: a color, a size, a pattern, an effect.
///
/// The canvas stays in full view, and leaving the dialog without pressing a
/// button keeps what the user sees.
Future<T?> showAppAdjustment<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => _showModal<T>(context: context, builder: builder, keepsCanvasInView: true);

/// Opens the dialog in [builder] as a sheet or a card, following the size of
/// the area it opens over even when that changes.
Future<T?> _showModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required bool keepsCanvasInView,
}) {
  return showAppOverlay<T>(
    context: context,
    barrierColor: keepsCanvasInView ? AppColors.transparent : AppColors.scrim,
    builder: (BuildContext _) => LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) => AppModalScope.fromSize(
        constraints.biggest,
        keepsCanvasInView: keepsCanvasInView,
        child: Builder(builder: builder),
      ),
    ),
  );
}

/// A preview of [AppDialog].
@Preview(name: 'AppDialog', wrapper: appDialogPreviewScopes)
Widget appDialogPreview() => const AppDialog();

/// Provides the scopes the app provides to its widgets, which the
/// previews of this file read.
Widget appDialogPreviewScopes(Widget child) => provideEditorControllerScopes(
  shell: ShellProvider(),
  preferences: AppPreferences(),
  app: AppProvider(),
  layers: LayersProvider(),
  undo: UndoProvider(),
  child: child,
);
