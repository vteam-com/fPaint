// ignore: fcheck_one_class_per_file
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/app_tooltip.dart';

const int _subtleButtonBackgroundAlpha = 25;
const String _appButtonContentAssertionMessage = 'AppButton requires exactly one of child or builder.';
const String _previewLabelText = 'Button';
const String _previewLabelDanger = 'Danger';
const String _previewLabelPrimary = 'Primary';
const String _previewLabelTooltip = 'Button tooltip';
const String _previewLabelChild = 'Child';
const String _previewLabelBuilder = 'Builder';
const String previewNameAppButtonText = 'AppButtonText';
const String previewNameAppButtonDanger = 'AppButtonDanger';
const String previewNameAppButtonPrimary = 'AppButtonPrimary';
const String previewNameAppButtonIcon = 'AppButtonIcon';
const String previewNameAppButtonChild = 'AppButtonChild';
const String previewNameAppButtonBuilder = 'AppButtonBuilder';
const double _previewContainerWidth = 220;
const Size previewSizeAppButtonText = Size(515, 50);
const Size previewSizeAppButtonDanger = Size(300, 50);
const Size previewSizeAppButtonPrimary = Size(515, 50);
const Size previewSizeAppButtonIcon = Size(852, 40);

/// Shared semantic intents for button labels and icons.
///
/// These semantics describe foreground content colors independently from the
/// button surface, so different button families can share the same content
/// meaning while keeping their own background treatment.
enum AppButtonContentSemantic {
  /// Standard interactive content such as primary actions or neutral tools.
  enabled,

  /// Muted content for secondary or temporarily unavailable affordance.
  disabled,

  /// Destructive or cancel-oriented content that should stand out in red.
  dangerous,
}

/// Resolves the app-wide foreground color for [AppButtonContentSemantic].
extension AppButtonContentSemanticColorX on AppButtonContentSemantic {
  /// Semantic foreground color used by button labels and icons.
  Color get color {
    return switch (this) {
      AppButtonContentSemantic.enabled => AppColors.buttonEnable,
      AppButtonContentSemantic.disabled => AppColors.buttonDisable,
      AppButtonContentSemantic.dangerous => AppColors.buttonDanger,
    };
  }
}

/// Shared visual semantics for labeled button surfaces.
///
/// This keeps background, foreground, and spacing choices centralized for the
/// built-in text-button variants.
enum AppButtonLabelSemantic {
  /// Subtle emphasis used by lightweight actions.
  subtle,

  /// Strong filled emphasis used by primary actions.
  filled,

  /// Destructive emphasis used by risky actions.
  dangerous,

  /// Strong filled emphasis on a destructive action the user is asked about.
  filledDangerous,
}

/// Resolves shared visual tokens for [AppButtonLabelSemantic].
extension AppButtonLabelSemanticStyleX on AppButtonLabelSemantic {
  /// Background color used by the labeled button surface.
  Color get backgroundColor {
    return switch (this) {
      AppButtonLabelSemantic.subtle => AppColors.primary.withAlpha(_subtleButtonBackgroundAlpha),
      AppButtonLabelSemantic.filled => AppColors.activeFill,
      AppButtonLabelSemantic.dangerous => AppColors.red.withAlpha(_subtleButtonBackgroundAlpha),
      AppButtonLabelSemantic.filledDangerous => AppColors.dangerFill,
    };
  }

  /// Foreground semantic used by the labeled button content.
  AppButtonContentSemantic get contentSemantic {
    return switch (this) {
      AppButtonLabelSemantic.subtle => AppButtonContentSemantic.enabled,
      AppButtonLabelSemantic.filled => AppButtonContentSemantic.enabled,
      AppButtonLabelSemantic.dangerous => AppButtonContentSemantic.dangerous,
      AppButtonLabelSemantic.filledDangerous => AppButtonContentSemantic.enabled,
    };
  }

  /// Horizontal padding used by the labeled button surface.
  double get horizontalPadding {
    return switch (this) {
      AppButtonLabelSemantic.subtle => AppSpacing.big,
      AppButtonLabelSemantic.filled => AppSpacing.large,
      AppButtonLabelSemantic.dangerous => AppSpacing.big,
      AppButtonLabelSemantic.filledDangerous => AppSpacing.large,
    };
  }
}

