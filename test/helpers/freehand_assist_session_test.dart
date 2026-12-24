import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/drawing_assist_settings.dart';
import 'package:fpaint/helpers/freehand_assist_session.dart';
import 'package:fpaint/helpers/quick_shape.dart';

class _Settings implements DrawingAssistSettings {
  _Settings() : quickShape = true, streamLine = 0;

  @override
  double streamLine;

  @override
  bool quickShape;

  @override
  bool fingerTapGestures = true;
}

/// Past the hold, so a resting pointer has snapped.
const Duration _pastHold = Duration(milliseconds: 700);

void main() {
  late _Settings settings;
  late int holds;
  late FreehandAssistSession session;

  setUp(() {
    settings = _Settings();
    holds = 0;
    session = FreehandAssistSession(settings: settings, onHold: () => holds++);
  });

  tearDown(() => session.dispose());

  Offset? follow(Offset p, {double scale = 1}) => session.follow(canvasPosition: p, screenPosition: p, scale: scale);

  test('without StreamLine every sample passes through', () {
    session.begin(Offset.zero);
    expect(follow(const Offset(5, 5)), const Offset(5, 5));
    expect(session.finish(), isNull);
  });

  test('StreamLine radius is screen pixels, so it shrinks in canvas units when zoomed in', () {
    settings.streamLine = AppDrawingAssist.streamLineMax;
    session.begin(Offset.zero);
    const double radius = AppDrawingAssist.streamLineMaxRadiusScreen;
    expect(follow(const Offset(radius / 4, 0), scale: 2), isNull);
    expect(follow(const Offset(radius, 0), scale: 2), const Offset(radius / 2, 0));
    expect(session.finish(), const Offset(radius, 0), reason: 'catches up on lift');
  });

  testWidgets('a resting pointer fires the hold once; moving restarts it', (WidgetTester tester) async {
    session.begin(Offset.zero);
    follow(const Offset(50, 0));
    await tester.pump(AppDrawingAssist.quickShapeHoldDuration ~/ 2);
    follow(const Offset(100, 0));
    await tester.pump(AppDrawingAssist.quickShapeHoldDuration ~/ 2);
    expect(holds, 0, reason: 'the move restarted the hold');

    follow(const Offset(102, 1));
    await tester.pump(_pastHold);
    expect(holds, 1, reason: 'jitter inside the slop does not restart it');
  });

  testWidgets('no hold when QuickShape is off, and end cancels a pending hold', (WidgetTester tester) async {
    settings.quickShape = false;
    session.begin(Offset.zero);
    follow(const Offset(50, 0));
    await tester.pump(_pastHold);
    expect(holds, 0);

    settings.quickShape = true;
    session.begin(Offset.zero);
    follow(const Offset(50, 0));
    session.end();
    await tester.pump(_pastHold);
    expect(holds, 0);
  });

  test('recognizing a shape snaps the session: later samples and the catch-up are ignored', () {
    settings.streamLine = AppDrawingAssist.streamLineMax;
    session.begin(Offset.zero);
    follow(const Offset(300, 0));
    final QuickShapeFit fit = session.recognizeShape(<Offset>[Offset.zero, const Offset(250, 1)], scale: 1)!;
    expect(fit.kind, QuickShapeKind.line);
    expect((fit.points.last - const Offset(300, 0)).distance, lessThan(1e-9), reason: 'includes the trailing catch-up');
    expect(follow(const Offset(400, 50)), isNull);
    expect(session.finish(), isNull);

    session.begin(Offset.zero);
    expect(follow(const Offset(200, 0)), isNotNull, reason: 'a new stroke starts clean');
  });

  test('a freeform stroke is not snapped', () {
    session.begin(Offset.zero);
    final List<Offset> scribble = <Offset>[
      for (int i = 1; i <= 80; i++) Offset(i * 3.0, math.sin(i / 2) * 30 + math.sin(i / 7) * 40),
    ];
    expect(session.recognizeShape(scribble, scale: 1), isNull);
    expect(follow(const Offset(500, 0)), isNotNull, reason: 'the stroke carries on');
  });
}
