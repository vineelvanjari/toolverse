import 'package:flutter_test/flutter_test.dart';
import 'package:word_counter/features/word_counter/domain/word_counter.dart';

void main() {
  group('WordCounterEngine', () {
    test('returns zeros for empty input', () {
      final stats = WordCounterEngine.analyze('');
      expect(stats.words, 0);
      expect(stats.characters, 0);
      expect(stats.charactersNoSpaces, 0);
      expect(stats.sentences, 0);
      expect(stats.paragraphs, 0);
      expect(stats.lines, 0);
      expect(stats.averageWordLength, 0);
    });

    test(
      'counts words, spaces, sentences, paragraphs, and lines accurately',
      () {
        const sample = 'Hello world! How are you?\n\nThis is paragraph two.';
        final stats = WordCounterEngine.analyze(sample);
        expect(stats.words, 9);
        expect(stats.sentences, 3);
        expect(stats.paragraphs, 2);
        expect(stats.lines, 3);
        expect(stats.characters, sample.runes.length);
        expect(stats.charactersNoSpaces, greaterThan(0));
        expect(stats.readingTimeSeconds, greaterThan(0));
        expect(
          stats.speakingTimeSeconds,
          greaterThanOrEqualTo(stats.readingTimeSeconds),
        );
      },
    );

    test('handles multiple spaces, Unicode letters, and emojis', () {
      const sample = 'café   naïve  😀\nनमस्ते दुनिया';
      final stats = WordCounterEngine.analyze(sample);
      expect(stats.words, 4);
      expect(stats.lines, 2);
      // Emoji counts as 1 Unicode scalar value (rune), not 2 UTF-16 code units.
      expect(stats.characters, sample.runes.length);
    });

    test('handles punctuation-only input safely', () {
      final stats = WordCounterEngine.analyze('... !!! ???');
      expect(stats.words, 0);
      expect(stats.sentences, 0);
    });

    test('transforms text case, spaces, and duplicate lines', () {
      expect(WordCounterEngine.toUpperCase('Hello'), 'HELLO');
      expect(WordCounterEngine.toLowerCase('HeLLo'), 'hello');
      expect(
        WordCounterEngine.toTitleCase('hello WELL-KNOWN world'),
        'Hello Well-known World',
      );
      expect(
        WordCounterEngine.removeExtraSpaces('  hello   world \n  foo\t\tbar  '),
        'hello world\nfoo bar',
      );
      expect(
        WordCounterEngine.removeDuplicateLines('a\nb\na\nc\nb'),
        'a\nb\nc',
      );
    });
  });
}
