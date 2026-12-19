import 'package:flutter_test/flutter_test.dart';
import 'package:json_formatter/features/json_formatter/domain/json_formatter.dart';

void main() {
  group('JsonFormatterEngine', () {
    test('formats valid nested JSON with 2 spaces, 4 spaces, and tabs', () {
      const raw = '{"a":1,"b":[true,null,"hi"]}';
      final two = JsonFormatterEngine.format(raw, indent: JsonIndent.twoSpaces);
      expect(two.isValid, isTrue);
      expect(two.output, contains('\n  "a": 1,'));

      final four = JsonFormatterEngine.format(
        raw,
        indent: JsonIndent.fourSpaces,
      );
      expect(four.output, contains('\n    "a": 1,'));

      final tabs = JsonFormatterEngine.format(raw, indent: JsonIndent.tabs);
      expect(tabs.output, contains('\n\t"a": 1,'));
    });

    test('minifies valid JSON cleanly', () {
      final res = JsonFormatterEngine.minify(JsonFormatterEngine.sampleJson);
      expect(res.isValid, isTrue);
      expect(res.output, isNot(contains('\n')));
    });

    test('handles empty object and array', () {
      final obj = JsonFormatterEngine.format('{}');
      expect(obj.isValid, isTrue);
      expect(obj.stats?.objects, 1);

      final arr = JsonFormatterEngine.format('[]');
      expect(arr.isValid, isTrue);
      expect(arr.stats?.arrays, 1);
    });

    test('reports error location for malformed JSON', () {
      const bad = '{\n  "a": 1,\n  "b": [1, 2,]\n}';
      final res = JsonFormatterEngine.validate(bad);
      expect(res.isValid, isFalse);
      expect(res.errorMessage, isNotEmpty);
      expect(res.errorLine, isNotNull);
      expect(res.errorColumn, isNotNull);
    });

    test('computes accurate statistics for sample JSON', () {
      final res = JsonFormatterEngine.format(JsonFormatterEngine.sampleJson);
      expect(res.stats?.objects, 6);
      expect(res.stats?.arrays, 1);
      expect(res.stats?.booleans, 6);
      expect(res.stats?.nulls, 1);
      expect(res.stats?.maxDepth, greaterThanOrEqualTo(3));
    });

    test('handles large JSON input smoothly', () {
      final list = List.generate(500, (i) => '{"id":$i,"ok":true}').join(',');
      final large = '[$list]';
      final res = JsonFormatterEngine.format(large);
      expect(res.isValid, isTrue);
      expect(res.stats?.objects, 500);
    });
  });
}
