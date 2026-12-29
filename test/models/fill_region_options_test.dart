import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/fill_region_options.dart';

void main() {
  test('both options are off by default', () {
    expect(const FillRegionOptions(), const FillRegionOptions(closeGap: 0, expand: 0));
  });

  test('survives a round trip through JSON', () {
    const FillRegionOptions options = FillRegionOptions(closeGap: 12, expand: 3);
    expect(FillRegionOptions.fromJson(options.toJson()), options);
    expect(FillRegionOptions.fromJson(options.toJson()).hashCode, options.hashCode);
  });

  test('stored values outside the bounds are brought back in, and damaged ones are off', () {
    expect(
      FillRegionOptions.fromJson(const <String, Object?>{'closeGap': 9999, 'expand': -4}),
      const FillRegionOptions(closeGap: AppFloodFill.closeGapMax),
    );
    expect(
      FillRegionOptions.fromJson(const <String, Object?>{'closeGap': 'wide'}),
      const FillRegionOptions(),
    );
  });

  test('copyWith changes only what it is given', () {
    const FillRegionOptions options = FillRegionOptions(closeGap: 12, expand: 3);
    expect(options.copyWith(expand: 5), const FillRegionOptions(closeGap: 12, expand: 5));
    expect(options.copyWith(closeGap: 1), const FillRegionOptions(closeGap: 1, expand: 3));
    expect(options.toString(), 'FillRegionOptions(closeGap: 12, expand: 3)');
  });
}
