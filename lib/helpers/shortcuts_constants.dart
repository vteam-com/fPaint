// ignore: fcheck_one_class_per_file
/// Display strings for keyboard modifier keys.
///
/// Apple platforms show the standard key glyphs (as printed on Apple keyboards);
/// other platforms spell the modifier out.
abstract class ShortcutModifiers {
  static const String cmd = '\u2318';
  static const String ctrl = 'Ctrl';
  static const String ctrlSymbol = '\u2303';
  static const String option = '\u2325';
  static const String alt = 'Alt';
  static const String shift = 'Shift';
  static const String shiftSymbol = '\u21E7';

  /// Separator placed between a modifier and the key it is combined with.
  static const String separator = ' + ';
}

/// Display strings for individual keyboard keys.
abstract class ShortcutKeys {
  static const String zero = '0';
  static const String escape = 'Esc';
  static const String backspace = 'Backspace';
  static const String delete = 'Delete';
  static const String f1 = 'F1';
  static const String slash = '/';
  static const String plus = '+';
  static const String minus = '-';
  static const String tab = 'Tab';
  static const String bracketLeft = '[';
  static const String bracketRight = ']';
  static const String four = '4';
  static const String six = '6';
  static const String a = 'A';
  static const String b = 'B';
  static const String c = 'C';
  static const String d = 'D';
  static const String e = 'E';
  static const String f = 'F';
  static const String n = 'N';
  static const String o = 'O';
  static const String s = 'S';
  static const String t = 'T';
  static const String v = 'V';
  static const String x = 'X';
  static const String y = 'Y';
  static const String z = 'Z';
}
