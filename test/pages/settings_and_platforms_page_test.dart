import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/pages/platforms_page.dart';
import 'package:fpaint/pages/settings_page.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/recovery_test_helpers.dart';

void main() {
  testWidgets('SettingsPage toggles trackpad pressure on macOS', (WidgetTester tester) async {
    final AppPreferences preferences = await createRecoveryTestPreferences();

    await tester.pumpWidget(
      InheritedControllerScope<AppPreferences>(
        controller: preferences,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(preferences.trackpadPressure, isTrue);
    await tester.tap(find.text('Trackpad pressure'));
    await tester.pumpAndSettle();
    expect(preferences.trackpadPressure, isFalse);

    // Pen-only and snap shapes come first; finger taps are hidden on macOS.
    expect(find.text('Finger tap gestures'), findsNothing);
    await tester.tap(find.byType(AppToggleSwitch).at(2));
    await tester.pumpAndSettle();
    expect(preferences.trackpadPressure, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('SettingsPage updates preferences and opens shortcuts help', (WidgetTester tester) async {
    final AppPreferences preferences = await createRecoveryTestPreferences();

    await tester.pumpWidget(
      InheritedControllerScope<AppPreferences>(
        controller: preferences,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings...'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Pen-only drawing'), findsOneWidget);
    expect(find.text('Keep Save Backups'), findsOneWidget);

    await tester.tap(find.byType(AppDropdown<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('French').last);
    await tester.pumpAndSettle();

    expect(preferences.languageCode, 'fr');

    expect(find.text('Control size'), findsOneWidget);
    await tester.tap(find.byKey(Keys.settingsControlSizeDropdown));
    await tester.pumpAndSettle();
    expect(find.text('Automatic'), findsWidgets);
    expect(find.text('Compact'), findsOneWidget);
    await tester.tap(find.text('Large').last);
    await tester.pumpAndSettle();

    expect(preferences.controlSize, ControlSize.large);

    expect(find.text('Brush size slider'), findsOneWidget);
    await tester.tap(find.byKey(Keys.settingsBrushSizeSliderEdgeDropdown));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Right').last);
    await tester.pumpAndSettle();

    expect(preferences.brushSizeSliderEdge, CanvasEdge.right);

    await tester.tap(find.text('Pen-only drawing'));
    await tester.pumpAndSettle();

    expect(preferences.penOnlyDrawing, isTrue);

    await tester.ensureVisible(find.text('Keep Save Backups'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep Save Backups'));
    await tester.pumpAndSettle();

    expect(preferences.keepSaveBackups, isTrue);

    await tester.ensureVisible(find.widgetWithText(AppButtonText, 'Keyboard Shortcuts'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButtonText, 'Keyboard Shortcuts'));
    await tester.pumpAndSettle();

    expect(find.byType(AppDialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text('Keyboard Shortcuts'),
      ),
      findsAtLeastNWidgets(1),
    );
    expect(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text('Close'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('SettingsPage toggles snap shapes and finger tap gestures', (WidgetTester tester) async {
    final AppPreferences preferences = await createRecoveryTestPreferences();

    await tester.pumpWidget(
      InheritedControllerScope<AppPreferences>(
        controller: preferences,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(preferences.quickShape, isTrue);
    expect(preferences.fingerTapGestures, isTrue);

    await tester.tap(find.text('Snap shapes on hold'));
    await tester.pumpAndSettle();
    expect(preferences.quickShape, isFalse);

    await tester.tap(find.text('Finger tap gestures'));
    await tester.pumpAndSettle();
    expect(preferences.fingerTapGestures, isFalse);
  });

  testWidgets('PlatformsPage renders all supported platform cards', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PlatformsPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Available Platforms'), findsOneWidget);
    expect(find.byType(AppCard), findsNWidgets(6));
    expect(find.byType(ClipOval), findsNWidgets(6));
    expect(find.text('macOS'), findsOneWidget);
    expect(find.text('Windows'), findsOneWidget);
    expect(find.text('Linux'), findsOneWidget);
    expect(find.text('iOS'), findsOneWidget);
    expect(find.text('Android'), findsOneWidget);
    expect(find.text('Web Browser'), findsOneWidget);
  });

  testWidgets('PlatformsPage leaves out the Google Play entry on iOS', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PlatformsPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppCard), findsNWidgets(5));
    expect(find.text('iOS'), findsOneWidget);
    expect(find.text('Android'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
