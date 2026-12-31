import 'package:flutter_test/flutter_test.dart';
import 'package:english_master_ai/speaking_text_metrics.dart';

void main() {
  group('SpeakingTextMetrics.countWords', () {
    test('counts words separated by spaces and line breaks', () {
      expect(SpeakingTextMetrics.countWords('Hello   there\nfriend'), 3);
    });

    test('returns zero for empty or whitespace-only text', () {
      expect(SpeakingTextMetrics.countWords(''), 0);
      expect(SpeakingTextMetrics.countWords('  \n  '), 0);
    });
  });

  group('SpeakingTextMetrics.estimatedSeconds', () {
    test('estimates speaking time at the default 120 words per minute', () {
      expect(SpeakingTextMetrics.estimatedSeconds(60), 30);
      expect(SpeakingTextMetrics.estimatedSeconds(120), 60);
    });

    test('supports a custom pace and guards invalid values', () {
      expect(SpeakingTextMetrics.estimatedSeconds(100, wordsPerMinute: 100), 60);
      expect(SpeakingTextMetrics.estimatedSeconds(0), 0);
      expect(SpeakingTextMetrics.estimatedSeconds(10, wordsPerMinute: 0), 0);
    });
  });

  group('SpeakingTextMetrics.countFillers', () {
    test('counts filler phrases case-insensitively', () {
      expect(
        SpeakingTextMetrics.countFillers('Um, I think, uh, you know, erm.'),
        4,
      );
    });

    test('does not match filler fragments inside other words', () {
      expect(SpeakingTextMetrics.countFillers('umbrella and autumn'), 0);
    });
  });

  group('SpeakingTextMetrics.csvCell', () {
    test('quotes values and escapes embedded quotes', () {
      expect(SpeakingTextMetrics.csvCell('She said "hello"'), '"She said ""hello"""');
    });

    test('handles null and commas safely', () {
      expect(SpeakingTextMetrics.csvCell(null), '""');
      expect(SpeakingTextMetrics.csvCell('A, B'), '"A, B"');
    });

    test('neutralizes spreadsheet formulas and leading whitespace', () {
      expect(SpeakingTextMetrics.csvCell('=1+1'), '"\'=1+1"');
      expect(SpeakingTextMetrics.csvCell('  @SUM(A1:A2)'), '"\'  @SUM(A1:A2)"');
      expect(SpeakingTextMetrics.csvCell('-1'), '"\'-1"');
    });
  });
}
