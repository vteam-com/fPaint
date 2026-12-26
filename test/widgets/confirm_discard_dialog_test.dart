import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/widgets/confirm_discard_dialog.dart';
import 'package:material_ui/material_ui.dart';

const String _title = 'Replace document?';
const String _message = 'Unsaved work will be lost.';
const String _confirmLabel = 'Replace';

/// Pumps a localized app and returns a context that can show dialogs.
Future<BuildContext> _pumpHost(WidgetTester tester) async {
  late BuildContext savedContext;
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) {
            savedContext = context;
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return savedContext;
}

void main() {
  group('confirmDestructiveAction', () {
    testWidgets('shows the message and a default Cancel that declines', (WidgetTester tester) async {
      final BuildContext context = await _pumpHost(tester);
      final Future<bool> resultFuture = confirmDestructiveAction(
        context: context,
        title: _title,
        message: _message,
        confirmLabel: _confirmLabel,
      );
      await tester.pumpAndSettle();

      expect(find.text(_title), findsOneWidget);
      expect(find.text(_message), findsOneWidget);
      expect(find.text(AppLocalizations.of(context)!.cancel), findsOneWidget);

      await tester.tap(find.text(AppLocalizations.of(context)!.cancel));
      await tester.pumpAndSettle();
      expect(await resultFuture, isFalse);
    });

    testWidgets('returns true for the confirm button', (WidgetTester tester) async {
      final BuildContext context = await _pumpHost(tester);
      final Future<bool> resultFuture = confirmDestructiveAction(
        context: context,
        title: _title,
        confirmLabel: _confirmLabel,
      );
      await tester.pumpAndSettle();

      expect(find.text(_message), findsNothing);
      await tester.tap(find.text(_confirmLabel));
      await tester.pumpAndSettle();
      expect(await resultFuture, isTrue);
    });
  });

  group('confirmDiscardCurrentWork', () {
    testWidgets('shows dialog with discard and no buttons', (WidgetTester tester) async {
      late BuildContext savedContext;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                savedContext = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      // Show dialog
      final Future<bool> resultFuture = confirmDiscardCurrentWork(savedContext);
      await tester.pumpAndSettle();

      // Should show both Discard and No buttons
      expect(find.text('Discard'), findsOneWidget);
      expect(find.text('No'), findsOneWidget);

      // Tap No
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();

      final bool result = await resultFuture;
      expect(result, isFalse);
    });

    testWidgets('returns true when discard is tapped', (WidgetTester tester) async {
      late BuildContext savedContext;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) {
                savedContext = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      final Future<bool> resultFuture = confirmDiscardCurrentWork(savedContext);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      final bool result = await resultFuture;
      expect(result, isTrue);
    });
  });
}
