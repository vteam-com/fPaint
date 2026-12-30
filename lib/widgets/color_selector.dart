// ignore: fcheck_one_class_per_file
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/list_helper.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/transparent_background.dart';

/// A widget that allows the user to select a color using HSV sliders.
class ColorSelector extends StatefulWidget {
  /// Creates a [ColorSelector].
  const ColorSelector({
    required this.color,
    required this.onColorChanged,
    super.key,
  });

  /// The current color.
  final Color color;

  /// A callback that is called when the selected color changes.
  final void Function(Color) onColorChanged;

  @override
  State<ColorSelector> createState() => _ColorSelectorState();
}

class _ColorSelectorState extends State<ColorSelector> {
  /// From 0.0 to 1.0
  late double alpha;

  /// From 0.0% to 1.0% 0%=Black 100%=White
  late double brightness;

  /// From 0 to 360
  late double hue;

  /// From 0.0 (grey) to 1.0 (pure hue), kept from the input color so editing
  /// brightness or alpha never re-saturates a muted color.
  late double saturation;
  @override
  void initState() {
    super.initState();
    fromInputColorToHueBrightnessAndAlpha();
  }

  @override
  void didUpdateWidget(covariant ColorSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    fromInputColorToHueBrightnessAndAlpha();
  }

  @override
  Widget build(BuildContext context) {
    const double maxHue = 359.7;
    final double sliderHeight = InteractionDensity.of(context).sliderHeight;
    final AppLocalizations? l10n = AppLocalizations.of(context);

    if (hue > maxHue) {
      hue = maxHue;
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppStroke.thin),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.small - AppStroke.thin), // Same radius as container
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SizedBox(
                height: sliderHeight,
                child: CustomPaint(
                  painter: HueGradientPainter(),
                  child: AppSlider(
                    semanticsLabel: l10n?.colorHue,
                    value: hue,
                    min: 0,
                    max: maxHue,
                    divisions: AppLimits.hueDivisions * AppMath.pair,
                    onChanged: (double value) {
                      setState(() {
                        hue = value;
                        // Picking a hue on black, white or grey would not show:
                        // move to the pure hue so the change is visible.
                        if (brightness == 0 || brightness == 1) {
                          brightness = AppVisual.half;
                        }
                        if (saturation == AppVisual.none) {
                          saturation = AppVisual.full;
                        }
                        widget.onColorChanged(_currentColor);
                      });
                    },
                  ),
                ),
              ),
              SizedBox(
                height: sliderHeight,
                child: CustomPaint(
                  painter: BrightnessGradientPainter(hue: hue, saturation: saturation),
                  child: AppSlider(
                    semanticsLabel: l10n?.colorLightness,
                    value: brightness,
                    min: 0,
                    max: 1,
                    divisions: AppLimits.sliderDivisions,
                    onChanged: (double value) {
                      setState(() {
                        brightness = value;
                        widget.onColorChanged(_currentColor);
                      });
                    },
                  ),
                ),
              ),
              AlphaGradientSlider(
                painter: AlphaGradientPainter(color: _currentColor),
                value: alpha,
                onChanged: (double value) {
                  setState(() {
                    alpha = value;
                    widget.onColorChanged(_currentColor);
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Converts the input color to the HSL values the sliders edit.
  void fromInputColorToHueBrightnessAndAlpha() {
    final HSLColor hslColor = HSLColor.fromColor(widget.color);

    hue = hslColor.hue;
    saturation = hslColor.saturation;
    brightness = hslColor.lightness;
    alpha = widget.color.a;
  }

  /// The color the sliders currently describe.
  Color get _currentColor => hslToColor(hue, brightness, saturation: saturation, alpha: alpha);
}

/// A slider-height opacity slider: a checkerboard under [painter]'s
/// transparent-to-opaque strip, with an [AppSlider] for [value] (0..1) on top.
class AlphaGradientSlider extends StatelessWidget {
  /// Creates an [AlphaGradientSlider].
  const AlphaGradientSlider({
    super.key,
    required this.painter,
    required this.value,
    required this.onChanged,
  });

  /// Called with the new alpha (0..1) while the slider is dragged.
  final ValueChanged<double> onChanged;

  /// Paints the transparent-to-opaque gradient strip behind the slider.
  final CustomPainter painter;

  /// The current alpha, from 0 (transparent) to 1 (opaque).
  final double value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: InteractionDensity.of(context).sliderHeight,
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: <Widget>[
          const TransparentPaper(patternSize: AppMath.bytesPerPixel),
          CustomPaint(
            painter: painter,
            child: AppSlider(
              semanticsLabel: AppLocalizations.of(context)?.colorOpacity,
              value: value,
              min: 0,
              max: 1,
              divisions: AppLimits.sliderDivisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fills its whole area with a left-to-right [LinearGradient] of [colors]
/// (optionally at [stops]); repaints only when the colors or stops change.
class LinearGradientStripPainter extends CustomPainter {
  /// Creates a [LinearGradientStripPainter].
  LinearGradientStripPainter({required this.colors, this.stops});

  /// The gradient colors, left to right.
  final List<Color> colors;

  /// Optional positions (0..1) of [colors]; evenly spread when null.
  final List<double>? stops;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Gradient gradient = LinearGradient(colors: colors, stops: stops);
    final Paint paint = Paint()..shader = gradient.createShader(rect);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant LinearGradientStripPainter oldDelegate) {
    return !listEquals(oldDelegate.colors, colors) || !listEquals(oldDelegate.stops, stops);
  }
}

/// Paints a hue gradient on a canvas.
class HueGradientPainter extends LinearGradientStripPainter {
  /// Creates a [HueGradientPainter].
  HueGradientPainter()
    : super(
        colors: AppColors.hueSpectrum,
        stops: calculateSpread(0, 1, AppColors.hueSpectrum.length),
      );
}

/// Paints a black-to-[hue]-to-white lightness gradient on a canvas.
class BrightnessGradientPainter extends LinearGradientStripPainter {
  /// Creates a [BrightnessGradientPainter].
  BrightnessGradientPainter({required this.hue, this.saturation = AppVisual.full})
    : super(
        colors: <Color>[
          hslToColor(hue, AppVisual.none, saturation: saturation), // Black
          hslToColor(hue, AppVisual.half, saturation: saturation), // Middle lightness
          hslToColor(hue, AppVisual.full, saturation: saturation), // White
        ],
      );

  /// The hue of the gradient.
  final double hue;

  /// The saturation of the middle stop.
  final double saturation;
}

/// Paints [color] from fully transparent to fully opaque (its own alpha is
/// ignored), the strip behind every opacity slider.
class AlphaGradientPainter extends LinearGradientStripPainter {
  /// Creates an [AlphaGradientPainter].
  AlphaGradientPainter({required this.color})
    : super(
        colors: <Color>[
          color.withValues(alpha: AppVisual.none), // Transparent
          color.withValues(alpha: AppVisual.full), // Opaque
        ],
      );

  /// The color whose opacity the strip spans.
  final Color color;
}

/// A preview of [ColorSelector].
@Preview(name: 'ColorSelector')
Widget colorSelectorPreview() => ColorSelector(color: const Color(0xFF2196F3), onColorChanged: (_) {});
