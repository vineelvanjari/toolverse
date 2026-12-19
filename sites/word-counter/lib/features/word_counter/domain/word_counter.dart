class TextStats {
  const TextStats({
    required this.words,
    required this.characters,
    required this.charactersNoSpaces,
    required this.sentences,
    required this.paragraphs,
    required this.lines,
    required this.readingTimeSeconds,
    required this.speakingTimeSeconds,
    required this.averageWordLength,
  });

  final int words;
  final int characters;
  final int charactersNoSpaces;
  final int sentences;
  final int paragraphs;
  final int lines;
  final int readingTimeSeconds;
  final int speakingTimeSeconds;
  final double averageWordLength;

  static const TextStats empty = TextStats(
    words: 0,
    characters: 0,
    charactersNoSpaces: 0,
    sentences: 0,
    paragraphs: 0,
    lines: 0,
    readingTimeSeconds: 0,
    speakingTimeSeconds: 0,
    averageWordLength: 0,
  );

  String get readingTimeLabel =>
      WordCounterEngine.formatDuration(readingTimeSeconds);
  String get speakingTimeLabel =>
      WordCounterEngine.formatDuration(speakingTimeSeconds);

  String toSummaryText() {
    return [
      'Words: $words',
      'Characters: $characters',
      'Characters (no spaces): $charactersNoSpaces',
      'Sentences: $sentences',
      'Paragraphs: $paragraphs',
      'Lines: $lines',
      'Reading time (~200 wpm): $readingTimeLabel',
      'Speaking time (~130 wpm): $speakingTimeLabel',
      'Average word length: ${averageWordLength.toStringAsFixed(2)} chars',
    ].join('\n');
  }
}

class WordCounterEngine {
  /// Average adult reading speed in words per minute.
  static const int readingWpm = 200;

  /// Average clear speaking speed in words per minute.
  static const int speakingWpm = 130;

  /// Unicode-aware word pattern matching letters, combining marks (for Indic,
  /// Arabic, and decomposed accented scripts), and numbers plus internal
  /// apostrophes or hyphens (e.g. don't, well-known, café, नमस्ते, 2026).
  static final RegExp _wordRegex = RegExp(
    r"[\p{L}\p{M}\p{N}]+(?:['’\-][\p{L}\p{M}\p{N}]+)*",
    unicode: true,
  );

  /// Counts sentence-ending punctuation groups (. ! ? । …).
  static final RegExp _sentenceRegex = RegExp(
    r'[^.!?।…]+(?:[.!?।…]+|$)',
    unicode: true,
  );

  static final RegExp _whitespaceRegex = RegExp(r'\s+', unicode: true);
  static final RegExp _lineBreakRegex = RegExp(r'\r\n|\r|\n');
  static final RegExp _blankLineSplitRegex = RegExp(
    r'(?:\r\n|\r|\n)\s*(?:\r\n|\r|\n)+',
  );

  static TextStats analyze(String text) {
    if (text.isEmpty) return TextStats.empty;

    final normalizedLinesText = text
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
    final characters = normalizedLinesText.runes.length;
    final withoutSpaces = normalizedLinesText.replaceAll(_whitespaceRegex, '');
    final charactersNoSpaces = withoutSpaces.runes.length;

    final wordMatches = _wordRegex.allMatches(normalizedLinesText).toList();
    final words = wordMatches.length;

    int totalWordChars = 0;
    for (final match in wordMatches) {
      final token = match.group(0) ?? '';
      totalWordChars += token.runes.length;
    }
    final avgWordLength = words == 0 ? 0.0 : totalWordChars / words;

    final trimmed = normalizedLinesText.trim();
    int sentences = 0;
    if (trimmed.isNotEmpty) {
      for (final m in _sentenceRegex.allMatches(trimmed)) {
        final segment = m.group(0) ?? '';
        if (_wordRegex.hasMatch(segment)) {
          sentences += 1;
        }
      }
    }

    int paragraphs = 0;
    if (trimmed.isNotEmpty) {
      paragraphs = trimmed
          .split(_blankLineSplitRegex)
          .where((p) => p.trim().isNotEmpty)
          .length;
    }

    final lines = normalizedLinesText.split('\n').length;

    final readingSeconds = words == 0 ? 0 : ((words / readingWpm) * 60).ceil();
    final speakingSeconds = words == 0
        ? 0
        : ((words / speakingWpm) * 60).ceil();

    return TextStats(
      words: words,
      characters: characters,
      charactersNoSpaces: charactersNoSpaces,
      sentences: sentences,
      paragraphs: paragraphs,
      lines: lines,
      readingTimeSeconds: readingSeconds,
      speakingTimeSeconds: speakingSeconds,
      averageWordLength: avgWordLength,
    );
  }

  static String formatDuration(int seconds) {
    if (seconds <= 0) return '0 sec';
    if (seconds < 60) return '$seconds sec';
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;
    if (remaining == 0) return '$minutes min';
    return '$minutes min $remaining sec';
  }

  static String toUpperCase(String text) => text.toUpperCase();

  static String toLowerCase(String text) => text.toLowerCase();

  static String toTitleCase(String text) {
    return text.replaceAllMapped(_wordRegex, (match) {
      final word = match.group(0)!;
      final runes = word.runes.toList();
      if (runes.isEmpty) return word;
      final first = String.fromCharCode(runes.first).toUpperCase();
      final rest = String.fromCharCodes(runes.skip(1)).toLowerCase();
      return '$first$rest';
    });
  }

  /// Collapses repeated spaces/tabs per line and trims line edges while
  /// preserving single line breaks.
  static String removeExtraSpaces(String text) {
    final normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    return normalized
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .join('\n')
        .trim();
  }

  /// Removes duplicate lines while preserving first-seen order.
  static String removeDuplicateLines(String text, {bool caseSensitive = true}) {
    final normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final seen = <String>{};
    final result = <String>[];
    for (final line in normalized.split(_lineBreakRegex)) {
      final key = caseSensitive ? line : line.toLowerCase();
      if (seen.add(key)) {
        result.add(line);
      }
    }
    return result.join('\n');
  }
}
