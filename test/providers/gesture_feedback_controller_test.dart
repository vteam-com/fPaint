import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/gesture_feedback_controller.dart';

void main() {
  testWidgets('shows a label, replaces it, and clears it after the linger', (WidgetTester tester) async {
    final GestureFeedbackController controller = GestureFeedbackController();
    expect(controller.value, isNull);

    controller.show('Undo');
    expect(controller.value, 'Undo');
    await tester.pump(AppDrawingAssist.feedbackLinger ~/ 2);
    controller.show('Redo');
    await tester.pump(AppDrawingAssist.feedbackLinger ~/ 2);
    expect(controller.value, 'Redo', reason: 'the new label restarted the linger');

    await tester.pump(AppDrawingAssist.feedbackLinger);
    expect(controller.value, isNull);

    controller.show('Line');
    controller.dispose();
    await tester.pump(AppDrawingAssist.feedbackLinger);
  });
}
