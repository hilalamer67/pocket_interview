import 'package:pocket_interview/models/answer.dart';
import 'package:pocket_interview/models/answer_feedback.dart';
import 'package:pocket_interview/models/interview.dart';
import 'package:pocket_interview/models/interview_result.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/models/question.dart';

/// Feedback whose four scores are all [score] (so its average is [score]).
AnswerFeedback feedbackOf(
  int score, {
  List<String> strengths = const ['s1', 's2'],
  List<String> improvements = const ['i1', 'i2'],
}) => AnswerFeedback(
  contentScore: score,
  structureScore: score,
  clarityScore: score,
  languageScore: score,
  strengths: strengths,
  improvements: improvements,
  improvedAnswer: 'improved $score',
);

/// A finished interview with one question per entry in [scores].
/// A null score means the question was skipped.
InterviewResult resultWithScores(
  List<int?> scores, {
  String id = 'r1',
  String jobTitle = 'מפתח/ת Flutter',
  DateTime? completedAt,
  InterviewLanguage language = InterviewLanguage.he,
}) {
  final date = completedAt ?? DateTime(2026, 12, 11, 10);
  return InterviewResult(
    interview: Interview(
      id: id,
      jobTitle: jobTitle,
      jobAdText: 'ad',
      type: InterviewType.mixed,
      language: language,
      requirements: const ['Flutter'],
      questions: [
        for (var i = 0; i < scores.length; i++)
          Question(
            order: i + 1,
            text: 'שאלה ${i + 1}',
            category: QuestionCategory.professional,
          ),
      ],
      createdAt: date,
      status: InterviewStatus.completed,
    ),
    answers: [
      for (var i = 0; i < scores.length; i++)
        if (scores[i] != null)
          Answer(
            questionOrder: i + 1,
            text: 'תשובה ${i + 1}',
            attemptNo: 1,
            createdAt: date,
            feedback: feedbackOf(scores[i]!),
          ),
    ],
    skipped: {
      for (var i = 0; i < scores.length; i++)
        if (scores[i] == null) i + 1,
    },
    completedAt: date,
  );
}
