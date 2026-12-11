/// Kind of question (PRD section 11, Question.category).
enum QuestionCategory {
  general('כללית'),
  professional('מקצועית');

  const QuestionCategory(this.label);

  final String label;
}

/// One interview question (PRD section 11, entity Question).
class Question {
  const Question({
    required this.order,
    required this.text,
    required this.category,
  });

  /// 1-based position in the interview.
  final int order;
  final String text;
  final QuestionCategory category;

  Map<String, dynamic> toJson() => {
    'order': order,
    'text': text,
    'category': category.name,
  };

  factory Question.fromJson(Map<String, dynamic> json) => Question(
    order: json['order'] as int,
    text: json['text'] as String,
    category: QuestionCategory.values.byName(json['category'] as String),
  );
}
