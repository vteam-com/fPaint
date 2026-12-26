import 'dart:ui' show PathMetric;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/welcome/welcome_constants.dart';
import 'package:fpaint/welcome/welcome_drawing.dart';
import 'package:fpaint/welcome/welcome_palette.dart';
import 'package:fpaint/welcome/welcome_step.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  late WelcomeDrawing drawing;

  setUp(() async {
    await initializeDateFormatting();
    drawing = WelcomeDrawing(moment: DateTime(2026, 12, 26, 18, 45), localeName: 'en');
  });

  test('every character of the time has strokes in every language', () {
    for (final Locale locale in AppLocalizations.supportedLocales) {
      // Between them these moments use every digit, morning and afternoon.
      for (final DateTime moment in <DateTime>[
        DateTime(2026, 1, 1, 9, 45),
        DateTime(2026, 1, 1, 23, 58),
        DateTime(2026, 1, 1, 12, 37),
        DateTime(2026, 1, 1, 6),
      ]) {
        final String text = DateFormat.jm(locale.languageCode).format(moment);
        for (final String character in text.split('').where((String c) => c.trim().isNotEmpty)) {
          expect(welcomeGlyphStrokes, contains(character), reason: '$locale: $text');
        }
      }
    }
  });

  test('the light follows the time of day', () {
    WelcomePalette at(int hour) => WelcomePalette.at(DateTime(2026, 1, 1, hour));
    expect(at(6), WelcomePalette.dawn);
    expect(at(12), WelcomePalette.day);
    expect(at(18), WelcomePalette.sunset);
    expect(at(23), WelcomePalette.night);
    expect(at(2), WelcomePalette.night);
  });

  test('works through the brush, smudge, eraser and pencil, one step after another', () {
    expect(
      drawing.steps.map((WelcomeStep step) => step.tool).toSet(),
      <ToolKind>{ToolKind.brush, ToolKind.smudge, ToolKind.eraser, ToolKind.pencil},
    );
    for (int i = 1; i < drawing.steps.length; i++) {
      expect(drawing.steps[i].interval.begin, drawing.steps[i - 1].interval.end);
      expect(drawing.steps[i].interval.end, greaterThan(drawing.steps[i].interval.begin));
    }
    expect(drawing.steps.last.interval.end, lessThan(WelcomeStyle.invitationStart));
  });

  test('a step is painted gradually, with the tool at its tip', () {
    final WelcomeStep step = drawing.steps.last;
    final double middle = (step.interval.begin + step.interval.end) / 2;

    expect(step.tracedAt(step.interval.begin).computeMetrics(), isEmpty);
    expect(step.tracedAt(middle).getBounds().width, lessThan(step.strokes.getBounds().width));
    expect(step.tracedAt(1), step.strokes);
    expect(drawing.activeStepAt(middle), step);
    expect(drawing.activeStepAt(1), isNull);
    expect(step.tipAt(middle).dx, greaterThan(step.tipAt(step.interval.begin).dx));
    expect(step.tipAt(1).dx, greaterThan(step.tipAt(middle).dx));
  });

  test('the strokes leave no gap in the shape they fill', () {
    for (final WelcomeStep step in drawing.steps.where((WelcomeStep step) => step.shape != null)) {
      final List<Offset> painted = <Offset>[
        for (final PathMetric metric in step.strokes.computeMetrics())
          for (double d = 0; d <= metric.length; d++) metric.getTangentForOffset(d)!.position,
      ];
      final Rect area = step.shape!.getBounds().intersect(Offset.zero & WelcomeStyle.artworkSize);
      for (double y = area.top; y <= area.bottom; y += 4) {
        for (final double x in <double>[area.left, area.center.dx, area.right]) {
          final Offset point = Offset(x, y);
          expect(
            painted.any((Offset p) => (p - point).distance <= step.paint.strokeWidth / 2),
            isTrue,
            reason: '$point of $area',
          );
        }
      }
    }
  });

  test('fits inside a wide and a tall canvas', () {
    for (final Size canvas in const <Size>[Size(1600, 400), Size(400, 1600)]) {
      final Matrix4 toScreen = WelcomeDrawing.toScreen(canvasSize: canvas, viewport: ViewportTransform.identity());
      final Rect placed = MatrixUtils.transformRect(toScreen, Offset.zero & WelcomeStyle.artworkSize);
      expect((Offset.zero & canvas).contains(placed.topLeft), isTrue);
      expect((Offset.zero & canvas).contains(placed.bottomRight), isTrue);
      expect(placed.center, offsetMoreOrLessEquals(canvas.center(Offset.zero), epsilon: 0.1));
    }
  });

  test('rejects an unknown stroke command', () {
    expect(() => parseStrokes('X 1 2'), throwsFormatException);
  });
}
