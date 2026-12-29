import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/widget_test_harness.dart';

const Size _phone = Size(402, 874);
const Size _phoneOnItsSide = Size(874, 402);
const Size _tablet = Size(1194, 834);
const Offset _outside = Offset(20, 20);
const String _title = 'Title';
const String _cancel = 'Cancel';
const String _apply = 'Apply';
const String _longLabel = 'Ajouter comme nouveau calque';

/// The one frame every dialog has, in each of its forms.
void main() {
  Future<BuildContext> pumpHost(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildLocalizedTestApp(home: const Scaffold(body: SizedBox.expand())));
    return tester.element(find.byType(Scaffold));
  }

  /// A dialog with a title, some content and [labels] as its buttons, the last
  /// one the primary.
  Widget dialog({List<String> labels = const <String>[_cancel, _apply], VoidCallback? onCancel}) => AppDialog(
    title: _title,
    onCancel: onCancel,
    content: const SizedBox(height: 100, width: double.infinity),
    actions: <Widget>[
      AppRowPrimaryButton(onPressed: () {}, text: labels.last),
      for (final String label in labels.take(labels.length - 1)) AppRowSecondaryButton(onPressed: () {}, text: label),
    ],
  );

  Color? barrierColor(WidgetTester tester) =>
      tester.widget<ModalBarrier>(find.byType(ModalBarrier).last).color ??
      tester.widgetList<AnimatedModalBarrier>(find.byType(AnimatedModalBarrier)).lastOrNull?.color.value;

  testWidgets('a dialog is a sheet on a phone and a card on a larger screen', (WidgetTester tester) async {
    for (final Size size in <Size>[_phone, _phoneOnItsSide, _tablet]) {
      final BuildContext context = await pumpHost(tester, size);
      showAppDialog<void>(context: context, builder: (BuildContext _) => dialog());
      await tester.pumpAndSettle();

      final Rect surface = tester.getRect(find.byType(AppOverlaySurface));
      final bool isSheet = size != _tablet;
      expect(surface.bottom == size.height, isSheet, reason: 'on the bottom edge at $size');
      expect(surface.width == size.width, isSheet, reason: 'across the screen at $size');
      expect(find.byKey(Keys.appSheetHandle), isSheet ? findsOneWidget : findsNothing);

      Navigator.of(context).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('only a dialog that adjusts the canvas leaves it undimmed', (WidgetTester tester) async {
    final BuildContext context = await pumpHost(tester, _tablet);
    showAppDialog<void>(context: context, builder: (BuildContext _) => dialog());
    await tester.pumpAndSettle();
    expect(barrierColor(tester), AppColors.scrim);
    await tester.tapAt(_outside);
    await tester.pumpAndSettle();
    expect(find.byType(AppDialog), findsNothing);

    showAppAdjustment<void>(context: context, builder: (BuildContext _) => dialog());
    await tester.pumpAndSettle();
    expect(barrierColor(tester), isNot(AppColors.scrim));
    final Rect card = tester.getRect(find.byType(AppOverlaySurface));
    expect(card.top, greaterThan(_tablet.height / AppMath.pair), reason: 'low, to leave the canvas in view');
    await tester.tapAt(_outside);
    await tester.pumpAndSettle();
    expect(find.byType(AppDialog), findsNothing);
  });

  testWidgets('dragging the top of a sheet down closes it, and a short drag does not', (WidgetTester tester) async {
    final BuildContext context = await pumpHost(tester, _phone);
    showAppDialog<void>(context: context, builder: (BuildContext _) => dialog());
    await tester.pumpAndSettle();
    final Rect rest = tester.getRect(find.byType(AppOverlaySurface));

    await tester.timedDrag(find.byKey(Keys.appSheetHandle), const Offset(0, 30), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(AppOverlaySurface)), rest);

    await tester.timedDrag(find.byKey(Keys.appSheetHandle), Offset(0, rest.height), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(AppDialog), findsNothing);
  });

  testWidgets('Escape cancels where leaving keeps the changes', (WidgetTester tester) async {
    final BuildContext context = await pumpHost(tester, _tablet);
    int cancelCount = 0;
    showAppAdjustment<void>(
      context: context,
      builder: (BuildContext _) => dialog(onCancel: () => cancelCount++),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(cancelCount, 1);
    expect(find.byType(AppDialog), findsOneWidget, reason: 'the dialog decides how it cancels');
  });

  testWidgets('the buttons of a sheet share its width, with the primary last', (WidgetTester tester) async {
    final BuildContext context = await pumpHost(tester, _phone);
    showAppDialog<void>(context: context, builder: (BuildContext _) => dialog());
    await tester.pumpAndSettle();

    final Rect cancel = tester.getRect(find.byType(AppButtonText));
    final Rect apply = tester.getRect(find.byType(AppButtonPrimary));
    expect(cancel.width, apply.width);
    expect(cancel.height, AppInteractionProfiles.touch.buttonSize);
    expect(cancel.right, lessThan(apply.left));
  });

  testWidgets('buttons too long to sit side by side stack at full size', (WidgetTester tester) async {
    for (final Size size in <Size>[_phone, _tablet]) {
      final BuildContext context = await pumpHost(tester, size);
      showAppDialog<void>(
        context: context,
        builder: (BuildContext _) => dialog(labels: <String>[_cancel, _longLabel, _apply]),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final Rect longButton = tester.getRect(find.widgetWithText(AppButtonText, _longLabel));
      expect(longButton.top, greaterThan(tester.getRect(find.widgetWithText(AppButtonText, _cancel)).bottom));
      expect(longButton.bottom, lessThan(tester.getRect(find.byType(AppButtonPrimary)).top));
      // Shown at the size of the others rather than shrunk to a share.
      expect(
        tester.getRect(find.text(_longLabel)).height,
        moreOrLessEquals(tester.getRect(find.text(_apply)).height),
      );
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('on a short screen the buttons sit beside the title', (WidgetTester tester) async {
    final BuildContext context = await pumpHost(tester, _phoneOnItsSide);
    showAppDialog<void>(context: context, builder: (BuildContext _) => dialog());
    await tester.pumpAndSettle();

    expect(
      tester.getCenter(find.byType(AppButtonPrimary)).dy,
      moreOrLessEquals(tester.getCenter(find.text(_title)).dy, epsilon: AppSpacing.thin),
    );
  });

  testWidgets('a rotated phone keeps the same dialog open', (WidgetTester tester) async {
    final BuildContext context = await pumpHost(tester, _phone);
    showAppDialog<void>(
      context: context,
      builder: (BuildContext _) => const AppDialog(content: AppTextField()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(AppTextField), _title);
    tester.view.physicalSize = _phoneOnItsSide;
    await tester.pumpAndSettle();
    expect(find.text(_title), findsOneWidget);
    expect(tester.getRect(find.byType(AppOverlaySurface)).bottom, _phoneOnItsSide.height);
  });
}
