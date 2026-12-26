import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _iconUnder(InteractionLayoutProfile? profile) {
  const Widget icon = Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: AppSvgIcon(icon: AppIcon.undo)),
  );
  return profile == null ? icon : InteractionDensity(profile: profile, child: icon);
}

void main() {
  group('defaultInteractionInputModality', () {
    test('phones and tablets start in touch so they never open desktop-dense', () {
      expect(defaultInteractionInputModality(TargetPlatform.iOS), InteractionInputModality.touch);
      expect(defaultInteractionInputModality(TargetPlatform.android), InteractionInputModality.touch);
    });

    test('desktops start in mouse', () {
      expect(defaultInteractionInputModality(TargetPlatform.macOS), InteractionInputModality.mouse);
      expect(defaultInteractionInputModality(TargetPlatform.windows), InteractionInputModality.mouse);
      expect(defaultInteractionInputModality(TargetPlatform.linux), InteractionInputModality.mouse);
    });
  });

  group('desktop density', () {
    test('the mouse profile is denser than touch, which a pen shares', () {
      expect(AppInteractionProfiles.mouse.iconSize, lessThan(AppInteractionProfiles.touch.iconSize));
      expect(AppInteractionProfiles.mouse.buttonSpacing, lessThan(AppInteractionProfiles.touch.buttonSpacing));
      expect(AppInteractionProfiles.forModality(InteractionInputModality.pen), same(AppInteractionProfiles.touch));
    });

    test('the control-size setting fixes the profile or follows the input', () {
      for (final InteractionInputModality modality in InteractionInputModality.values) {
        expect(
          AppInteractionProfiles.resolve(ControlSize.automatic, modality),
          same(AppInteractionProfiles.forModality(modality)),
        );
        expect(AppInteractionProfiles.resolve(ControlSize.compact, modality), same(AppInteractionProfiles.mouse));
        expect(AppInteractionProfiles.resolve(ControlSize.large, modality), same(AppInteractionProfiles.touch));
      }
    });
  });

  group('InteractionDensity', () {
    testWidgets('icons without an explicit size follow the published profile', (WidgetTester tester) async {
      await tester.pumpWidget(_iconUnder(AppInteractionProfiles.mouse));

      expect(tester.getSize(find.byType(AppSvgIcon)), const Size.square(AppLayout.iconSizeDense));
    });

    testWidgets('icons fall back to touch sizing outside any scope', (WidgetTester tester) async {
      await tester.pumpWidget(_iconUnder(null));

      expect(tester.getSize(find.byType(AppSvgIcon)), Size.square(InteractionDensity.fallback.iconSize));
    });

    testWidgets('icons resize when the input modality changes', (WidgetTester tester) async {
      await tester.pumpWidget(_iconUnder(AppInteractionProfiles.mouse));
      await tester.pumpWidget(_iconUnder(AppInteractionProfiles.touch));

      expect(tester.getSize(find.byType(AppSvgIcon)), Size.square(AppInteractionProfiles.touch.iconSize));
    });

    testWidgets('an explicit size still wins over the profile', (WidgetTester tester) async {
      const double explicitSize = 40;
      await tester.pumpWidget(
        const InteractionDensity(
          profile: AppInteractionProfiles.mouse,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: AppSvgIcon(icon: AppIcon.undo, size: explicitSize),
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byType(AppSvgIcon)), const Size.square(explicitSize));
    });
  });

  group('EditorInteractionDensity', () {
    late AppPreferences preferences;
    late ShellProvider shellProvider;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      preferences = AppPreferences();
      await preferences.getPref();
      shellProvider = ShellProvider()..interactionInputModality = InteractionInputModality.mouse;
    });

    Widget scopedIcon(AppPreferences? prefs) => provideEditorControllerScopes(
      shell: shellProvider,
      preferences: prefs,
      child: _iconUnder(null),
    );

    testWidgets('the editor scopes publish the shell profile, embedded or not', (WidgetTester tester) async {
      await tester.pumpWidget(scopedIcon(null));
      expect(tester.getSize(find.byType(AppSvgIcon)), const Size.square(AppLayout.iconSizeDense));

      shellProvider.interactionInputModality = InteractionInputModality.touch;
      await tester.pump();
      expect(tester.getSize(find.byType(AppSvgIcon)), Size.square(AppInteractionProfiles.touch.iconSize));
    });

    testWidgets('adopts the stored control size and follows later changes', (WidgetTester tester) async {
      await preferences.setControlSize(ControlSize.large);
      await tester.pumpWidget(scopedIcon(preferences));
      expect(shellProvider.controlSize, ControlSize.large);
      expect(tester.getSize(find.byType(AppSvgIcon)), Size.square(AppInteractionProfiles.touch.iconSize));

      await preferences.setControlSize(ControlSize.compact);
      await tester.pump();
      expect(shellProvider.controlSize, ControlSize.compact);
      expect(tester.getSize(find.byType(AppSvgIcon)), const Size.square(AppLayout.iconSizeDense));
    });

    testWidgets('rebinds to replaced preferences and lets go of old ones', (WidgetTester tester) async {
      await tester.pumpWidget(scopedIcon(preferences));
      final AppPreferences replacement = AppPreferences();
      await tester.runAsync(replacement.getPref);
      await tester.pumpWidget(scopedIcon(replacement));

      await preferences.setControlSize(ControlSize.large);
      expect(shellProvider.controlSize, ControlSize.automatic);

      await replacement.setControlSize(ControlSize.compact);
      expect(shellProvider.controlSize, ControlSize.compact);

      await tester.pumpWidget(const SizedBox.shrink());
      await replacement.setControlSize(ControlSize.large);
      expect(shellProvider.controlSize, ControlSize.compact);
    });
  });
}
