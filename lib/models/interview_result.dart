import 'answer.dart';
import 'interview.dart';
import 'interview_session.dart';
import 'question.dart';

/// A finished interview, as saved on the device and shown on S6/S7 (feature 3).
class InterviewResult {
  InterviewResult({
    required this.interview,
    required List<Answer> answers,
    required Set<int> skipped,
    required this.completedAt,
  }) : answers = List.unmodifiable(answers),
       skipped = Set.unmodifiable(skipped);

  /// Freezes a session when the user reaches the summary.
  factory InterviewResult.fromSession(
    InterviewSession session, {
    DateTime? completedAt,
  }) {
    final interview = session.interview;
    return InterviewResult(
      interview: Interview(
        id: interview.id,
        jobTitle: interview.jobTitle,
        jobAdText: interview.jobAdText,
        type: interview.type,
        language: interview.language,
        requirements: interview.requirements,
        questions: interview.questions,
        createdAt: interview.createdAt,
        status: InterviewStatus.completed,
      ),
      answers: [
        for (final q in interview.questions) ...session.attemptsFor(q.order),
      ],
      skipped: {
        for (final q in interview.questions)
          if (session.isSkipped(q.order)) q.order,
      },
      completedAt: completedAt ?? DateTime.now(),
    );
  }

  /// Answers with a score of this or lower are "weak" (FR-14).
  static const double weakScore = 6;

  final Interview interview;

  /// Every attempt at every question, retries included.
  final List<Answer> answers;
  final Set<int> skipped;
  final DateTime completedAt;

  String get id => interview.id;

  List<Answer> attemptsFor(int order) => [
    for (final a in answers)
      if (a.questionOrder == order) a,
  ]..sort((a, b) => a.attemptNo.compareTo(b.attemptNo));

  Answer? latestFor(int order) {
    final attempts = attemptsFor(order);
    return attempts.isEmpty ? null : attempts.last;
  }

  /// The latest attempt of every answered question, in question order.
  List<Answer> get latestAnswers => [
    for (final q in interview.questions) ?latestFor(q.order),
  ];

  int get answeredCount => latestAnswers.length;
  int get skippedCount => skipped.length;
  bool get hasAnswers => answeredCount > 0;

  /// F3-1: mean of the latest attempts, skipped questions left out.
  double? get overallScore {
    final latest = latestAnswers;
    if (latest.isEmpty) return null;
    final sum = latest.fold<double>(0, (s, a) => s + a.feedback.average);
    return (sum / latest.length * 10).round() / 10;
  }

  /// F3-9: answered questions whose latest score is [weakScore] or lower.
  List<Question> get weakQuestions => [
    for (final q in interview.questions)
      if ((latestFor(q.order)?.feedback.average ?? 11) <= weakScore) q,
  ];

  /// A new interview with only the weak questions, renumbered from 1.
  Interview weakPractice({DateTime? now}) {
    final created = now ?? DateTime.now();
    final weak = weakQuestions;
    return Interview(
      id: created.microsecondsSinceEpoch.toString(),
      jobTitle: interview.jobTitle,
      jobAdText: interview.jobAdText,
      type: interview.type,
      language: interview.language,
      requirements: interview.requirements,
      questions: [
        for (var i = 0; i < weak.length; i++)
          Question(
            order: i + 1,
            text: weak[i].text,
            category: weak[i].category,
          ),
      ],
      createdAt: created,
    );
  }

  Map<String, dynamic> toJson() => {
    'interview': interview.toJson(),
    'answers': [for (final a in answers) a.toJson()],
    'skipped': skipped.toList()..sort(),
    'completedAt': completedAt.toIso8601String(),
  };

  factory InterviewResult.fromJson(Map<String, dynamic> json) =>
      InterviewResult(
        interview: Interview.fromJson(
          json['interview'] as Map<String, dynamic>,
        ),
        answers: [
          for (final a in json['answers'] as List)
            Answer.fromJson(a as Map<String, dynamic>),
        ],
        skipped: {for (final o in json['skipped'] as List) o as int},
        completedAt: DateTime.parse(json['completedAt'] as String),
      );
}
