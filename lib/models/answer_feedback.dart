/// Feedback on one answer (FR-7; PRD section 11, entity Feedback).
///
/// Named AnswerFeedback because Flutter already has a `Feedback` class.
class AnswerFeedback {
  AnswerFeedback({
    required int contentScore,
    required int structureScore,
    required int clarityScore,
    required int languageScore,
    required this.strengths,
    required this.improvements,
    required this.improvedAnswer,
    this.backupCause,
  }) : contentScore = clampScore(contentScore),
       structureScore = clampScore(structureScore),
       clarityScore = clampScore(clarityScore),
       languageScore = clampScore(languageScore);

  static const int minScore = 1;
  static const int maxScore = 10;

  /// PRD section 11: a score outside 1–10 is never shown as is.
  static int clampScore(int score) => score.clamp(minScore, maxScore);

  final int contentScore;
  final int structureScore;
  final int clarityScore;
  final int languageScore;

  /// Exactly two each (FR-7).
  final List<String> strengths;
  final List<String> improvements;

  /// A sample improved answer, built from the user's own sentences.
  final String improvedAnswer;

  /// Why the AI could not give this feedback, when it was built on the
  /// device instead. Shown to the user; not saved.
  final String? backupCause;

  /// The same feedback, marked as built on the device because of [cause].
  AnswerFeedback withBackupCause(String cause) => AnswerFeedback(
    contentScore: contentScore,
    structureScore: structureScore,
    clarityScore: clarityScore,
    languageScore: languageScore,
    strengths: strengths,
    improvements: improvements,
    improvedAnswer: improvedAnswer,
    backupCause: cause,
  );

  /// Mean of the four scores, rounded to one decimal.
  double get average {
    final sum = contentScore + structureScore + clarityScore + languageScore;
    return (sum / 4 * 10).round() / 10;
  }

  Map<String, dynamic> toJson() => {
    'contentScore': contentScore,
    'structureScore': structureScore,
    'clarityScore': clarityScore,
    'languageScore': languageScore,
    'strengths': strengths,
    'improvements': improvements,
    'improvedAnswer': improvedAnswer,
  };

  factory AnswerFeedback.fromJson(Map<String, dynamic> json) => AnswerFeedback(
    contentScore: json['contentScore'] as int,
    structureScore: json['structureScore'] as int,
    clarityScore: json['clarityScore'] as int,
    languageScore: json['languageScore'] as int,
    strengths: List<String>.from(json['strengths'] as List),
    improvements: List<String>.from(json['improvements'] as List),
    improvedAnswer: json['improvedAnswer'] as String,
  );
}
