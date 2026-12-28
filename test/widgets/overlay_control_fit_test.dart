import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/overlay_control_fit.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';

const List<int> _groups = <int>[4, 3];
const Rect _phoneArea = Rect.fromLTRB(8, 8, 367, 600);
const Rect _wideArea = Rect.fromLTRB(8, 8, 1000, 600);

void main() {
  OverlayControlFit fit({required double centerX, Rect? area}) => OverlayControlFit.resolve(
    profile: AppInteractionProfiles.touch,
    groupButtonCounts: _groups,
    centerX: centerX,
    area: area,
  );

  double widthOf(OverlayControlFit fit) => overlayControlRowWidth(
    buttonSize: fit.buttonSize,
    spacing: fit.spacing,
    groupButtonCounts: _groups,
  );

  test('without an area, the row keeps its size and its center', () {
    final OverlayControlFit result = fit(centerX: 0);
    expect(result.buttonSize, AppInteractionProfiles.touch.buttonSize);
    expect(result.spacing, AppInteractionProfiles.touch.buttonSpacing);
    expect(result.left, -widthOf(result) / 2);
  });

  test('in an area with room, the row keeps its size but stays inside', () {
    final OverlayControlFit left = fit(centerX: 0, area: _wideArea);
    expect(left.buttonSize, AppInteractionProfiles.touch.buttonSize);
    expect(left.left, _wideArea.left);

    final OverlayControlFit right = fit(centerX: _wideArea.right, area: _wideArea);
    expect(right.left + widthOf(right), _wideArea.right);
  });

  test('in a phone-narrow area, the row shrinks to fit and stays touchable', () {
    final OverlayControlFit result = fit(centerX: _phoneArea.center.dx, area: _phoneArea);
    expect(result.left, greaterThanOrEqualTo(_phoneArea.left));
    expect(result.left + widthOf(result), lessThanOrEqualTo(_phoneArea.right + 0.001));
    expect(result.buttonSize, greaterThanOrEqualTo(44));
  });
}