/// Immutable interaction snapshot passed to [AppButtonBuilder].
class AppButtonVisualState {
  /// Creates an [AppButtonVisualState].
  const AppButtonVisualState({
    required this.isHovered,
    required this.isPressed,
  });

  /// Whether the pointer is hovering over the button.
  final bool isHovered;

  /// Whether the button is actively pressed.
  final bool isPressed;
}

/// Builds button content from the current [AppButtonVisualState].
typedef AppButtonBuilder = Widget Function(
  BuildContext context,
  AppButtonVisualState state,
);

/// A text-only button replacing Material [TextButton].
class AppButtonText extends StatelessWidget {
  const AppButtonText({
    super.key,
    required this.onPressed,
    required this.text,
  });
  final VoidCallback onPressed;
  final String text;
  @override
  Widget build(BuildContext context) {
    return _AppLabelButton(
      semantic: AppButtonLabelSemantic.subtle,
      onPressed: onPressed,
      text: text,
    );
  }
}

/// A destructive text button for irreversible or risky actions.
class AppButtonDanger extends StatelessWidget {
  const AppButtonDanger({
    super.key,
    required this.onPressed,
    required this.text,
  });
  final VoidCallback onPressed;
  final String text;
  @override
  Widget build(BuildContext context) {
    return _AppLabelButton(
      semantic: AppButtonLabelSemantic.dangerous,
      onPressed: onPressed,
      text: text,
    );
  }
}

/// A filled button replacing Material [ElevatedButton].
class AppButtonPrimary extends StatelessWidget {
  const AppButtonPrimary({
    super.key,
    required this.onPressed,
    required this.text,
    this.isDestructive = false,
  });

  /// Whether to fill the button in red instead of the accent color.
  final bool isDestructive;
  final VoidCallback onPressed;
  final String text;
  @override
  Widget build(BuildContext context) {
    return _AppLabelButton(
      semantic: isDestructive ? AppButtonLabelSemantic.filledDangerous : AppButtonLabelSemantic.filled,
      onPressed: onPressed,
      text: text,
    );
  }
}

