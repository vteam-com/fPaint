import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/app_buttons.dart';

/// The least contrast WCAG asks of text with what is behind it.
const double _textContrast = 4.5;

/// The least contrast WCAG asks of an icon with what is behind it.
const double _iconContrast = 3;

/// What WCAG adds to both luminances, for the light a screen always reflects.
const double _flare = 0.05;

double _contrast(Color a, Color b) {
  final double first = a.computeLuminance() + _flare;
  final double second = b.computeLuminance() + _flare;
  return first > second ? first / second : second / first;
}

void main() {
  test('white text reads on every filled button', () {
    for (final AppButtonLabelSemantic semantic in <AppButtonLabelSemantic>[
      AppButtonLabelSemantic.filled,
      AppButtonLabelSemantic.filledDangerous,
    ]) {
      expect(
        _contrast(AppColors.white, semantic.backgroundColor),
        greaterThanOrEqualTo(_textContrast),
        reason: semantic.name,
      );
    }
    expect(_contrast(AppColors.white, AppColors.activeFill), greaterThanOrEqualTo(_textContrast));
  });

  test('the red of a hidden layer shows on its row, and the row on the panel', () {
    expect(
      _contrast(AppColors.layerHiddenWarning, AppColors.layerHiddenBackground),
      greaterThanOrEqualTo(_iconContrast),
    );
    expect(AppColors.layerHiddenBackground, isNot(AppColors.background));
  });

  test('a selected icon shows on every panel surface', () {
    for (final Color surface in <Color>[AppColors.background, AppColors.surface, AppColors.surfaceVariant]) {
      expect(_contrast(AppColors.selected, surface), greaterThanOrEqualTo(_iconContrast));
    }
  });
}
