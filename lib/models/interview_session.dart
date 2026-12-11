import 'answer.dart';
import 'interview.dart';
import 'question.dart';

/// The state of an interview while the user goes through it:
/// which question is shown, every answer attempt and which questions were skipped.
class InterviewSession {
  InterviewSession(this.interview) : assert(interview.questions.isNotEmpty);

  final Interview interview;

  int _index = 0;
  final Map<int, List<Answer>> _attempts = {};
  final Set<int> _skipped = {};

  /// 0-based position of the current question.
  int get index => _index;
  Question get current => interview.questions[_index];
  int get total => interview.questions.length;
  bool get isLast => _index == total - 1;

  /// All attempts at the question with this [order], oldest first.
  List<Answer> attemptsFor(int order) =>
      List.unmodifiable(_attempts[order] ?? const <Answer>[]);

  Answer? latestFor(int order) => _attempts[order]?.last;

  /// The attempt number the next answer to the current question will get.
  int get nextAttemptNo => attemptsFor(current.order).length + 1;

  bool isSkipped(int order) => _skipped.contains(order);

  /// Records an answer to the current question.
  void addAnswer(Answer answer) {
    assert(answer.questionOrder == current.order);
    _attempts.putIfAbsent(answer.questionOrder, () => []).add(answer);
  }

  /// FR-8: marks the current question as skipped (only if it has no answer).
  void skipCurrent() {
    if (attemptsFor(current.order).isEmpty) _skipped.add(current.order);
  }

  /// Moves to the next question. Does nothing on the last question.
  void moveNext() {
    if (!isLast) _index++;
  }

  /// Latest attempt of every answered question, in question order.
  List<Answer> get latestAnswers => [
    for (final q in interview.questions) ?latestFor(q.order),
  ];

  int get answeredCount => latestAnswers.length;
  int get skippedCount => _skipped.length;

  /// Mean of the latest attempts' averages, rounded to one decimal.
  /// Skipped questions are not counted (FR-8). Null when nothing was answered.
  double? get overallScore {
    final answers = latestAnswers;
    if (answers.isEmpty) return null;
    final sum = answers.fold<double>(0, (s, a) => s + a.feedback.average);
    return (sum / answers.length * 10).round() / 10;
  }

  /// True once the user has typed or saved anything worth confirming on exit.
  bool get hasProgress => _attempts.isNotEmpty || _skipped.isNotEmpty;
}
