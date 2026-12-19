import 'dart:convert';

enum JsonIndent {
  twoSpaces('2 spaces', '  '),
  fourSpaces('4 spaces', '    '),
  tabs('Tabs', '\t');

  const JsonIndent(this.label, this.value);
  final String label;
  final String value;
}

class JsonStats {
  const JsonStats({
    required this.objects,
    required this.arrays,
    required this.keys,
    required this.strings,
    required this.numbers,
    required this.booleans,
    required this.nulls,
    required this.maxDepth,
    required this.bytesUtf8,
  });

  final int objects;
  final int arrays;
  final int keys;
  final int strings;
  final int numbers;
  final int booleans;
  final int nulls;
  final int maxDepth;
  final int bytesUtf8;

  int get totalNodes => objects + arrays + strings + numbers + booleans + nulls;
}

class JsonProcessResult {
  const JsonProcessResult({
    required this.isValid,
    required this.output,
    this.parsed,
    this.stats,
    this.errorMessage,
    this.errorLine,
    this.errorColumn,
    this.errorOffset,
  });

  final bool isValid;
  final String output;
  final Object? parsed;
  final JsonStats? stats;
  final String? errorMessage;
  final int? errorLine;
  final int? errorColumn;
  final int? errorOffset;

  String get formattedErrorLocation {
    if (errorLine != null && errorColumn != null) {
      return 'Line $errorLine, Column $errorColumn';
    }
    if (errorOffset != null) {
      return 'Character offset $errorOffset';
    }
    return 'Unknown location';
  }
}

class JsonFormatterEngine {
  static const String sampleJson = '''{
  "brand": "TOOLVERSE",
  "mission": "Simple, useful, free tools for everyone.",
  "free": true,
  "version": 1,
  "tools": [
    { "name": "Percentage Calculator", "slug": "percentage-calculator", "localOnly": true },
    { "name": "Age Calculator", "slug": "age-calculator", "localOnly": true },
    { "name": "Word Counter", "slug": "word-counter", "localOnly": true },
    { "name": "JSON Formatter", "slug": "json-formatter", "localOnly": true },
    { "name": "QR Code Generator", "slug": "qr-generator", "localOnly": true }
  ],
  "notes": null
}''';

  static JsonProcessResult validate(String raw) {
    return _process(raw, mode: _Mode.validate, indent: JsonIndent.twoSpaces);
  }

  static JsonProcessResult format(
    String raw, {
    JsonIndent indent = JsonIndent.twoSpaces,
  }) {
    return _process(raw, mode: _Mode.format, indent: indent);
  }

  static JsonProcessResult minify(String raw) {
    return _process(raw, mode: _Mode.minify, indent: JsonIndent.twoSpaces);
  }

  static JsonProcessResult _process(
    String raw, {
    required _Mode mode,
    required JsonIndent indent,
  }) {
    if (raw.trim().isEmpty) {
      return const JsonProcessResult(
        isValid: false,
        output: '',
        errorMessage: 'Paste or type JSON input to format or validate.',
      );
    }

    try {
      final decoded = jsonDecode(raw);
      String output;
      switch (mode) {
        case _Mode.format:
          output = JsonEncoder.withIndent(indent.value).convert(decoded);
        case _Mode.minify:
          output = jsonEncode(decoded);
        case _Mode.validate:
          output = raw;
      }
      final stats = computeStats(decoded, output);
      return JsonProcessResult(
        isValid: true,
        output: output,
        parsed: decoded,
        stats: stats,
      );
    } on FormatException catch (e) {
      int? line;
      int? col;
      final offset = e.offset;
      if (offset != null && offset >= 0 && offset <= raw.length) {
        final lc = _offsetToLineColumn(raw, offset);
        line = lc.$1;
        col = lc.$2;
      }
      return JsonProcessResult(
        isValid: false,
        output: '',
        errorMessage: e.message,
        errorLine: line,
        errorColumn: col,
        errorOffset: offset,
      );
    } catch (e) {
      return JsonProcessResult(
        isValid: false,
        output: '',
        errorMessage: e.toString(),
      );
    }
  }

  static (int, int) _offsetToLineColumn(String text, int offset) {
    int line = 1;
    int col = 1;
    for (int i = 0; i < offset && i < text.length; i++) {
      final code = text.codeUnitAt(i);
      if (code == 0x0A) {
        line += 1;
        col = 1;
      } else if (code != 0x0D) {
        col += 1;
      }
    }
    return (line, col);
  }

  static JsonStats computeStats(Object? root, String outputText) {
    int objects = 0;
    int arrays = 0;
    int keys = 0;
    int strings = 0;
    int numbers = 0;
    int booleans = 0;
    int nulls = 0;
    int maxDepth = 0;

    void walk(Object? node, int depth) {
      if (depth > maxDepth) maxDepth = depth;
      if (node is Map) {
        objects += 1;
        keys += node.length;
        for (final entry in node.entries) {
          walk(entry.value, depth + 1);
        }
      } else if (node is List) {
        arrays += 1;
        for (final item in node) {
          walk(item, depth + 1);
        }
      } else if (node is String) {
        strings += 1;
      } else if (node is num) {
        numbers += 1;
      } else if (node is bool) {
        booleans += 1;
      } else if (node == null) {
        nulls += 1;
      }
    }

    walk(root, 1);
    return JsonStats(
      objects: objects,
      arrays: arrays,
      keys: keys,
      strings: strings,
      numbers: numbers,
      booleans: booleans,
      nulls: nulls,
      maxDepth: maxDepth,
      bytesUtf8: utf8.encode(outputText).length,
    );
  }
}

enum _Mode { format, minify, validate }
