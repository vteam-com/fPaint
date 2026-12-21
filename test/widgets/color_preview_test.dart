import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/color_preview.dart';
import 'package:fpaint/widgets/transparent_background.dart';
import 'package:material_ui/material_ui.dart';

const double _waterDropIconViewBoxSize = 24.0;
const double _waterDropVisibleWidth = 16.0;
const double _waterDropVisibleHeight = 19.5;
const double _waterDropHorizontalScale = _waterDropIconViewBoxSize / _waterDropVisibleWidth;
const double _waterDropVerticalScale = _waterDropIconViewBoxSize / _waterDropVisibleHeight;
const double _scaleTolerance = 0.000001;
const double _compactPreviewInnerSize = AppSpacing.largest - (AppSpacing.small * AppMath.pair);
const Color _userChosenColor = Color(0xFFFF38FD);
const Duration _svgDecodeWait = Duration(milliseconds: 300);

/// Vertical fraction of the swatch sampled for the drop fill: inside the drop's
/// round lower body, below the centered hex label.
const double _dropFillSampleHeightFactor = 0.75;
const int _rgbaChannelCount = 4;
const int _greenChannelOffset = 1;
const int _blueChannelOffset = 2;
const int _alphaChannelOffset = 3;

/// Returns the nearest render object at or above [renderObject] that paints
/// into its own compositing layer.
RenderObject _owningRepaintBoundary(RenderObject renderObject) {
  RenderObject current = renderObject;
  while (!current.isRepaintBoundary) {
    current = current.parent!;
  }
  return current;
}

/// Pumps the brush-panel swatch for [color] and lets the SVG drop decode.
Future<void> _pumpSwatch(WidgetTester tester, GlobalKey boundaryKey, Color color) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: RepaintBoundary(
          key: boundaryKey,
          child: colorPreviewWithTransparentPaper(
            key: UniqueKey(),
            minimal: false,
            color: color,
            onPressed: () {},
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(_svgDecodeWait));
  await tester.pumpAndSettle();
}

/// Reads the RGBA pixel inside the drop's fill from the swatch boundary.
Future<List<int>> _sampleDropFill(WidgetTester tester, GlobalKey boundaryKey) async {
  final List<int>? rgba = await tester.runAsync(() async {
    final RenderRepaintBoundary boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage();
    final ByteData bytes = (await image.toByteData())!;
    final int x = image.width ~/ AppMath.pair;
    final int y = (image.height * _dropFillSampleHeightFactor).toInt();
    final int offset = (y * image.width + x) * _rgbaChannelCount;
    image.dispose();
    return <int>[
      bytes.getUint8(offset),
      bytes.getUint8(offset + _greenChannelOffset),
      bytes.getUint8(offset + _blueChannelOffset),
      bytes.getUint8(offset + _alphaChannelOffset),
    ];
  });
  return rgba!;
}

int _channel8(double value) => (value * AppLimits.rgbChannelMax).round();

void main() {
  group('ColorPreview', () {
    testWidgets('renders the drop through the shared app icon asset without shrinking the preview footprint', (
      WidgetTester tester,
    ) async {
      const Color previewColor = Color(0xFF3399FF);
      const Size expectedSize = Size(AppLayout.layerPreviewCompactSize, AppLayout.layerPreviewCompactSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: ColorPreview(
              color: previewColor,
              minimal: false,
              text: '',
              onPressed: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      final Finder previewSurface = find
          .descendant(
            of: find.byType(ColorPreview).first,
            matching: find.byType(GestureDetector),
          )
          .first;

      expect(tester.getSize(previewSurface), expectedSize);

      final Finder iconFinder = find
          .descendant(
            of: find.byType(ColorPreview).first,
            matching: find.byType(AppSvgIcon),
          )
          .first;
      final List<Transform> transforms = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byType(ColorPreview).first,
              matching: find.byType(Transform),
            ),
          )
          .toList();
      final List<AppSvgIcon> icons = tester
          .widgetList<AppSvgIcon>(
            find.descendant(
              of: find.byType(ColorPreview).first,
              matching: find.byType(AppSvgIcon),
            ),
          )
          .toList();

      expect(iconFinder, findsOneWidget);
      expect(transforms.length, 1);
      expect(icons.length, 1);
      expect(icons.first.icon, AppIcon.waterDrop);
      expect(icons.first.color, previewColor);
      expect(icons.first.size, expectedSize.width);
      expect(transforms.first.transform.storage[0], _waterDropHorizontalScale);
      expect(transforms.first.transform.storage[5], closeTo(_waterDropVerticalScale, _scaleTolerance));
    });

    testWidgets('calls onPressed when tapped', (WidgetTester tester) async {
      int tapCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: ColorPreview(
              color: Colors.blue,
              onPressed: () {
                tapCount += 1;
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final Finder previewSurface = find
          .descendant(
            of: find.byType(ColorPreview).first,
            matching: find.byType(GestureDetector),
          )
          .first;

      await tester.tap(previewSurface);
      await tester.pump();

      expect(tapCount, 1);
    });

    testWidgets('shows alpha above RGB pairs for displayed color values', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: ColorPreview(
              color: const Color(0x803399FF),
              minimal: false,
              text: '3399FF\n80',
              onPressed: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('80'), findsOneWidget);
      expect(find.text('33 99 FF'), findsOneWidget);
      expect(find.text('3399FF\n80'), findsNothing);
    });

    testWidgets('scales stacked text to avoid overflow in compact previews', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox.square(
              dimension: _compactPreviewInnerSize,
              child: ColorPreview(
                color: const Color(0x80FFFFFF),
                minimal: false,
                text: 'FFFFFF\nFF',
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('FF'), findsOneWidget);
      expect(find.text('FF FF FF'), findsOneWidget);
    });

    group('brush-panel swatch (transparent paper)', () {
      testWidgets('fills the drop with the user-chosen color, not black', (WidgetTester tester) async {
        final GlobalKey boundaryKey = GlobalKey();

        await _pumpSwatch(tester, boundaryKey, AppColors.black);
        await _pumpSwatch(tester, boundaryKey, _userChosenColor);

        final List<int> rgba = await _sampleDropFill(tester, boundaryKey);
        expect(rgba, <int>[
          _channel8(_userChosenColor.r),
          _channel8(_userChosenColor.g),
          _channel8(_userChosenColor.b),
          _channel8(_userChosenColor.a),
        ]);
      });

      // Impeller (MetalSDF) paints a color-filtered image black when it shares a
      // layer with the checkerboard's ImageShader fill, so the swatch drop showed
      // black whatever color the user picked. The test renderer (Skia) does not
      // have that bug, so guard the invariant that prevents it.
      testWidgets('keeps the checkerboard in a different compositing layer than the drop', (
        WidgetTester tester,
      ) async {
        await _pumpSwatch(tester, GlobalKey(), _userChosenColor);

        final RenderObject paperPaint = tester.renderObject(
          find.descendant(of: find.byType(TransparentPaper), matching: find.byType(CustomPaint)),
        );
        final RenderObject drop = tester.renderObject(find.byType(AppSvgIcon));

        expect(
          identical(_owningRepaintBoundary(paperPaint), _owningRepaintBoundary(drop)),
          isFalse,
        );
      });
    });
  });
}