/// The width a button with the label [text] takes to show it at full size.
double labelButtonWidth(BuildContext context, String text) {
  final TextPainter painter = TextPainter(
    text: TextSpan(
      text: text,
      style: AppTextStyle.button.copyWith(fontSize: InteractionDensity.of(context).fontSize),
    ),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final double width = painter.width + AppSpacing.large * AppMath.pair;
  painter.dispose();
  return width;
}

class _AppLabelButton extends StatelessWidget {
  const _AppLabelButton({
    required this.onPressed,
    required this.semantic,
    required this.text,
  });

  final VoidCallback onPressed;
  final AppButtonLabelSemantic semantic;
  final String text;

  @override
  Widget build(BuildContext context) {
    final InteractionLayoutProfile profile = InteractionDensity.of(context);

    return AppButton(
      onPressed: onPressed,
      hoverScale: AppVisual.full,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints(minHeight: profile.buttonSize),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: semantic.backgroundColor,
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: semantic.horizontalPadding),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            // A long word in another language shrinks to fit rather than wrap.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DefaultTextStyle(
                style: AppTextStyle.button.copyWith(
                  color: semantic.contentSemantic.color,
                  fontSize: profile.fontSize,
                ),
                child: Text(text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An icon button replacing Material [IconButton].
class AppButtonIcon extends StatelessWidget {
  const AppButtonIcon({
    super.key,
    required this.icon,
    required this.onPressed,
    this.isSelected = false,
    this.color,
    this.size,
    this.tooltip,
    this.showsTooltipOnLongPress = true,
    this.constraints,
    this.padding,
    this.enabled = true,
  }) : _isInRail = false;

  /// Creates an icon button for a tool panel that may be [compact]: two of them
  /// then fit side by side in the narrow rail.
  AppButtonIcon.toolOption({
    super.key,
    required this.icon,
    required this.onPressed,
    required bool compact,
    this.isSelected = false,
    this.color,
    this.size,
    this.tooltip,
    this.enabled = true,
  }) : constraints = null,
       showsTooltipOnLongPress = true,
       padding = EdgeInsets.all(compact ? AppSpacing.thin : AppSpacing.small),
       _isInRail = compact;

  /// Creates an icon button for a side panel header, which has the rail's
  /// button size there ([isInRail]) and the usual one elsewhere.
  const AppButtonIcon.headerAction({
    super.key,
    required this.icon,
    required this.onPressed,
    required bool isInRail,
    this.isSelected = false,
    this.tooltip,
  }) : color = null,
       size = null,
       constraints = null,
       enabled = true,
       showsTooltipOnLongPress = true,
       padding = isInRail ? const EdgeInsets.all(AppSpacing.thin) : null,
       _isInRail = isInRail;
  final bool _isInRail;
  final Color? color;

  /// The size limits of the button; at least the active control size's touch
  /// target when omitted.
  final BoxConstraints? constraints;
  final bool enabled;
  final AppIcon icon;
  final bool isSelected;
  final VoidCallback onPressed;
  final EdgeInsetsGeometry? padding;

  /// See [AppButton.showsTooltipOnLongPress].
  final bool showsTooltipOnLongPress;
  final double? size;
  final String? tooltip;
  @override
  Widget build(BuildContext context) {
    final InteractionLayoutProfile profile = InteractionDensity.of(context);
    final Size targetSize = _isInRail ? profile.railButtonSize : Size.square(profile.iconButtonSize);

    return AppButton(
      onPressed: enabled ? onPressed : null,
      tooltip: enabled ? tooltip : null,
      showsTooltipOnLongPress: showsTooltipOnLongPress,
      constraints: constraints ?? BoxConstraints(minWidth: targetSize.width, minHeight: targetSize.height),
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      padding: padding,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Opacity(
          opacity: enabled ? AppVisual.full : AppVisual.disabled,
          child: AppSvgIcon(
            icon: icon,
            isSelected: isSelected,
            color: color,
            size: size,
          ),
        ),
      ),
    );
  }
}

/// Shared base widget for all custom buttons in the app.
///
/// Supports either a static [child] or a state-driven [builder], optional
/// tooltip wrapping, hover and pressed transforms, pointer cursor control, and
/// both tap and drag gesture callbacks.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    this.child,
    this.builder,
    this.onPressed,
    this.tooltip,
    this.tooltipKey,
    this.showsTooltipOnLongPress = true,
    this.constraints,
    this.cursor = SystemMouseCursors.click,
    this.padding,
    this.hoverScale = AppVisual.enlarge,
    this.pressedScale = AppVisual.shrink,
    this.pressedOpacity = AppVisual.full,
    this.animationDuration = AppDefaults.buttonTapAnimationDuration,
    this.animationCurve = Curves.easeOut,
    this.onPanStart,
    this.onPanUpdate,
    this.onPanEnd,
    this.onPanCancel,
  }) : assert(
         (child == null) != (builder == null),
         _appButtonContentAssertionMessage,
       );

  /// Curve used by the scale and opacity transitions.
  final Curve animationCurve;

  /// Duration used by the scale and opacity transitions.
  final Duration animationDuration;

  /// Stateful content builder for advanced button variants.
  final AppButtonBuilder? builder;

  /// Static content for simple button variants.
  final Widget? child;

  final BoxConstraints? constraints;

  /// Mouse cursor shown while hovering.
  final MouseCursor cursor;

  /// Scale factor applied while hovered.
  final double hoverScale;

  /// Called when the drag is canceled.
  final GestureDragCancelCallback? onPanCancel;

  /// Called when a drag ends.
  final GestureDragEndCallback? onPanEnd;

  /// Called when a drag starts.
  final GestureDragStartCallback? onPanStart;

  /// Called on each drag update.
  final GestureDragUpdateCallback? onPanUpdate;

  /// Tap callback for standard button activation.
  final VoidCallback? onPressed;

  final EdgeInsetsGeometry? padding;

  /// Opacity applied while the button is pressed.
  final double pressedOpacity;

  /// Scale factor applied while pressed.
  final double pressedScale;

  /// Whether holding the button with a finger or a pen shows its [tooltip].
  /// Turn it off where holding drags what the button is part of; a button that
  /// drags itself never does.
  final bool showsTooltipOnLongPress;

  final String? tooltip;

  /// Optional key forwarded to the wrapping tooltip widget.
  final Key? tooltipKey;
  @override
  State<AppButton> createState() => _AppButtonState();
}

