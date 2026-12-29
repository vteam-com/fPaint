import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/json_values.dart';

/// How the paint bucket treats the line art around the area it fills.
///
/// Both distances are in canvas pixels, and zero turns the option off. Immutable
/// value type, stored in the preferences like the hatch settings.
class FillRegionOptions {
  const FillRegionOptions({
    this.closeGap = AppMath.zero,
    this.expand = AppMath.zero,
  });

  /// Reads the options written by [toJson], within the [AppFloodFill] bounds.
  factory FillRegionOptions.fromJson(Map<String, Object?> json) => FillRegionOptions(
    closeGap: jsonInt(json, _keyCloseGap, AppMath.zero),
    expand: jsonInt(json, _keyExpand, AppMath.zero),
  ).clamped();

  static const String _keyCloseGap = 'closeGap';
  static const String _keyExpand = 'expand';

  /// Widest gap in the lines the fill does not leak through.
  final int closeGap;

  /// How far the fill reaches under the lines around it.
  final int expand;

  /// Returns a copy with every field clamped to the [AppFloodFill] bounds.
  FillRegionOptions clamped() => FillRegionOptions(
    closeGap: closeGap.clamp(AppMath.zero, AppFloodFill.closeGapMax),
    expand: expand.clamp(AppMath.zero, AppFloodFill.expandMax),
  );

  /// Returns a copy with the given fields replaced.
  FillRegionOptions copyWith({int? closeGap, int? expand}) => FillRegionOptions(
    closeGap: closeGap ?? this.closeGap,
    expand: expand ?? this.expand,
  );

  /// The options as JSON; see [FillRegionOptions.fromJson].
  Map<String, Object> toJson() => <String, Object>{
    _keyCloseGap: closeGap,
    _keyExpand: expand,
  };

  @override
  bool operator ==(Object other) => other is FillRegionOptions && other.closeGap == closeGap && other.expand == expand;

  @override
  int get hashCode => Object.hash(closeGap, expand);

  @override
  String toString() => 'FillRegionOptions(closeGap: $closeGap, expand: $expand)';
}
