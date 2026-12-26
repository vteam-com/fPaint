import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/widgets/app_dropdown.dart';
import 'package:material_ui/material_ui.dart';

const Size _screenSize = Size(400, 300);
const String _firstLabel = 'First';
const String _secondLabel = 'Second';
const String _thirdLabel = 'Third';

/// Pumps an [AppDropdown] pinned to the bottom edge of a small screen.
Future<List<String?>> _pumpDropdownAtBottom(WidgetTester tester) async {
  tester.view.physicalSize = _screenSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final List<String?> changes = <String?>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomLeft,
          child: AppDropdown<String>(
            value: _secondLabel,
            onChanged: changes.add,
            items: const <AppDropdownItem<String>>[
              AppDropdownItem<String>(value: _firstLabel, child: Text(_firstLabel)),
              AppDropdownItem<String>(value: _secondLabel, child: Text(_secondLabel)),
              AppDropdownItem<String>(value: _thirdLabel, child: Text(_thirdLabel)),
            ],
          ),
        ),
      ),
    ),
  );
  return changes;
}

void main() {
  testWidgets('opens on screen when the dropdown sits at the bottom edge', (WidgetTester tester) async {
    await _pumpDropdownAtBottom(tester);

    await tester.tap(find.text(_secondLabel));
    await tester.pumpAndSettle();

    // Anchored just below the button, an unclamped menu would open entirely
    // past the bottom of the screen.
    expect(tester.getCenter(find.text(_firstLabel)).dy, lessThan(_screenSize.height));
  });

  testWidgets('reports the picked value', (WidgetTester tester) async {
    final List<String?> changes = await _pumpDropdownAtBottom(tester);

    await tester.tap(find.text(_secondLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_firstLabel));
    await tester.pumpAndSettle();

    expect(changes, <String?>[_firstLabel]);
  });
}
