import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_blend_mode.dart';
import 'package:fpaint/widgets/blend_mode.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

void main() {
  group('AppBlendModeText', () {
    late AppLocalizations l10n;

    setUp(() async {
      l10n = await AppLocalizations.delegate.load(const Locale('en'));
    });

    test('every mode has a distinct non-empty label and description', () {
      final Set<String> labels = <String>{};
      for (final AppBlendMode mode in AppBlendMode.values) {
        expect(mode.label(l10n), isNotEmpty, reason: '${mode.name} label');
        expect(mode.description(l10n), isNotEmpty, reason: '${mode.name} description');
        labels.add(mode.label(l10n));
      }
      expect(labels, hasLength(AppBlendMode.values.length));
    });

    test('labels are localized', () async {
      final AppLocalizations french = await AppLocalizations.delegate.load(const Locale('fr'));
      expect(AppBlendMode.multiply.label(l10n), 'Multiply');
      expect(AppBlendMode.multiply.label(french), 'Produit');
    });
  });

  group('blendModeToText', () {
    late AppLocalizations l10n;

    setUp(() async {
      l10n = await AppLocalizations.delegate.load(const Locale('en'));
    });

    test('returns the localized label for supported modes', () {
      expect(blendModeToText(BlendMode.srcOver, l10n), 'Normal');
      expect(blendModeToText(BlendMode.colorBurn, l10n), 'Color Burn');
      expect(blendModeToText(BlendMode.plus, l10n), 'Linear Dodge (Add)');
      expect(blendModeToText(BlendMode.difference, l10n), 'Difference');
    });

    test('capitalizes the enum name of unsupported modes', () {
      expect(blendModeToText(BlendMode.xor, l10n), 'Xor');
    });
  });

  group('showBlendModeMenu widget test', () {
    testWidgets('shows and selects blend mode', (WidgetTester tester) async {
      BlendMode? selectedMode;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                return GestureDetector(
                  onTap: () async {
                    selectedMode = await showBlendModeMenu(
                      context: context,
                      position: const Offset(100, 100),
                      selectedBlendMode: BlendMode.srcOver,
                    );
                  },
                  child: const AppText('Trigger'),
                );
              },
            ),
          ),
        ),
      );

      // Tap to trigger the menu.
      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();

      // Menu should show every blend mode, including Difference and Exclusion.
      expect(find.text('Normal'), findsWidgets);
      expect(find.text('Multiply'), findsWidgets);
      expect(find.text('Difference'), findsOneWidget);
      expect(find.text('Exclusion'), findsOneWidget);

      // Tap on Multiply.
      await tester.tap(find.text('Multiply').last);
      await tester.pumpAndSettle();

      expect(selectedMode, BlendMode.multiply);
    });

    testWidgets('returns null when cancelled', (WidgetTester tester) async {
      BlendMode? selectedMode = BlendMode.multiply;
      bool menuClosed = false;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                return GestureDetector(
                  onTap: () async {
                    selectedMode = await showBlendModeMenu(
                      context: context,
                      position: const Offset(100, 100),
                    );
                    menuClosed = true;
                  },
                  child: const AppText('Trigger'),
                );
              },
            ),
          ),
        ),
      );

      // Tap to trigger.
      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();

      // Dismiss by tapping outside (press Escape).
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(menuClosed, isTrue);
      expect(selectedMode, isNull);
    });
  });
}
