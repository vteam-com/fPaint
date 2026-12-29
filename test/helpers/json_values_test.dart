import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/json_values.dart';

const String _key = 'value';

void main() {
  test('decodeJsonObject reads an object and gives an empty one for anything else', () {
    expect(decodeJsonObject('{"value": 3}'), <String, Object?>{_key: 3});
    for (final String? text in <String?>[null, '', 'not json', '[1]', '7']) {
      expect(decodeJsonObject(text), isEmpty, reason: '$text');
    }
  });

  test('the typed readers fall back when a value is missing or mistyped', () {
    const Map<String, Object?> numbers = <String, Object?>{_key: 2.5};
    expect(jsonInt(numbers, _key, 9), 2);
    expect(jsonDouble(numbers, _key, 9), 2.5);
    expect(jsonString(numbers, _key, 'fallback'), 'fallback');

    const Map<String, Object?> text = <String, Object?>{_key: 'ink'};
    expect(jsonInt(text, _key, 9), 9);
    expect(jsonDouble(text, _key, 9), 9);
    expect(jsonString(text, _key, 'fallback'), 'ink');
    expect(jsonInt(const <String, Object?>{}, _key, 9), 9);
  });
}
