import 'package:material_ui/material_ui.dart';

import 'cv_profile.dart';

/// Interview type chosen on S3 (FR-3).
enum InterviewType {
  general('כללי'),
  professional('מקצועי'),
  mixed('משולב');

  const InterviewType(this.label);

  /// Hebrew label shown in the UI.
  final String label;
}

/// Language of the questions (FR-3). Also decides the text direction.
enum InterviewLanguage {
  he('עברית', TextDirection.rtl),
  en('English', TextDirection.ltr);

  const InterviewLanguage(this.label, this.textDirection);

  final String label;
  final TextDirection textDirection;
}

/// Everything the user chooses on S3 before an interview is built.
class InterviewSettings {
  const InterviewSettings({
    required this.jobAdText,
    this.type = InterviewType.mixed,
    this.questionCount = defaultQuestionCount,
    this.language = InterviewLanguage.he,
    this.cv,
  }) : assert(
         questionCount >= minQuestions && questionCount <= maxQuestions,
         'questionCount must be between $minQuestions and $maxQuestions',
       );

  /// FR-2: the job ad must be 50–5,000 characters.
  static const int minAdLength = 50;
  static const int maxAdLength = 5000;

  /// FR-3: 3–10 questions.
  static const int minQuestions = 3;
  static const int maxQuestions = 10;
  static const int defaultQuestionCount = 6;

  final String jobAdText;
  final InterviewType type;
  final int questionCount;
  final InterviewLanguage language;

  /// Questions are also built from this CV, when set (feature 5).
  final CvProfile? cv;

  /// True when the ad length (ignoring surrounding spaces) is within FR-2's limits.
  static bool isValidAdLength(String text) {
    final length = text.trim().length;
    return length >= minAdLength && length <= maxAdLength;
  }

  InterviewSettings copyWith({InterviewType? type}) {
    return InterviewSettings(
      jobAdText: jobAdText,
      type: type ?? this.type,
      questionCount: questionCount,
      language: language,
      cv: cv,
    );
  }
}
