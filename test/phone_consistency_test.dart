import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/menu_model.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/panels/side_panel/menu.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/views/main_screen.dart';
import 'package:fpaint/views/shell_top_bar.dart';
import 'package:fpaint/widgets/app_notification_card.dart';
import 'package:fpaint/widgets/blend_mode.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/compact_tool_strip.dart';
import 'package:fpaint/widgets/effect_preview_bottom_sheet.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/widget_test_harness.dart';

const Size _phone = Size(402, 874);
const Size _tablet = Size(1194, 834);
const double _islandInset = 62;
const double _homeInset = 34;
const FakeViewPadding _phonePadding = FakeViewPadding(top: _islandInset, bottom: _homeInset);

/// On the canvas, above the tallest sheet.
const Offset _outside = Offset(200, 140);
const Duration _transition = Duration(milliseconds: 400);
const Duration _timersDuration = Duration(seconds: 6);

/// The rules every control and dialog of the editor follows on a phone.
void main() {
  late AppProvider appProvider;

  /// Starts what the last event asked for and runs it to its end. The editor
  /// never settles: a selection's outline keeps moving.
  Future<void> pumpTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(_transition);
  }

  Future<BuildContext> pumpEditor(WidgetTester tester, {Size size = _phone}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    if (size == _phone) {
      tester.view.padding = _phonePadding;
      tester.view.viewPadding = _phonePadding;
    }
    addTearDown(tester.view.reset);
    final AppPreferences preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
    await tester.pumpWidget(
      provideEditorControllerScopes(
        shell: ShellProvider()..interactionInputModality = InteractionInputModality.touch,
        preferences: preferences,
        app: appProvider,
        layers: appProvider.layers,
        // No Material above the editor, as in the embedding example.
        child: buildLocalizedTestApp(home: const MainScreen()),
      ),
    );
    await pumpTransition(tester);
    return tester.element(find.byType(MainMenu));
  }

  Future<void> drainTimers(WidgetTester tester) async {
    await tester.pump(_timersDuration);
    await tester.pump(_timersDuration);
  }

  testWidgets('every button of the toolbar and the strip has a name and room for a finger', (
    WidgetTester tester,
  ) async {
    await pumpEditor(tester);
    final double target = AppInteractionProfiles.touch.iconButtonSize;
    for (final Type host in <Type>[ShellTopBar, CompactToolStrip]) {
      final Finder buttons = find.descendant(of: find.byType(host), matching: find.byType(AppButton));
      expect(buttons, findsWidgets);
      for (final Element element in buttons.evaluate()) {
        final AppButton button = element.widget as AppButton;
        final String reason = '${button.tooltip} in $host';
        expect(element.size!.width, greaterThanOrEqualTo(target), reason: reason);
        expect(element.size!.height, greaterThanOrEqualTo(target), reason: reason);
        expect(button.tooltip == null && button.onPressed != null, isFalse, reason: 'a name for $button in $host');
      }
    }
    await drainTimers(tester);
  });

  testWidgets('the groups of the toolbar are equally high and evenly apart', (WidgetTester tester) async {
    await pumpEditor(tester);
    final List<Rect> groups = <Rect>[
      for (final Element element
          in find
              .descendant(
                of: find.byType(ShellTopBar),
                matching: find.byWidgetPredicate(
                  (Widget widget) => widget is DecoratedBox && widget.decoration == overlayControlSurfaceDecoration,
                ),
              )
              .evaluate())
        tester.getRect(find.byWidget(element.widget)),
    ]..sort((Rect a, Rect b) => a.left.compareTo(b.left));
    expect(groups.length, greaterThan(AppMath.pair));
    expect(groups.map((Rect group) => group.height).toSet(), hasLength(1));
    final List<double> gaps = <double>[
      for (int i = 1; i < groups.length; i++) groups[i].left - groups[i - 1].right,
    ];
    for (final double gap in gaps) {
      expect(gap, moreOrLessEquals(gaps.first, epsilon: 1));
    }
    await drainTimers(tester);
  });

  testWidgets("text has the editor's style without a Material above it", (WidgetTester tester) async {
    await pumpEditor(tester);
    final RichText zoom = tester.widget<RichText>(
      find.descendant(of: find.byKey(Keys.floatActionCenter), matching: find.byType(RichText)),
    );
    expect(zoom.text.style!.fontFamily, contains('Inter'));
    expect(zoom.text.style!.decoration, isNot(TextDecoration.underline));
    expect(tester.getSize(find.byKey(Keys.floatActionCenter)).width, lessThan(AppLayout.toolbarButtonWidth));
    await drainTimers(tester);
  });

  testWidgets('holding a button names it without pressing it, except in a layer row', (WidgetTester tester) async {
    await pumpEditor(tester);
    final Finder toolButton = find.byKey(Keys.floatActionSelector);
    final String name = tester
        .widget<AppTooltip>(find.descendant(of: toolButton, matching: find.byType(AppTooltip)))
        .message;

    final TestGesture hold = await tester.startGesture(tester.getCenter(toolButton));
    await tester.pump(kLongPressTimeout);
    await tester.pump();
    expect(find.text(name), findsOneWidget);
    await hold.up();
    await pumpTransition(tester);
    expect(find.text(name), findsNothing);
    expect(appProvider.selectedTool, isNot(ToolKind.selector));

    await tester.tap(find.byKey(Keys.compactToolStripLayers));
    await pumpTransition(tester);
    final Finder addButton = find.byKey(Keys.layerAddAboveButton);
    expect(
      tester.widget<AppTooltip>(find.descendant(of: addButton, matching: find.byType(AppTooltip))).showsOnLongPress,
      isFalse,
    );
    await drainTimers(tester);
  });

  testWidgets('the color dialog keeps the color on show, unless cancelled', (WidgetTester tester) async {
    final BuildContext context = await pumpEditor(tester);
    Color? picked;
    Future<void> open() async {
      picked = null;
      showColorPicker(
        context: context,
        title: context.l10n.brushColor,
        color: AppColors.red,
        onSelectedColor: (Color color) => picked = color,
      );
      await pumpTransition(tester);
    }

    await open();
    await tester.tapAt(_outside);
    await pumpTransition(tester);
    expect(picked, AppColors.red);

    await open();
    await tester.tap(find.widgetWithText(AppButtonText, context.l10n.cancel));
    await pumpTransition(tester);
    expect(picked, isNull);

    await open();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await pumpTransition(tester);
    expect(find.byType(ColorPickerDialog), findsNothing);
    expect(picked, isNull);
    await drainTimers(tester);
  });

  testWidgets('leaving the effect dialog applies the effect on show, and Escape gives it up', (
    WidgetTester tester,
  ) async {
    final BuildContext context = await pumpEditor(tester);
    appProvider.selectAll();
    Future<void> open() async {
      await tester.runAsync(() => appProvider.startEffectPreview(SelectionEffect.blur));
      await tester.pump();
      showEffectPreviewBottomSheet(context, appProvider: appProvider, l10n: context.l10n).ignore();
      await pumpTransition(tester);
      expect(find.byKey(Keys.effectIntensityApplyButton), findsOneWidget);
    }

    Future<int> actionCountAfter(Future<void> Function() leave) async {
      await open();
      await leave();
      await pumpTransition(tester);
      await tester.runAsync(() => Future<void>.delayed(_transition));
      await pumpTransition(tester);
      expect(find.byKey(Keys.effectIntensityApplyButton), findsNothing);
      expect(appProvider.effectPreviewModel.isVisible, isFalse, reason: 'no preview left without its controls');
      return appProvider.layers.selectedLayer.actionStack.length;
    }

    final int before = appProvider.layers.selectedLayer.actionStack.length;
    expect(await actionCountAfter(() => tester.sendKeyEvent(LogicalKeyboardKey.escape)), before);
    expect(await actionCountAfter(() => tester.tapAt(_outside)), greaterThan(before));
    await drainTimers(tester);
  });

  testWidgets('menus and pages stay below the island', (WidgetTester tester) async {
    final BuildContext context = await pumpEditor(tester);
    showBlendModeMenu(context: context).ignore();
    await pumpTransition(tester);
    final Rect menu = tester.getRect(find.byType(AppOverlaySurface).last);
    expect(menu.top, greaterThanOrEqualTo(_islandInset));
    expect(menu.bottom, lessThanOrEqualTo(_phone.height - _homeInset));
    expect(menu.right, lessThanOrEqualTo(_phone.width));
    await tester.tapAt(_outside.translate(1 - _outside.dx, 0));
    await pumpTransition(tester);

    runMainMenuCommand(context, MainMenuCommand.settings).ignore();
    await pumpTransition(tester);
    final Finder back = find.byWidgetPredicate(
      (Widget widget) => widget is AppButtonIcon && widget.icon == AppIcon.chevronLeft,
    );
    expect(tester.getRect(back).top, greaterThanOrEqualTo(_islandInset));
    await drainTimers(tester);
  });

  testWidgets('a notification is under the toolbar on a phone and at the bottom elsewhere', (
    WidgetTester tester,
  ) async {
    for (final Size size in <Size>[_phone, _tablet]) {
      final BuildContext context = await pumpEditor(tester, size: size);
      AppNotificationOverlay.show(context, context.l10n.copied);
      await tester.pump();

      final Rect card = tester.getRect(
        find.descendant(of: find.byType(AppNotificationCard), matching: find.byType(AppOverlaySurface)),
      );
      if (size == _phone) {
        expect(card.top, greaterThanOrEqualTo(tester.getRect(find.byType(ShellTopBar)).bottom));
        expect(card.bottom, lessThan(_phone.height / AppMath.pair));
      } else {
        expect(card.top, greaterThan(_tablet.height / AppMath.pair));
      }
      await drainTimers(tester);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('the panel names every option of the brush', (WidgetTester tester) async {
    final AppLocalizations l10n = (await pumpEditor(tester)).l10n;
    appProvider.selectedTool = ToolKind.brush;
    await tester.tap(find.byKey(Keys.compactToolStripTool));
    await pumpTransition(tester);
    for (final String name in <String>[
      l10n.strokeStabilizer,
      l10n.symmetry,
      l10n.ruler,
    ]) {
      expect(find.widgetWithText(AppText, name, skipOffstage: false), findsOneWidget, reason: name);
    }
    await drainTimers(tester);
  });
}
