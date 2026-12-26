import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/main.dart';
import 'package:fpaint/models/menu_model.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Duration _transition = Duration(milliseconds: 500);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('native edit commands forward undo and redo to the app provider', () async {
    mainApp = MyApp();
    int counter = 0;

    mainApp.appProvider.undoProvider.executeAction(
      name: 'test-action',
      backward: () => counter--,
      forward: () => counter++,
    );

    expect(counter, 1);

    await handlePlatformEditMethodCall(const MethodCall('undo'));
    expect(counter, 0);

    await handlePlatformEditMethodCall(const MethodCall('redo'));
    expect(counter, 1);
  });

  testWidgets('native menu commands run in the app, one dialog at a time', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    mainApp = MyApp();
    await tester.pumpWidget(mainApp);
    await tester.pump();

    unawaited(handlePlatformMenuMethodCall(MethodCall(MainMenuCommand.about.name)));
    await tester.pump();
    await tester.pump(_transition);
    expect(find.byType(AppDialog), findsOneWidget);

    unawaited(handlePlatformMenuMethodCall(MethodCall(MainMenuCommand.keyboardShortcuts.name)));
    await tester.pump();
    await tester.pump(_transition);
    expect(find.byType(AppDialog), findsOneWidget);

    await expectLater(
      handlePlatformMenuMethodCall(const MethodCall('nope')),
      throwsA(isA<MissingPluginException>()),
    );
  });

  test('every macOS menu bar item names a menu command', () {
    final Iterable<String?> identifiers = RegExp('<menuItem [^>]*identifier="([^"]+)"')
        .allMatches(File('macos/Runner/Base.lproj/MainMenu.xib').readAsStringSync())
        .map((RegExpMatch match) => match.group(1));

    expect(identifiers.toSet(), MainMenuCommand.values.asNameMap().keys.toSet());
  });
}
