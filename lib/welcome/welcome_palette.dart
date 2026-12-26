import 'dart:ui' show Color;

/// The colors and light of the welcome painting at one time of day.
class WelcomePalette {
  const WelcomePalette({
    required this.skyTop,
    required this.skyMiddle,
    required this.skyBottom,
    required this.light,
    required this.lightHeight,
    required this.cloud,
    required this.farRidge,
    required this.peak,
    required this.litFace,
    required this.snow,
    required this.trees,
    required this.lakeTop,
    required this.lakeBottom,
  });

  /// The palette for the hour of [moment].
  factory WelcomePalette.at(DateTime moment) {
    return switch (moment.hour) {
      >= _dawnHour && < _dayHour => dawn,
      >= _dayHour && < _sunsetHour => day,
      >= _sunsetHour && < _nightHour => sunset,
      _ => night,
    };
  }

  static const WelcomePalette dawn = WelcomePalette(
    skyTop: Color(0xFF5B7DB1),
    skyMiddle: Color(0xFFB7A6BF),
    skyBottom: Color(0xFFFFD3B0),
    light: Color(0xFFFFF4D6),
    lightHeight: 116,
    cloud: Color(0xFFFFE3D3),
    farRidge: Color(0xFFA9A3C4),
    peak: Color(0xFF5E6A94),
    litFace: Color(0xFFE9A79A),
    snow: Color(0xFFFFF6F0),
    trees: Color(0xFF26364A),
    lakeTop: Color(0xFFF3C3A8),
    lakeBottom: Color(0xFF4B6A9B),
  );
  static const WelcomePalette day = WelcomePalette(
    skyTop: Color(0xFF3E8EDB),
    skyMiddle: Color(0xFF86BDEB),
    skyBottom: Color(0xFFCDE9FA),
    light: Color(0xFFFFF6CF),
    lightHeight: 54,
    cloud: Color(0xFFFFFFFF),
    farRidge: Color(0xFF9DBAD3),
    peak: Color(0xFF4F6D8C),
    litFace: Color(0xFF8FB0C6),
    snow: Color(0xFFFFFFFF),
    trees: Color(0xFF1F4A45),
    lakeTop: Color(0xFF9CD0EA),
    lakeBottom: Color(0xFF1F6AA5),
  );
  static const WelcomePalette sunset = WelcomePalette(
    skyTop: Color(0xFF35235C),
    skyMiddle: Color(0xFFB5476E),
    skyBottom: Color(0xFFFF9E5E),
    light: Color(0xFFFFF2C4),
    lightHeight: 118,
    cloud: Color(0xFFF6A06A),
    farRidge: Color(0xFF8E5C93),
    peak: Color(0xFF3B3269),
    litFace: Color(0xFFDB6B7E),
    snow: Color(0xFFF7E6F2),
    trees: Color(0xFF14142B),
    lakeTop: Color(0xFFE08468),
    lakeBottom: Color(0xFF2E1F52),
  );
  static const WelcomePalette night = WelcomePalette(
    skyTop: Color(0xFF0B1230),
    skyMiddle: Color(0xFF1F2F5E),
    skyBottom: Color(0xFF3C5487),
    light: Color(0xFFF3F6FF),
    lightHeight: 54,
    cloud: Color(0xFF5A6E9E),
    farRidge: Color(0xFF34477A),
    peak: Color(0xFF1C2750),
    litFace: Color(0xFF5870A8),
    snow: Color(0xFFDCE6FA),
    trees: Color(0xFF070B1C),
    lakeTop: Color(0xFF3F5A8E),
    lakeBottom: Color(0xFF0C1432),
  );

  static const int _dawnHour = 5;
  static const int _dayHour = 8;
  static const int _sunsetHour = 17;
  static const int _nightHour = 21;

  final Color cloud;
  final Color farRidge;
  final Color lakeBottom;
  final Color lakeTop;

  /// The sun or moon.
  final Color light;

  /// How far down the painting the sun or moon sits.
  final double lightHeight;

  /// The faces of the peaks turned to the light.
  final Color litFace;
  final Color peak;
  final Color skyBottom;
  final Color skyMiddle;
  final Color skyTop;
  final Color snow;
  final Color trees;
}