/// Shares minimum press-duration behavior across button variants so quick taps
/// still paint at least one visible pressed frame.
mixin _MinimumPressDurationStateMixin<T extends StatefulWidget> on State<T> {
  int _pressToken = 0;

  /// Marks the beginning of a new press cycle.
  void markPressed() {
    _pressToken++;
  }

  /// Defers release to the next frame so quick taps still paint the pressed
  /// state at least once without introducing timer-based test flakiness.
  void releasePressedOnNextFrame({
    required bool isPressed,
    required bool Function() isStillPressed,
    required VoidCallback release,
  }) {
    if (!isPressed) {
      return;
    }
    final int token = _pressToken;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || token != _pressToken || !isStillPressed()) {
        return;
      }
      release();
    });
  }
}

class _AppButtonState extends State<AppButton> with _MinimumPressDurationStateMixin<AppButton> {
  bool _isHovered = false;
  bool _isPressed = false;
  @override
  Widget build(BuildContext context) {
    final AppButtonVisualState state = AppButtonVisualState(
      isHovered: _isHovered,
      isPressed: _isPressed,
    );
    Widget content = widget.builder?.call(context, state) ?? widget.child!;

    content = AnimatedOpacity(
      opacity: _opacity,
      duration: widget.animationDuration,
      curve: widget.animationCurve,
      child: AnimatedScale(
        scale: _scale,
        duration: widget.animationDuration,
        curve: widget.animationCurve,
        child: ConstrainedBox(
          constraints: widget.constraints ?? const BoxConstraints(),
          child: Padding(
            padding: widget.padding ?? const EdgeInsets.all(AppSpacing.small),
            child: content,
          ),
        ),
      ),
    );

    Widget button = GestureDetector(
      // The whole target answers, not only the pixels the icon covers.
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onPressed == null ? null : (TapDownDetails _) => _setPressed(true),
      onTapUp: widget.onPressed == null ? null : (TapUpDetails _) => _releasePressedWithMinimumDuration(),
      onTapCancel: widget.onPressed == null ? null : _releasePressedWithMinimumDuration,
      onTap: widget.onPressed,
      onPanStart: widget.onPanStart == null ? null : _handlePanStart,
      onPanUpdate: widget.onPanUpdate,
      onPanEnd: widget.onPanEnd == null ? null : _handlePanEnd,
      onPanCancel: widget.onPanCancel == null ? null : _handlePanCancel,
      child: MouseRegion(
        cursor: widget.cursor,
        onEnter: (_) => _setHovered(true),
        onExit: (_) => _setHovered(false),
        child: content,
      ),
    );

    button = Listener(
      onPointerDown: _handlePointerDown,
      onPointerUp: (PointerUpEvent _) => _releasePressedWithMinimumDuration(),
      onPointerCancel: (PointerCancelEvent _) => _releasePressedWithMinimumDuration(),
      child: button,
    );
    button = Semantics(
      button: widget.onPressed != null,
      label: widget.tooltip,
      child: button,
    );
    if (widget.tooltip != null) {
      button = AppTooltip(
        key: widget.tooltipKey,
        message: widget.tooltip!,
        showsOnLongPress: widget.showsTooltipOnLongPress && widget.onPanStart == null,
        child: button,
      );
    }

    return button;
  }

  void _handlePanCancel() {
    _setPressed(false);
    widget.onPanCancel?.call();
  }

  void _handlePanEnd(DragEndDetails details) {
    _setPressed(false);
    widget.onPanEnd?.call(details);
  }

