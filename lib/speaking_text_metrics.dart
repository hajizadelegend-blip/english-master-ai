/// Pure text metrics used by the Speaking Studio and its unit tests.
class SpeakingTextMetrics {
  SpeakingTextMetrics._();

  static int countWords(String text) {
    return text.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;
  }

  static int estimatedSeconds(int wordCount, {int wordsPerMinute = 120}) {
    if (wordCount <= 0 || wordsPerMinute <= 0) return 0;
    return (wordCount / wordsPerMinute * 60).round();
  }

  static int countFillers(String text) {
    return RegExp(r'\b(um+|uh+|erm+)\b|\byou know\b',
            caseSensitive: false)
        .allMatches(text)
        .length;
  }

  static String csvCell(String? value) {
    final raw = value ?? '';
    // Prevent spreadsheet formula injection when CSV is opened in Excel/Sheets.
    final safe = RegExp(r'^\\s*[=+\\-@]').hasMatch(raw) ? "'$raw" : raw;
    return '"${safe.replaceAll('"', '""')}"';
  }
}
