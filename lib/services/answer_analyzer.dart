import '../models/answer_feedback.dart';
import '../models/interview.dart';
import '../models/question.dart';

/// Thrown when an answer has fewer than [AnswerAnalyzer.minWords] words.
class AnswerTooShortException implements Exception {
  const AnswerTooShortException(this.wordCount);
  final int wordCount;

  @override
  String toString() => 'AnswerTooShortException($wordCount words)';
}

/// Analyzes one answer and returns structured feedback (FR-7).
///
/// The screens only know this interface, so the on-device implementation
/// ([LocalAnswerAnalyzer]) can later be replaced by an LLM behind a server.
abstract interface class AnswerAnalyzer {
  /// PRD section 09: an answer under 5 words cannot be analyzed.
  static const int minWords = 5;

  /// Counts words the same way everywhere (UI hint and analyzer).
  static int countWords(String text) =>
      text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

  Future<AnswerFeedback> analyze({
    required Interview interview,
    required Question question,
    required String answer,
  });
}
