import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/app_dialog.dart';
import 'package:fpaint/widgets/app_overlay_surface.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/color_wheel_selector.dart';
import 'package:fpaint/widgets/top_colors.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/widget_test_harness.dart';

const Size _phonePortrait = Size(402, 874);
const Size _phoneLandscape = Size(874, 402);
const Size _smallPhone = Size(375, 667);
const double _keyboardHeight = 336;
const double _islandInset = 62;
const Key _contentKey = Key('content');

/// Sheets and dialogs on a phone: above the keyboard, with their buttons in
/// view, whichever way it is held.
void main() {
  Future<BuildContext> pumpHost(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final AppPreferences preferences = await createTestPreferences();
    final AppProvider appProvider = AppProvider(preferences: preferences);
    await tester.pumpWidget(
      provideEditorControllerScopes(
        shell: ShellProvider()..windowSizeClass = WindowSizeClass.fromSize(size),
        preferences: preferences,
        app: appProvider,
        layers: appProvider.layers,
        child: buildLocalizedTestApp(home: const Scaffold(body: SizedBox.expand())),
      ),
    );
    return tester.element(find.byType(Scaffold));
  }

  testWidgets('a sheet rises above the keyboard and stays below the island', (WidgetTester tester) async {
    final BuildContext context = await pumpHost(tester, _phonePortrait);
    tester.view.padding = const FakeViewPadding(top: _islandInset);
    tester.view.viewInsets = const FakeViewPadding(bottom: _keyboardHeight);
    showAppDialog<void>(
      context: context,
      builder: (BuildContext _) => AppDialog(
        content: SizedBox(key: _contentKey, height: _phonePortrait.height),
      ),
    );
    await tester.pumpAndSettle();

    final Rect sheet = tester.getRect(find.byType(AppOverlaySurface));
    expect(sheet.bottom, _phonePortrait.height - _keyboardHeight);
    expect(sheet.top, greaterThanOrEqualTo(_islandInset));
    // Only the handle above the content: no empty notch-sized band.
    expect(
      tester.getRect(find.byKey(_contentKey)).top,
      tester.getRect(find.byKey(Keys.appSheetHandle)).bottom,
    );
  });

  testWidgets('a dialog rises above the keyboard and keeps a margin', (WidgetTester tester) async {
    final BuildContext context = await pumpHost(tester, _smallPhone);
    tester.view.viewInsets = const FakeViewPadding(bottom: _keyboardHeight);
    showAppDialog<void>(
      context: context,
      builder: (BuildContext _) => const AppDialog(
        content: SizedBox(key: _contentKey, height: 100, width: double.infinity),
      ),
    );
    await tester.pumpAndSettle();

    final Rect content = tester.getRect(find.byKey(_contentKey));
    expect(content.bottom, lessThan(_smallPhone.height - _keyboardHeight));
    expect(content.left, greaterThan(AppSpacing.medium));
  });

  for (final Size size in <Size>[_smallPhone, _phoneLandscape]) {
    testWidgets('the color picker keeps Apply in view on a $size screen', (WidgetTester tester) async {
      final BuildContext context = await pumpHost(tester, size);
      Color? picked;
      showColorPicker(
        context: context,
        title: 'Color',
        color: AppColors.red,
        onSelectedColor: (Color color) => picked = color,
      );
      await tester.pumpAndSettle();

      final Finder apply = find.byType(AppButtonPrimary);
      expect(tester.getRect(apply).bottom, lessThanOrEqualTo(size.height));
      final Rect wheel = tester.getRect(find.byType(ColorWheelSelector));
      final Rect palette = tester.getRect(find.byType(TopColors));
      expect(palette.left > wheel.right, size == _phoneLandscape, reason: 'side by side only when short');

      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(picked, AppColors.red);
    });
  }
}
