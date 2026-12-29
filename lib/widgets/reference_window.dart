import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/reference_window_model.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/palette_maker.dart';
import 'package:fpaint/widgets/reference_picture_actions.dart';
import 'package:fpaint/widgets/reference_picture_view.dart';

/// The floating reference window: a picture to look at, zoom into and pick
/// colors from while painting (see [ReferenceWindowModel]).
///
/// Drag its title bar to move it and its corner to resize it. Every touch
/// beside it reaches the canvas, and nothing shows while it is closed.
class ReferenceWindow extends StatelessWidget {
  /// Creates the window over [appProvider]'s reference picture.
  const ReferenceWindow({super.key, required this.appProvider, required this.area});

  /// Holds the picture, and the color a pick sets.
  final AppProvider appProvider;

  /// The part of this widget the window stays within.
  final Rect area;

  @override
  Widget build(BuildContext context) {
    final ReferenceWindowModel model = appProvider.referenceWindow;

    return ListenableBuilder(
      listenable: model,
      builder: (BuildContext context, Widget? _) {
        if (!model.isOpen) {
          return const SizedBox.shrink();
        }
        final double titleBarHeight = InteractionDensity.of(context).iconButtonSize;
        Rect frame() => model.frameIn(
          area,
          titleBarHeight: titleBarHeight,
          minimumSize: Size(
            titleBarHeight * AppReferenceWindow.titleBarButtonCount + AppReferenceWindow.minTitleWidth,
            titleBarHeight + AppReferenceWindow.minPictureHeight,
          ),
        );

        return Stack(
          children: <Widget>[
            Positioned.fromRect(
              rect: frame(),
              child: RepaintBoundary(
                key: Keys.referenceWindow,
                child: _buildWindow(context, model, titleBarHeight: titleBarHeight, frame: frame),
              ),
            ),
          ],
        );
      },
    );
  }

  /// The corner that resizes the window from the opposite one.
  Widget _buildResizeCorner(BuildContext context, ReferenceWindowModel model, Rect Function() frame) {
    final double size = InteractionDensity.of(context).dragHandleSize;

    return Semantics(
      label: context.l10n.referenceResize,
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeDownRight,
        child: GestureDetector(
          key: Keys.referenceWindowResizeCorner,
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onPanUpdate: (DragUpdateDetails details) {
            final Rect current = frame();
            model.setFrame(current.topLeft & (current.size + details.delta));
          },
          child: Container(
            width: size,
            height: size,
            // Behind the arrow, so it shows on a light picture too.
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.only(topLeft: Radius.circular(AppRadius.large)),
            ),
            child: const AppSvgIcon(icon: AppIcon.arrowDownRight),
          ),
        ),
      ),
    );
  }

  /// The bar that moves the window, with what can be done with the picture.
  Widget _buildTitleBar(
    BuildContext context,
    AppLocalizations l10n,
    ReferenceWindowModel model,
    Rect Function() frame,
  ) {
    return MouseRegion(
      cursor: SystemMouseCursors.move,
      child: GestureDetector(
        key: Keys.referenceWindowTitleBar,
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onPanUpdate: (DragUpdateDetails details) => model.setFrame(frame().shift(details.delta)),
        child: Row(
          children: <Widget>[
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: AppText(
                l10n.referencePicture,
                variant: AppTextVariant.label,
                maxLines: AppMath.one,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (model.isZoomed)
              AppButtonIcon(
                key: Keys.referenceWindowFitButton,
                icon: AppIcon.zoomOut,
                tooltip: l10n.referenceFit,
                onPressed: model.fit,
              ),
            AppButtonIcon(
              key: Keys.referenceWindowPaletteButton,
              icon: AppIcon.colorLens,
              tooltip: l10n.referenceMakePalette,
              onPressed: () => createPaletteFromPicture(context, appProvider, model.picture!),
            ),
            AppButtonIcon(
              key: Keys.referenceWindowChooseButton,
              icon: AppIcon.image,
              tooltip: l10n.referenceChoose,
              onPressed: () => chooseReferencePicture(context, appProvider),
            ),
            AppButtonIcon(
              key: Keys.referenceWindowCloseButton,
              icon: AppIcon.close,
              tooltip: l10n.referenceClose,
              onPressed: model.close,
            ),
          ],
        ),
      ),
    );
  }

  /// The window: its title bar over the picture, and the resize corner.
  Widget _buildWindow(
    BuildContext context,
    ReferenceWindowModel model, {
    required double titleBarHeight,
    required Rect Function() frame,
  }) {
    final AppLocalizations l10n = context.l10n;

    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.overlayBorder),
        borderRadius: BorderRadius.circular(AppRadius.large),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.large),
        child: ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              SizedBox(height: titleBarHeight, child: _buildTitleBar(context, l10n, model, frame)),
              Expanded(
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: ReferencePictureView(model: model, onColorPicked: appProvider.applyPaletteColor),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: _buildResizeCorner(context, model, frame),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
