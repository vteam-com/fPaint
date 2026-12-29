import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/collapsible_tool_option.dart';
import 'package:fpaint/widgets/color_chip_button.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/picker_slider_tool_option.dart';
import 'package:fpaint/widgets/switched_picker_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/widget_test_harness.dart';

const double _panelWidth = 300;
const Key _controlKey = Key('control');
const Key _buttonKey = Key('button');
const Key _toggleKey = Key('toggle');
const String _name = 'Halftone';
const double _tolerance = 0.03;

/// The shared controls the panels and dialogs are built from.
void main() {
  Future<void> pumpInPanel(WidgetTester tester, Widget child) => tester.pumpWidget(
    buildLocalizedScaffoldTestApp(
      bodyBuilder: (BuildContext _) => Center(
        child: SizedBox(width: _panelWidth, child: child),
      ),
    ),
  );

  testWidgets('a slider jumps to the point tapped and leaves drags across it to the panel', (
    WidgetTester tester,
  ) async {
    double value = 0;
    final ScrollController scroll = ScrollController();
    addTearDown(scroll.dispose);
    await pumpInPanel(
      tester,
      SizedBox(
        height: _panelWidth,
        child: SingleChildScrollView(
          controller: scroll,
          child: Column(
            children: <Widget>[
              AppSlider(value: value, onChanged: (double next) => value = next),
              const SizedBox(height: _panelWidth * AppMath.pair),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byType(AppSlider));
    expect(value, moreOrLessEquals(AppVisual.half, epsilon: _tolerance));

    value = 0;
    await tester.drag(find.byType(AppSlider), const Offset(0, -100));
    await tester.pump();
    expect(scroll.offset, greaterThan(0));
    expect(value, 0);

    scroll.jumpTo(0);
    await tester.pump();
    await tester.drag(find.byType(AppSlider), const Offset(_panelWidth, 0));
    expect(value, 1);
  });

  testWidgets('a segmented control shows every option and selects the one pressed', (WidgetTester tester) async {
    int selected = 0;
    await pumpInPanel(
      tester,
      StatefulBuilder(
        builder: (BuildContext _, StateSetter setState) => AppSegmentedControl<int>(
          segments: const <AppSegment<int>>[
            AppSegment<int>(value: 0, label: 'Sliders'),
            AppSegment<int>(value: 1, label: 'Wheel'),
          ],
          selected: selected,
          onSelected: (int value) => setState(() => selected = value),
        ),
      ),
    );
    Color? labelColor(String label) => tester.widget<Text>(find.text(label)).style?.color;
    expect(labelColor('Sliders'), AppColors.white);
    expect(labelColor('Wheel'), AppColors.textSecondary);

    await tester.tap(find.text('Wheel'));
    await tester.pump();
    expect(selected, 1);
    expect(labelColor('Wheel'), AppColors.white);
    expect(tester.getSize(find.byType(AppButton).first).height, AppInteractionProfiles.touch.iconButtonSize);
  });

  testWidgets('a collapsible option opens and closes by its name', (WidgetTester tester) async {
    for (final bool compact in <bool>[false, true]) {
      await pumpInPanel(
        tester,
        CollapsibleToolOption(
          key: ValueKey<bool>(compact),
          name: _name,
          compact: compact,
          toggleKey: _toggleKey,
          child: const SizedBox(key: _controlKey, height: 10),
        ),
      );
      expect(find.byKey(_controlKey), findsNothing);
      await tester.tap(find.byKey(_toggleKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_controlKey), findsOneWidget);
      await tester.tap(find.text(_name));
      await tester.pumpAndSettle();
      expect(find.byKey(_controlKey), findsNothing);
    }
  });

  testWidgets('an option row offers its dialog only for settings it has no room for', (WidgetTester tester) async {
    int openCount = 0;
    Widget option({required bool compact, required bool hasMoreOptions}) => PickerSliderToolOption(
      name: _name,
      compact: compact,
      icon: AppIcon.halftone,
      buttonKey: _buttonKey,
      hasMoreOptions: hasMoreOptions,
      onOpenPicker: () => openCount++,
      inlineControl: const SizedBox(key: _controlKey, height: 10),
    );

    await pumpInPanel(tester, option(compact: false, hasMoreOptions: false));
    expect(find.byKey(_controlKey), findsOneWidget);
    expect(find.byKey(_buttonKey), findsNothing);

    for (final bool compact in <bool>[false, true]) {
      await pumpInPanel(tester, option(compact: compact, hasMoreOptions: true));
      expect(find.byKey(_controlKey), compact ? findsNothing : findsOneWidget);
      openCount = 0;
      await tester.tap(find.byKey(_buttonKey));
      expect(openCount, 1);
    }
  });

  testWidgets('a feature that is off shows only its switch in its dialog', (WidgetTester tester) async {
    bool enabled = false;
    await pumpInPanel(tester, const SizedBox());
    showSwitchedPickerDialog(
      context: tester.element(find.byType(Scaffold)),
      title: _name,
      titleIcon: const AppSvgIcon(icon: AppIcon.halftone),
      switchKey: _toggleKey,
      enabled: enabled,
      onEnabledChanged: (bool value) => enabled = value,
      childBuilder: (BuildContext _) => const SizedBox(key: _controlKey, height: 10),
    ).ignore();
    await tester.pumpAndSettle();
    expect(find.byKey(_controlKey), findsNothing);

    await tester.tap(find.byKey(_toggleKey));
    await tester.pumpAndSettle();
    expect(enabled, isTrue);
    expect(find.byKey(_controlKey), findsOneWidget);
  });

  testWidgets('a color chip fills its button and says what the color is for', (WidgetTester tester) async {
    int pressCount = 0;
    final double size = AppInteractionProfiles.touch.iconButtonSize;
    await pumpInPanel(
      tester,
      Center(
        child: ColorChipButton(color: AppColors.red, size: size, tooltip: _name, onPressed: () => pressCount++),
      ),
    );
    expect(tester.getSize(find.byType(ColorChipButton)), Size.square(size));
    expect(tester.widget<AppTooltip>(find.byType(AppTooltip)).message, _name);
    await tester.tap(find.byType(ColorChipButton));
    expect(pressCount, 1);
  });

  testWidgets('a list row lines up with the title of the dialog it is in', (WidgetTester tester) async {
    Future<double> labelInset({required bool isInDialog}) async {
      const Widget tile = AppListTile(title: Text(_name));
      await pumpInPanel(
        tester,
        isInDialog
            ? const AppModalScope(
                form: AppModalForm.card,
                isShort: false,
                keepsCanvasInView: false,
                child: tile,
              )
            : tile,
      );
      return tester.getRect(find.text(_name)).left - tester.getRect(find.byType(AppListTile)).left;
    }

    expect(await labelInset(isInDialog: true), 0);
    expect(await labelInset(isInDialog: false), greaterThan(0));
  });

  testWidgets('a menu too tall for either side of its button covers it instead of losing items', (
    WidgetTester tester,
  ) async {
    const int itemCount = 9;
    await tester.pumpWidget(
      buildLocalizedScaffoldTestApp(
        bodyBuilder: (BuildContext _) => Center(
          child: AppPopupMenuButton<int>(
            itemBuilder: (BuildContext _) => <AppPopupMenuItem<int>>[
              for (int i = 0; i < itemCount; i++) buildMenuItem<int>(value: i, text: '$_name $i'),
            ],
            onSelected: (int _) {},
            child: const AppSvgIcon(icon: AppIcon.moreVert),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(AppPopupMenuButton<int>));
    await tester.pumpAndSettle();
    final Rect screen = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
    for (int i = 0; i < itemCount; i++) {
      final Rect item = tester.getRect(find.text('$_name $i'));
      expect(screen.contains(item.topLeft) && screen.contains(item.bottomRight), isTrue, reason: 'item $i');
      expect(find.text('$_name $i').hitTestable(), findsOneWidget);
    }
  });
}
