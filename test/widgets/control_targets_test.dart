import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/fill_model.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/color_selector.dart';
import 'package:fpaint/widgets/fill_widget.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/side_panel_header.dart';
import 'package:fpaint/widgets/tool_attribute_widget.dart';
import 'package:fpaint/widgets/top_menu_and_layers_panel.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/widget_test_harness.dart';

const Key _switchKey = Key('switch');
const String _name = 'Symmetry';
const double _panelWidth = AppLayout.sidePanelExpandedMax;
const double _panelHeight = 400;

/// How far a value may be off after stepping a slider.
const double _tolerance = 0.001;

/// Both control sizes, by the setting that fixes them.
const Map<ControlSize, InteractionLayoutProfile> _profiles = <ControlSize, InteractionLayoutProfile>{
  ControlSize.compact: AppInteractionProfiles.mouse,
  ControlSize.large: AppInteractionProfiles.touch,
};

/// How large the controls answer, which the active control size decides, and
/// what they tell a screen reader.
void main() {
  /// Shows [child], [width] wide, among controls sized by [profile].
  Future<void> pumpControl(
    WidgetTester tester,
    InteractionLayoutProfile profile,
    Widget child, {
    double width = _panelWidth,
  }) => tester.pumpWidget(
    InteractionDensity(
      profile: profile,
      child: buildLocalizedScaffoldTestApp(
        bodyBuilder: (BuildContext _) => Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );

  for (final MapEntry<ControlSize, InteractionLayoutProfile>(
        key: ControlSize size,
        value: InteractionLayoutProfile profile,
      )
      in _profiles.entries) {
    group('${size.name} controls', () {
      testWidgets('sliders, the color ones too, are as high as an icon button', (WidgetTester tester) async {
        await pumpControl(
          tester,
          profile,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const AppSlider(value: 0, onChanged: null),
              ColorSelector(color: AppColors.primary, onColorChanged: (Color _) {}),
            ],
          ),
        );

        final Finder sliders = find.byType(AppSlider);
        expect(sliders, findsNWidgets(4));
        expect(profile.sliderHeight, greaterThanOrEqualTo(profile.iconButtonSize));
        for (int i = 0; i < sliders.evaluate().length; i++) {
          expect(tester.getSize(sliders.at(i)).height, profile.sliderHeight, reason: 'slider $i');
        }
      });

      testWidgets('a switch on the rail answers as widely as a button there', (WidgetTester tester) async {
        bool isOn = false;
        await pumpControl(
          tester,
          profile,
          ToolAttributeWidget(
            name: _name,
            compact: true,
            enabled: isOn,
            enabledToggleKey: _switchKey,
            onEnabledChanged: (bool value) => isOn = value,
            childLeft: const SizedBox.square(dimension: AppLayout.iconSize),
          ),
          width: AppLayout.toolbarButtonSize,
        );

        final Rect target = tester.getRect(find.byKey(_switchKey));
        expect(target.width, greaterThanOrEqualTo(profile.railButtonSize.width));
        expect(target.height, greaterThanOrEqualTo(profile.railButtonSize.height));

        await tester.tapAt(target.topLeft + const Offset(1, 1));
        expect(isOn, isTrue, reason: 'the space around the switch belongs to it');
      });

      testWidgets('a gradient handle answers around its knob', (WidgetTester tester) async {
        final FillModel model = FillModel()
          ..mode = FillMode.linear
          ..addPoint(GradientPoint(offset: const Offset(100, 100), color: AppColors.black))
          ..addPoint(GradientPoint(offset: const Offset(300, 300), color: AppColors.white))
          ..isVisible = true;
        await pumpControl(
          tester,
          profile,
          SizedBox(
            height: _panelHeight,
            child: FillWidget(fillModel: model, onUpdate: (GradientPoint _) {}, onApply: () {}, onCancel: () {}),
          ),
        );

        final Finder handle = find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}0'));
        final Rect target = tester.getRect(handle);
        expect(target.size, Size.square(profile.iconButtonSize));
        final Finder knob = find.descendant(of: handle, matching: find.byType(DecoratedBox)).first;
        expect(tester.getRect(knob).center, const Offset(100, 100), reason: 'the knob stays on its point');
        expect(tester.getSize(knob), Size.square(profile.dragHandleSize));

        await tester.dragFrom(target.topLeft + const Offset(1, 1), const Offset(40, 0));
        await tester.pump();
        expect(model.gradientPoints.first.offset.dx, greaterThan(100));
      });
    });
  }

  group('the Layers header', () {
    late AppPreferences preferences;
    late ShellProvider shell;

    setUp(() async {
      preferences = await createTestPreferences();
      shell = ShellProvider();
    });

    Future<void> pumpHeader(WidgetTester tester, {required bool isExpanded, required ControlSize size}) async {
      await preferences.setControlSize(size);
      shell.isSidePanelExpanded = isExpanded;
      final AppProvider app = AppProvider(preferences: preferences);
      await tester.pumpWidget(
        provideEditorControllerScopes(
          shell: shell,
          preferences: preferences,
          app: app,
          layers: app.layers,
          child: buildLocalizedTestApp(
            home: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: isExpanded ? _panelWidth : AppLayout.sidePanelCollapsed,
                height: _panelHeight,
                child: const TopMenuAndLayersPanel(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Rect rectOf(WidgetTester tester, Key key) => tester.getRect(find.byKey(key));

    for (final MapEntry<ControlSize, InteractionLayoutProfile>(
          key: ControlSize size,
          value: InteractionLayoutProfile profile,
        )
        in _profiles.entries) {
      testWidgets('keeps its ${size.name} buttons full size, at the end of the panel', (WidgetTester tester) async {
        await pumpHeader(tester, isExpanded: true, size: size);
        final Rect scope = rectOf(tester, Keys.layersAllLayersToggleButton);
        final Rect picker = rectOf(tester, Keys.layerPickerToggleButton);
        expect(scope.size, Size.square(profile.iconButtonSize));
        expect(picker.size, scope.size);
        expect(picker.right, _panelWidth - AppSpacing.medium);
      });

      testWidgets('keeps its ${size.name} buttons full size on the rail', (WidgetTester tester) async {
        await pumpHeader(tester, isExpanded: false, size: size);
        final Rect title = tester.getRect(
          find.descendant(of: find.byType(SidePanelHeader), matching: find.byType(FittedBox)).first,
        );
        final Rect scope = rectOf(tester, Keys.layersAllLayersToggleButton);
        final Rect picker = rectOf(tester, Keys.layerPickerToggleButton);
        expect(scope.size, profile.railButtonSize);
        expect(picker.size, scope.size);
        expect(picker.right, lessThanOrEqualTo(AppLayout.sidePanelCollapsed));
        // Only finger-sized buttons need a row of their own.
        expect(scope.top >= title.bottom, size == ControlSize.large);
      });
    }
  });

  group('screen readers', () {
    testWidgets('a slider has a name and a value, and steps up and down', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      double value = AppVisual.half;
      await pumpControl(
        tester,
        AppInteractionProfiles.touch,
        StatefulBuilder(
          builder: (BuildContext _, StateSetter setState) => AppSlider(
            value: value,
            semanticsLabel: _name,
            onChanged: (double next) => setState(() => value = next),
          ),
        ),
      );

      final Finder slider = find.bySemanticsLabel(_name);
      expect(
        tester.getSemantics(slider),
        isSemantics(
          isSlider: true,
          label: _name,
          value: '50%',
          increasedValue: '60%',
          decreasedValue: '40%',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );

      tester.semantics.increase(find.semantics.byLabel(_name));
      await tester.pump();
      expect(value, moreOrLessEquals(0.6, epsilon: _tolerance));

      tester.semantics.decrease(find.semantics.byLabel(_name));
      tester.semantics.decrease(find.semantics.byLabel(_name));
      await tester.pump();
      expect(value, lessThan(0.6));
      semantics.dispose();
    });

    testWidgets('a slider in few steps moves a whole one, and a still one does not move', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpControl(
        tester,
        AppInteractionProfiles.touch,
        const AppSlider(value: 0, divisions: AppMath.pair, semanticsLabel: _name, onChanged: null),
      );
      final SemanticsData data = tester.getSemantics(find.bySemanticsLabel(_name)).getSemanticsData();
      expect(data.increasedValue, isEmpty);
      expect(data.hasAction(SemanticsAction.increase), isFalse);

      double value = 0;
      await pumpControl(
        tester,
        AppInteractionProfiles.touch,
        AppSlider(
          value: value,
          divisions: AppMath.pair,
          semanticsLabel: _name,
          onChanged: (double next) => value = next,
        ),
      );
      tester.semantics.increase(find.semantics.byLabel(_name));
      expect(value, AppVisual.half);
      semantics.dispose();
    });

    testWidgets('the color sliders say which part of the color they change', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpControl(
        tester,
        AppInteractionProfiles.touch,
        ColorSelector(color: AppColors.primary, onColorChanged: (Color _) {}),
      );
      final AppLocalizations l10n = AppLocalizations.of(tester.element(find.byType(ColorSelector)))!;
      for (final String label in <String>[l10n.colorHue, l10n.colorLightness, l10n.colorOpacity]) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
      semantics.dispose();
    });

    testWidgets('the switch of a tool option has the name of the option', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpControl(
        tester,
        AppInteractionProfiles.touch,
        ToolAttributeWidget(
          name: _name,
          compact: true,
          enabled: true,
          enabledToggleKey: _switchKey,
          onEnabledChanged: (bool _) {},
          childLeft: const SizedBox.square(dimension: AppLayout.iconSize),
        ),
        width: AppLayout.toolbarButtonSize,
      );
      expect(
        tester.getSemantics(find.byKey(_switchKey)),
        isSemantics(label: _name, isToggled: true, hasTapAction: true),
      );
      semantics.dispose();
    });
  });
}
