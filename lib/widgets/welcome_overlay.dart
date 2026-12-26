import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/welcome/welcome_constants.dart';
import 'package:fpaint/welcome/welcome_controller.dart';
import 'package:fpaint/welcome/welcome_drawing.dart';
import 'package:fpaint/welcome/welcome_phase.dart';
import 'package:fpaint/welcome/welcome_step.dart';
import 'package:fpaint/widgets/app_icon.dart';

/// Shows the welcome over the canvas while a [WelcomeController] in scope says
/// so, and nothing otherwise.
///
/// It is an overlay, never part of the document: it leaves nothing in the
/// layers, the undo history or the recovery draft. The canvas below stays in
/// use throughout: a press goes through to it and clears the welcome.
class WelcomeOverlay extends StatelessWidget {
  /// Creates a [WelcomeOverlay] over a canvas of [canvasSize] drawn through
  /// [viewport].
  const WelcomeOverlay({super.key, required this.canvasSize, required this.viewport});

  final Size canvasSize;

  /// The canvas-to-screen transform the canvas is drawn with.
  final ViewportTransform viewport;

  @override
  Widget build(BuildContext context) {
    final WelcomeController? controller = InheritedControllerScope.maybeOf<WelcomeController>(context);
    if (controller == null || controller.phase == WelcomePhase.off) {
      return const SizedBox.shrink();
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (PointerDownEvent _) => controller.leave(),
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: controller.phase == WelcomePhase.leaving ? AppVisual.none : AppVisual.full,
          duration: WelcomeStyle.leaveDuration,
          onEnd: controller.finish,
          child: RepaintBoundary(
            child: _WelcomePlayer(controller: controller, canvasSize: canvasSize, viewport: viewport),
          ),
        ),
      ),
    );
  }
}

class _WelcomePlayer extends StatefulWidget {
  const _WelcomePlayer({required this.controller, required this.canvasSize, required this.viewport});

  final Size canvasSize;
  final WelcomeController controller;
  final ViewportTransform viewport;

  @override
  State<_WelcomePlayer> createState() => _WelcomePlayerState();
}

class _WelcomePlayerState extends State<_WelcomePlayer> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: WelcomeStyle.duration,
    value: widget.controller.progress,
  );
  late WelcomeDrawing _drawing;
  static const Interval _invitation = Interval(WelcomeStyle.invitationStart, 1, curve: Curves.easeInOut);
  @override
  void initState() {
    super.initState();
    _animation.addListener(_handleProgress);
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _drawing = WelcomeDrawing(moment: widget.controller.startedAt, localeName: context.l10n.localeName);
    // Reduced motion goes straight to the invitation.
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.controller.progress = 1;
      _animation.value = 1;
    } else if (!_animation.isAnimating) {
      _animation.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Matrix4 toScreen = WelcomeDrawing.toScreen(canvasSize: widget.canvasSize, viewport: widget.viewport);
    return AnimatedBuilder(
      animation: _animation,
      builder: (BuildContext context, Widget? _) {
        final double progress = _animation.value;
        final double invited = _invitation.transform(progress);
        final bool showsPainting = widget.controller.showsPainting;
        return Stack(
          children: <Widget>[
            if (showsPainting)
              Positioned.fill(
                child: Opacity(
                  opacity: AppVisual.full - invited * (AppVisual.full - WelcomeStyle.ghostOpacity),
                  child: CustomPaint(
                    key: Keys.welcomeDrawing,
                    painter: _WelcomePainter(drawing: _drawing, toScreen: toScreen, progress: progress),
                  ),
                ),
              ),
            if (showsPainting) ?_buildTool(toScreen, progress),
            if (invited > 0) _buildInvitation(context, invited),
          ],
        );
      },
    );
  }

  /// The line asking the user to draw, in the middle of the canvas.
  Widget _buildInvitation(BuildContext context, double opacity) {
    final Offset center = widget.viewport.toScreen(widget.canvasSize.center(Offset.zero));
    return Positioned(
      left: center.dx,
      top: center.dy,
      child: FractionalTranslation(
        translation: const Offset(-AppVisual.half, -AppVisual.half),
        child: Opacity(
          opacity: opacity,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: widget.canvasSize.width * widget.viewport.scale * WelcomeStyle.invitationShare,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                context.l10n.welcomeInvitation,
                key: Keys.welcomeInvitation,
                style: const TextStyle(
                  fontFamily: appFontFamily,
                  color: AppColors.grey800,
                  fontSize: WelcomeStyle.invitationFontSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A badge with the tool at work, its bottom-left corner on the stroke, or
  /// null once the painting is done.
  Widget? _buildTool(Matrix4 toScreen, double progress) {
    final WelcomeStep? step = _drawing.activeStepAt(progress);
    if (step == null) {
      return null;
    }
    final Offset tip = MatrixUtils.transformPoint(toScreen, step.tipAt(progress));
    return Positioned(
      key: Keys.welcomeTool,
      left: tip.dx,
      top: tip.dy - WelcomeStyle.toolBadgeSize,
      width: WelcomeStyle.toolBadgeSize,
      height: WelcomeStyle.toolBadgeSize,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(WelcomeStyle.toolBadgeSize),
            topRight: Radius.circular(WelcomeStyle.toolBadgeSize),
            bottomRight: Radius.circular(WelcomeStyle.toolBadgeSize),
          ),
          boxShadow: <BoxShadow>[BoxShadow(color: AppColors.scrim, blurRadius: WelcomeStyle.toolBadgeShadow)],
        ),
        child: Center(
          child: AppSvgIcon(icon: step.tool.icon, color: AppColors.grey800, size: WelcomeStyle.toolIconSize),
        ),
      ),
    );
  }

  /// Saves how far the animation has run and tells the side panel which tool
  /// is at work.
  void _handleProgress() {
    final WelcomeController controller = widget.controller;
    controller.progress = _animation.value;
    if (controller.phase == WelcomePhase.showing && controller.showsPainting) {
      final ToolKind? tool = _drawing.activeStepAt(_animation.value)?.tool;
      // Steps meet at a single instant, which belongs to neither.
      if (tool != null || _animation.value >= WelcomeStyle.signatureEnd) {
        controller.activeTool.value = tool;
      }
    }
  }
}

class _WelcomePainter extends CustomPainter {
  const _WelcomePainter({required this.drawing, required this.toScreen, required this.progress});

  final WelcomeDrawing drawing;
  final double progress;
  final Matrix4 toScreen;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.transform(toScreen.storage);
    drawing.paintAt(canvas, progress);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WelcomePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.drawing != drawing || oldDelegate.toScreen != toScreen;
}
