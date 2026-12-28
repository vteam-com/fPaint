import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('overlay mode handle math', () {
    test('overlayModeHandleCenter steps one button plus spacing per index, inside the surface padding', () {
      final Offset first = overlayModeHandleCenter(
        surfaceLeft: 10,
        surfaceTop: 20,
        buttonSize: 40,
        spacing: 4,
        buttonIndex: overlayTranslateButtonIndex,
      );
      final Offset third = overlayModeHandleCenter(
        surfaceLeft: 10,
        surfaceTop: 20,
        buttonSize: 40,
        spacing: 4,
        buttonIndex: overlayRotateButtonIndex,
      );
      const Offset padding = Offset(overlayControlSurfacePadding, overlayControlSurfacePadding);
      expect(first, const Offset(30, 40) + padding);
      expect(third, const Offset(118, 40) + padding);
    });

    testWidgets('overlayControlRowWidth matches the laid-out toolbar, so centring is exact', (
      WidgetTester tester,
    ) async {
      const double buttonSize = 40;
      const double spacing = 4;
      const Key rowKey = Key('toolbar');
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (BuildContext context) {
              final AppLocalizations l10n = AppLocalizations.of(context)!;
              const OverlayModeAction idle = OverlayModeAction();
              return Center(
                child: Row(
                  key: rowKey,
                  mainAxisSize: MainAxisSize.min,
                  spacing: spacing,
                  children: <Widget>[
                    buildOverlayModeRow(
                      l10n: l10n,
                      buttonSize: buttonSize,
                      iconSize: AppLayout.iconSize,
                      spacing: spacing,
                      translate: idle,
                      scale: idle,
                      rotate: idle,
                      transform: idle,
                    ),
                    buildOverlayControlSurface(
                      child: buildOverlayConfirmCancelButtons(
                        l10n: l10n,
                        buttonSize: buttonSize,
                        spacing: spacing,
                        onConfirm: () {},
                        onCancel: () {},
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      // Regression: the transform toolbar summed only the button content, so it
      // was centred two surface paddings wide of its real width.
      expect(
        tester.getSize(find.byKey(rowKey)).width,
        overlayControlRowWidth(
          buttonSize: buttonSize,
          spacing: spacing,
          groupButtonCounts: const <int>[overlayModeButtonCount, AppMath.pair],
        ),
      );
    });

    test('scaleFactorForHandleDrag returns the distance ratio, or null on the pivot', () {
      expect(
        scaleFactorForHandleDrag(handleCenter: const Offset(10, 0), pivot: Offset.zero, dragDelta: const Offset(10, 0)),
        closeTo(2, 1e-9),
      );
      expect(
        scaleFactorForHandleDrag(handleCenter: Offset.zero, pivot: Offset.zero, dragDelta: const Offset(10, 0)),
        isNull,
      );
    });

    test('angleDeltaForHandleDrag returns the swept angle around the pivot', () {
      final double angle = angleDeltaForHandleDrag(
        handleCenter: const Offset(10, 0),
        pivot: Offset.zero,
        dragDelta: const Offset(-10, 10),
      );
      expect(angle, closeTo(pi / 2, 1e-9));
    });

    test('overlayControlGroupContentWidth counts gaps between buttons only', () {
      expect(overlayControlGroupContentWidth(buttonSize: 40, spacing: 4, buttonCount: 3), 128);
      expect(overlayControlGroupContentWidth(buttonSize: 40, spacing: 4, buttonCount: 0), 0);
    });

    test('centeredPositioned pins the top-left so the child is centred', () {
      final Positioned positioned = centeredPositioned(
        center: const Offset(50, 60),
        size: const Size(20, 10),
        child: const SizedBox(),
      );
      expect(positioned.left, 40);
      expect(positioned.top, 55);
      expect(positioned.width, isNull);
    });
  });

  testWidgets('overlay controls render feedback and semantic button states', (WidgetTester tester) async {
    int tapCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              buildOverlayFeedbackBubble(label: '125%'),
              buildOverlayCircleButton(
                tooltip: 'Confirm',
                icon: AppIcon.check,
                cursor: SystemMouseCursors.click,
                onTap: () {
                  tapCount += 1;
                },
              ),
              buildOverlayButton(
                tooltip: 'Zoom',
                cursor: SystemMouseCursors.click,
                width: 96,
                child: const AppText('100%', variant: AppTextVariant.label),
                showBorder: false,
                isSelected: true,
                onTap: () {},
              ),
              buildOverlayCircleButton(
                tooltip: 'Cancel',
                icon: AppIcon.close,
                contentSemantic: AppButtonContentSemantic.dangerous,
                cursor: SystemMouseCursors.click,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('125%'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);

    await tester.tap(
      find.byWidgetPredicate(
        (Widget w) => w is AppTooltip && w.message == 'Confirm',
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(tapCount, 1);

    final Finder confirmTooltip = find.byWidgetPredicate(
      (Widget widget) => widget is AppTooltip && widget.message == 'Confirm',
    );
    final Finder confirmButton = find.descendant(
      of: confirmTooltip,
      matching: find.byWidgetPredicate(
        (Widget widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    final Finder zoomButton = find.ancestor(
      of: find.text('100%'),
      matching: find.byWidgetPredicate(
        (Widget widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).shape == BoxShape.rectangle,
      ),
    );
    final Finder zoomText = find.descendant(of: zoomButton, matching: find.byType(Text));
    final Finder cancelIcon = find.descendant(
      of: find.byWidgetPredicate((Widget widget) => widget is AppTooltip && widget.message == 'Cancel'),
      matching: find.byType(AppSvgIcon),
    );

    expect(
      (tester.widget<Container>(confirmButton).decoration! as BoxDecoration).color,
      AppColors.buttonBackground,
    );
    expect((tester.widget<Container>(zoomButton).decoration! as BoxDecoration).border, isNull);
    expect((tester.widget<Container>(zoomButton).decoration! as BoxDecoration).color, AppColors.buttonSelected);
    expect(tester.widget<Text>(zoomText).style?.color, AppColors.buttonEnable);
    expect(tester.widget<AppSvgIcon>(cancelIcon).color, AppColors.buttonDanger);

    final TestGesture confirmPress = await tester.startGesture(tester.getCenter(confirmTooltip));
    await tester.pump();

    expect(
      (tester.widget<Container>(confirmButton).decoration! as BoxDecoration).color,
      AppColors.buttonSelected,
    );

    await confirmPress.up();
  });
  group('overlay placement with feedback', () {
    const double viewportHeight = 100;
    const double tallViewportHeight = 1000;
    const Widget buttonsRow = SizedBox(key: Key('buttons'));
    const Widget feedbackBubble = SizedBox(key: Key('feedback'));
    const Widget feedbackSpacer = SizedBox(key: Key('spacer'));

    test('flipped-to-bottom placement orders buttons, spacer, then feedback', () {
      final OverlayPlacement placement = computeOverlayPlacement(
        viewportHeight: tallViewportHeight,
        idealTop: -AppInteraction.imagePlacementButtonSize,
        bottomTop: viewportHeight,
        buttonSize: AppInteraction.imagePlacementButtonSize,
        spacing: AppInteraction.imagePlacementButtonSpacing,
        isFeedbackVisible: true,
      );

      expect(placement.isFlippedToBottom, isTrue);
      expect(
        placement.orderedColumnChildren(
          buttonsRow: buttonsRow,
          isFeedbackVisible: true,
          feedbackBubble: feedbackBubble,
          feedbackSpacer: feedbackSpacer,
        ),
        <Widget>[buttonsRow, feedbackSpacer, feedbackBubble],
      );
    });

    test('a taller row stops fitting below sooner', () {
      const double roomBelow = 50;
      OverlayPlacement place(double buttonSize) => computeOverlayPlacement(
        viewportHeight: viewportHeight,
        idealTop: -buttonSize,
        bottomTop: viewportHeight - roomBelow,
        buttonSize: buttonSize,
        spacing: AppInteraction.imagePlacementButtonSpacing,
        isFeedbackVisible: false,
      );

      expect(place(AppInteractionProfiles.mouse.buttonSize).isFlippedToBottom, isTrue);
      expect(place(AppInteractionProfiles.touch.buttonSize).isCentered, isTrue);
    });

    test('a row that would lie under a floating toolbar goes below the content, or to the middle', () {
      const double toolbarBottom = 80;
      OverlayPlacement place(double viewportHeight) => computeOverlayPlacement(
        viewportTop: toolbarBottom,
        viewportHeight: viewportHeight,
        idealTop: toolbarBottom - 1,
        bottomTop: viewportHeight == tallViewportHeight ? toolbarBottom * 2 : viewportHeight,
        buttonSize: AppInteraction.imagePlacementButtonSize,
        spacing: AppInteraction.imagePlacementButtonSpacing,
        isFeedbackVisible: false,
      );

      expect(place(tallViewportHeight).isFlippedToBottom, isTrue);
      expect(place(viewportHeight).isCentered, isTrue);
      expect(place(viewportHeight).controlsTop, toolbarBottom);
    });

    test('centred placement offsets the buttons below the feedback bubble', () {
      final OverlayPlacement placement = computeOverlayPlacement(
        viewportHeight: viewportHeight,
        idealTop: -AppInteraction.imagePlacementButtonSize,
        bottomTop: viewportHeight,
        buttonSize: AppInteraction.imagePlacementButtonSize,
        spacing: AppInteraction.imagePlacementButtonSpacing,
        isFeedbackVisible: true,
      );

      expect(placement.isCentered, isTrue);
      expect(
        placement.controlsTop,
        placement.centeredTop + AppInteraction.imagePlacementButtonSize + AppInteraction.imagePlacementButtonSpacing,
      );
    });
  });

  testWidgets('circle buttons re-tint an AppSvgIcon child and wrap other children in the content style', (
    WidgetTester tester,
  ) async {
    const Key iconChildKey = Key('icon-child');
    const Key plainChildKey = Key('plain-child');
    const String plainLabel = 'Aa';
    const String iconChildTooltip = 'Icon child';
    const String plainChildTooltip = 'Plain child';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: <Widget>[
              buildOverlayCircleButton(
                cursor: SystemMouseCursors.click,
                tooltip: iconChildTooltip,
                contentSemantic: AppButtonContentSemantic.dangerous,
                child: const AppSvgIcon(key: iconChildKey, icon: AppIcon.close),
              ),
              buildOverlayCircleButton(
                cursor: SystemMouseCursors.click,
                tooltip: plainChildTooltip,
                child: const Text(plainLabel, key: plainChildKey),
              ),
            ],
          ),
        ),
      ),
    );

    expect(tester.widget<AppSvgIcon>(find.byKey(iconChildKey).first).color, AppColors.buttonDanger);
    final DefaultTextStyle plainStyle = tester.widget<DefaultTextStyle>(
      find.ancestor(of: find.byKey(plainChildKey), matching: find.byType(DefaultTextStyle)).first,
    );
    expect(plainStyle.style.color, AppColors.buttonEnable);
  });
}