  void _handlePanStart(DragStartDetails details) {
    _setPressed(true);
    widget.onPanStart?.call(details);
  }

  /// Shows the press at once: with a tooltip to hold for, the tap itself is only
  /// recognized a moment later. In a scrolling list it waits for that, since the
  /// touch may be the start of a scroll.
  void _handlePointerDown(PointerDownEvent event) {
    if (widget.onPressed != null && event.buttons == kPrimaryButton && Scrollable.maybeOf(context) == null) {
      _setPressed(true);
    }
  }

  double get _opacity => _isPressed ? widget.pressedOpacity : AppVisual.full;

  /// Releases icon pressed state while guaranteeing a visible press frame.
  void _releasePressedWithMinimumDuration() {
    releasePressedOnNextFrame(
      isPressed: _isPressed,
      isStillPressed: () => _isPressed,
      release: () => _setPressed(false),
    );
  }

  double get _scale {
    if (_isPressed) {
      return widget.pressedScale;
    }
    if (_isHovered) {
      return widget.hoverScale;
    }
    return AppVisual.full;
  }

  void _setHovered(bool isHovered) {
    if (_isHovered == isHovered) {
      return;
    }
    setState(() {
      _isHovered = isHovered;
    });
  }

  /// Toggles icon pressed state and tracks press-cycle metadata.
  void _setPressed(bool isPressed) {
    if (_isPressed == isPressed) {
      return;
    }
    if (isPressed) {
      markPressed();
    }
    setState(() {
      _isPressed = isPressed;
    });
  }
}

/// Wraps previews with baseline layout context so button samples render safely.
Widget _buildButtonPreviewContainer(Widget child) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: SizedBox(
        width: _previewContainerWidth,
        child: child,
      ),
    ),
  );
}

void _noopPreviewAction() {}

/// Widget preview entry for [AppButtonText].
@Preview(name: previewNameAppButtonText, size: previewSizeAppButtonText)
Widget appButtonTextPreview() {
  return _buildButtonPreviewContainer(
    const AppButtonText(
      onPressed: _noopPreviewAction,
      text: _previewLabelText,
    ),
  );
}

/// Widget preview entry for [AppButtonDanger].
@Preview(name: previewNameAppButtonDanger, size: previewSizeAppButtonDanger)
Widget appButtonDangerPreview() {
  return _buildButtonPreviewContainer(
    const AppButtonDanger(
      onPressed: _noopPreviewAction,
      text: _previewLabelDanger,
    ),
  );
}

/// Widget preview entry for [AppButtonPrimary].
@Preview(name: previewNameAppButtonPrimary, size: previewSizeAppButtonPrimary)
Widget appButtonPrimaryPreview() {
  return _buildButtonPreviewContainer(
    const AppButtonPrimary(
      onPressed: _noopPreviewAction,
      text: _previewLabelPrimary,
    ),
  );
}

/// Widget preview entry for [AppButtonIcon].
@Preview(name: previewNameAppButtonIcon, size: previewSizeAppButtonIcon)
Widget appButtonIconPreview() {
  return _buildButtonPreviewContainer(
    const AppButtonIcon(
      icon: AppIcon.sidebar,
      onPressed: _noopPreviewAction,
      tooltip: _previewLabelTooltip,
    ),
  );
}

/// Widget preview entry for [AppButton] using static child content.
@Preview(name: previewNameAppButtonChild)
Widget appButtonChildPreview() {
  return _buildButtonPreviewContainer(
    const AppButton(
      onPressed: _noopPreviewAction,
      child: Text(_previewLabelChild),
    ),
  );
}

/// Widget preview entry for [AppButton] using builder content.
@Preview(name: previewNameAppButtonBuilder)
Widget appButtonBuilderPreview() {
  return _buildButtonPreviewContainer(
    AppButton(
      onPressed: _noopPreviewAction,
      builder: (BuildContext _, AppButtonVisualState state) {
        final String label = state.isPressed ? _previewLabelPrimary : _previewLabelBuilder;
        return Text(label);
      },
    ),
  );
}
