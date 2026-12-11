import 'answer_feedback.dart';

/// How the answer was given (feature 4, F4-10).
enum AnswerInputMode { typed, voice }

/// One attempt at answering a question (PRD section 11, entity Answer).
/// Every retry is a new Answer with a higher [attemptNo].
class Answer {
  const Answer({
    required this.questionOrder,
    required this.text,
    required this.attemptNo,
    required this.createdAt,
    required this.feedback,
    this.inputMode = AnswerInputMode.typed,
  });

  /// The answered question's [Question.order].
  final int questionOrder;
  final String text;

  /// 1 for the first attempt, 2 for the first retry, and so on.
  final int attemptNo;
  final DateTime createdAt;
  final AnswerFeedback feedback;
  final AnswerInputMode inputMode;

  Map<String, dynamic> toJson() => {
    'questionOrder': questionOrder,
    'text': text,
    'attemptNo': attemptNo,
    'createdAt': createdAt.toIso8601String(),
    'feedback': feedback.toJson(),
    'inputMode': inputMode.name,
  };

  factory Answer.fromJson(Map<String, dynamic> json) => Answer(
    questionOrder: json['questionOrder'] as int,
    text: json['text'] as String,
    attemptNo: json['attemptNo'] as int,
    createdAt: DateTime.parse(json['createdAt'] as String),
    feedback: AnswerFeedback.fromJson(json['feedback'] as Map<String, dynamic>),
    // Answers saved before feature 4 have no mode: they were typed.
    inputMode:
        AnswerInputMode.values.asNameMap()[json['inputMode']] ??
        AnswerInputMode.typed,
  );
}
