import 'interview_settings.dart';
import 'question.dart';

/// Whether the user has finished the interview (PRD section 11).
enum InterviewStatus { inProgress, completed }

/// An interview built from a job ad (PRD section 11, entity Interview).
class Interview {
  const Interview({
    required this.id,
    required this.jobTitle,
    required this.jobAdText,
    required this.type,
    required this.language,
    required this.requirements,
    required this.questions,
    required this.createdAt,
    this.status = InterviewStatus.inProgress,
  });

  final String id;
  final String jobTitle;
  final String jobAdText;
  final InterviewType type;
  final InterviewLanguage language;

  /// FR-4: the main requirements found in the ad (0–5).
  final List<String> requirements;
  final List<Question> questions;
  final DateTime createdAt;
  final InterviewStatus status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'jobTitle': jobTitle,
    'jobAdText': jobAdText,
    'type': type.name,
    'language': language.name,
    'requirements': requirements,
    'questions': [for (final q in questions) q.toJson()],
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
  };

  factory Interview.fromJson(Map<String, dynamic> json) => Interview(
    id: json['id'] as String,
    jobTitle: json['jobTitle'] as String,
    jobAdText: json['jobAdText'] as String,
    type: InterviewType.values.byName(json['type'] as String),
    language: InterviewLanguage.values.byName(json['language'] as String),
    requirements: List<String>.from(json['requirements'] as List),
    questions: [
      for (final q in json['questions'] as List)
        Question.fromJson(q as Map<String, dynamic>),
    ],
    createdAt: DateTime.parse(json['createdAt'] as String),
    status: InterviewStatus.values.byName(json['status'] as String),
  );
}
