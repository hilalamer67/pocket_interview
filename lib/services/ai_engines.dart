import 'package:flutter/foundation.dart';

import '../models/answer_feedback.dart';
import '../models/interview.dart';
import '../models/interview_settings.dart';
import '../models/question.dart';
import 'ai_client.dart';
import 'answer_analyzer.dart';
import 'error_messages.dart';
import 'local_answer_analyzer.dart';
import 'local_question_generator.dart';
import 'question_generator.dart';

/// Builds questions with Gemini on the server (feature 7). When the server
/// cannot answer, the on-device generator takes over, so the user can
/// always practice (NFR-10, NFR-12).
class AiQuestionGenerator implements QuestionGenerator {
  AiQuestionGenerator(this._client, {QuestionGenerator? fallback})
    : fallback = fallback ?? LocalQuestionGenerator();

  final AiClient _client;
  final QuestionGenerator fallback;

  @override
  Future<GenerationResult> generate(
    InterviewSettings settings, {
    bool forceGeneral = false,
  }) async {
    try {
      final reply = await _client.call({
        'action': 'generate',
        'jobAdText': settings.jobAdText.trim(),
        'type': settings.type.name,
        'language': settings.language.name,
        'questionCount': settings.questionCount,
        'forceGeneral': forceGeneral,
        if (settings.cv != null && !forceGeneral) 'cv': settings.cv!.toAiJson(),
      });
      return parse(reply, settings, forceGeneral: forceGeneral);
    } catch (error) {
      debugPrint('AI questions unavailable, using the device: $error');
      final backup = await fallback.generate(
        settings,
        forceGeneral: forceGeneral,
      );
      final interview = backup.interview;
      return interview == null
          ? backup
          : GenerationResult.success(
              interview,
              backupCause: errorCause(error).cause,
            );
    }
  }

  /// Turns the server's JSON into an [Interview]. Throws on a bad shape.
  @visibleForTesting
  static GenerationResult parse(
    Map<String, dynamic> reply,
    InterviewSettings settings, {
    bool forceGeneral = false,
  }) {
    if (reply['jobDetected'] == false) {
      return const GenerationResult.noJobDetected();
    }
    final language = settings.language;
    final rawQuestions = reply['questions'] as List;
    final questions = <Question>[
      for (final q in rawQuestions.cast<Map<String, dynamic>>())
        if ((q['text'] as String).trim().isNotEmpty)
          Question(
            order: 0,
            text: (q['text'] as String).trim(),
            category:
                QuestionCategory.values.asNameMap()[q['category']] ??
                QuestionCategory.general,
          ),
    ];
    if (questions.length < InterviewSettings.minQuestions) {
      throw const AiUnavailableException('too few questions');
    }
    final title = (reply['jobTitle'] as String? ?? '').trim();
    return GenerationResult.success(
      Interview(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        jobTitle: title.isNotEmpty
            ? title
            : (language == InterviewLanguage.he
                  ? 'משרה ללא שם'
                  : 'Untitled role'),
        jobAdText: settings.jobAdText.trim(),
        type: forceGeneral
            ? InterviewType.general
            : InterviewType.values.asNameMap()[reply['type']] ?? settings.type,
        language: language,
        requirements: [
          for (final r in (reply['requirements'] as List? ?? const []))
            if (r is String && r.trim().isNotEmpty) r.trim(),
        ].take(5).toList(),
        questions: [
          for (final (i, q) in questions.take(settings.questionCount).indexed)
            Question(order: i + 1, text: q.text, category: q.category),
        ],
        createdAt: DateTime.now(),
      ),
    );
  }
}

/// Analyzes answers with Gemini on the server (feature 7), falling back to
/// the on-device rules when the server cannot answer.
class AiAnswerAnalyzer implements AnswerAnalyzer {
  AiAnswerAnalyzer(this._client, {AnswerAnalyzer? fallback})
    : fallback = fallback ?? LocalAnswerAnalyzer();

  final AiClient _client;
  final AnswerAnalyzer fallback;

  @override
  Future<AnswerFeedback> analyze({
    required Interview interview,
    required Question question,
    required String answer,
  }) async {
    final wordCount = AnswerAnalyzer.countWords(answer);
    if (wordCount < AnswerAnalyzer.minWords) {
      throw AnswerTooShortException(wordCount);
    }
    try {
      final reply = await _client.call({
        'action': 'analyze',
        'language': interview.language.name,
        'jobTitle': interview.jobTitle,
        'requirements': interview.requirements,
        'question': question.text,
        'answer': answer.trim(),
      });
      return parse(reply);
    } catch (error) {
      debugPrint('AI feedback unavailable, using the device: $error');
      final backup = await fallback.analyze(
        interview: interview,
        question: question,
        answer: answer,
      );
      return backup.withBackupCause(errorCause(error).cause);
    }
  }

  /// NFR-10: checks the shape before anything is shown. Throws when bad.
  @visibleForTesting
  static AnswerFeedback parse(Map<String, dynamic> reply) {
    int score(String key) => (reply[key] as num).round();
    List<String> two(String key) {
      final list = [
        for (final s in reply[key] as List)
          if (s is String && s.trim().isNotEmpty) s.trim(),
      ];
      if (list.length < 2) throw AiUnavailableException('$key: too few');
      return list.take(2).toList();
    }

    final improved = (reply['improvedAnswer'] as String).trim();
    if (improved.isEmpty) throw const AiUnavailableException('no answer');
    return AnswerFeedback(
      contentScore: score('contentScore'),
      structureScore: score('structureScore'),
      clarityScore: score('clarityScore'),
      languageScore: score('languageScore'),
      strengths: two('strengths'),
      improvements: two('improvements'),
      improvedAnswer: improved,
    );
  }
}

/// The engines the screens use: the AI on the server when the user is
/// signed in, otherwise (and in tests) the on-device rules.
abstract final class AiEngines {
  static QuestionGenerator questionGenerator() => SupabaseAiClient.isAvailable
      ? AiQuestionGenerator(SupabaseAiClient())
      : LocalQuestionGenerator();

  static AnswerAnalyzer answerAnalyzer() => SupabaseAiClient.isAvailable
      ? AiAnswerAnalyzer(SupabaseAiClient())
      : LocalAnswerAnalyzer();
}
