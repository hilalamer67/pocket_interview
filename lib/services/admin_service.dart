import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/utils/server_errors.dart';
import '../models/interview_settings.dart';
import '../models/interview.dart';
import '../models/question.dart';
import 'question_generator.dart';

/// A general question that a content manager added (feature 8, F8-4).
class BankQuestion {
  const BankQuestion({
    required this.id,
    required this.text,
    required this.language,
    this.category = QuestionCategory.general,
    this.active = true,
  });

  static const int minLength = 10;
  static const int maxLength = 300;

  final String id;
  final String text;
  final InterviewLanguage language;

  /// General or professional; never [QuestionCategory.cv].
  final QuestionCategory category;

  /// Only active questions reach the interviews (F8-5).
  final bool active;

  BankQuestion copyWith({
    String? text,
    QuestionCategory? category,
    bool? active,
  }) => BankQuestion(
    id: id,
    text: text ?? this.text,
    language: language,
    category: category ?? this.category,
    active: active ?? this.active,
  );

  /// Null when [text] can be saved; otherwise what is wrong with it.
  static String? validate(String text) {
    final length = text.trim().length;
    if (length < minLength) return 'השאלה קצרה מדי (לפחות $minLength תווים).';
    if (length > maxLength) return 'השאלה ארוכה מדי (עד $maxLength תווים).';
    return null;
  }

  factory BankQuestion.fromRow(Map<String, dynamic> row) => BankQuestion(
    id: row['id'] as String,
    text: (row['text'] as String).trim(),
    language: InterviewLanguage.values.byName(row['language'] as String),
    category: row['category'] == 'professional'
        ? QuestionCategory.professional
        : QuestionCategory.general,
    active: row['active'] as bool? ?? true,
  );
}

/// The notice every signed-in user sees on the home screen (F8-6).
class AppNotice {
  const AppNotice({this.message = '', this.active = false});

  static const int maxLength = 300;

  final String message;
  final bool active;

  /// Shown only when switched on and not empty.
  bool get isVisible => active && message.trim().isNotEmpty;
}

/// Usage totals for the manager's dashboard (F8-2). Counts only: the
/// manager never sees a row of any user.
class ManagerStats {
  const ManagerStats({
    required this.users,
    required this.activeUsers7d,
    required this.interviews,
    required this.interviews7d,
    required this.cvProfiles,
    required this.activeQuestions,
  });

  final int users;
  final int activeUsers7d;
  final int interviews;
  final int interviews7d;
  final int cvProfiles;
  final int activeQuestions;

  factory ManagerStats.fromJson(Map<String, dynamic> json) {
    int n(String key) => (json[key] as num?)?.toInt() ?? 0;
    return ManagerStats(
      users: n('users'),
      activeUsers7d: n('activeUsers7d'),
      interviews: n('interviews'),
      interviews7d: n('interviews7d'),
      cvProfiles: n('cvProfiles'),
      activeQuestions: n('activeQuestions'),
    );
  }
}

/// The content manager's data (feature 8). The server decides who is a
/// manager; the app only asks.
abstract interface class AdminRepository {
  /// Whether the signed-in user is a content manager.
  Future<bool> isManager();

  Future<ManagerStats> stats();

  /// Every question, active or not (managers only).
  Future<List<BankQuestion>> allQuestions();

  /// The active questions in [language], for building interviews.
  Future<List<BankQuestion>> activeQuestions(InterviewLanguage language);

  Future<BankQuestion> addQuestion({
    required String text,
    required InterviewLanguage language,
    required QuestionCategory category,
  });

  Future<void> updateQuestion(BankQuestion question);

  Future<void> deleteQuestion(String id);

  Future<AppNotice> notice();

  Future<void> saveNotice(AppNotice notice);
}

/// Supabase tables `question_bank` and `app_notice`, and the functions
/// `is_manager()` and `manager_stats()`. RLS lets only managers change them.
class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository({sb.SupabaseClient? client})
    : _client = client ?? sb.Supabase.instance.client;

  static const String questionsTable = 'question_bank';
  static const String noticeTable = 'app_notice';

  final sb.SupabaseClient _client;

  @override
  Future<bool> isManager() async =>
      await _client.rpc<dynamic>('is_manager').timeout(serverTimeout) == true;

  @override
  Future<ManagerStats> stats() async {
    final reply = await _client
        .rpc<dynamic>('manager_stats')
        .timeout(serverTimeout);
    return ManagerStats.fromJson(Map<String, dynamic>.from(reply as Map));
  }

  @override
  Future<List<BankQuestion>> allQuestions() async {
    final rows = await _client
        .from(questionsTable)
        .select()
        .order('created_at')
        .timeout(serverTimeout);
    return [for (final row in rows) BankQuestion.fromRow(row)];
  }

  @override
  Future<List<BankQuestion>> activeQuestions(InterviewLanguage language) async {
    final rows = await _client
        .from(questionsTable)
        .select()
        .eq('language', language.name)
        .eq('active', true)
        .timeout(serverTimeout);
    return [for (final row in rows) BankQuestion.fromRow(row)];
  }

  @override
  Future<BankQuestion> addQuestion({
    required String text,
    required InterviewLanguage language,
    required QuestionCategory category,
  }) async {
    final row = await _client
        .from(questionsTable)
        .insert({
          'text': text.trim(),
          'language': language.name,
          'category': category.name,
        })
        .select()
        .single()
        .timeout(serverTimeout);
    return BankQuestion.fromRow(row);
  }

  @override
  Future<void> updateQuestion(BankQuestion question) => _client
      .from(questionsTable)
      .update({
        'text': question.text.trim(),
        'category': question.category.name,
        'active': question.active,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', question.id)
      .timeout(serverTimeout);

  @override
  Future<void> deleteQuestion(String id) =>
      _client.from(questionsTable).delete().eq('id', id).timeout(serverTimeout);

  @override
  Future<AppNotice> notice() async {
    final row = await _client
        .from(noticeTable)
        .select('message, active')
        .maybeSingle()
        .timeout(serverTimeout);
    if (row == null) return const AppNotice();
    return AppNotice(
      message: row['message'] as String? ?? '',
      active: row['active'] as bool? ?? false,
    );
  }

  @override
  Future<void> saveNotice(AppNotice notice) => _client
      .from(noticeTable)
      .update({
        'message': notice.message.trim(),
        'active': notice.active,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', 1)
      .timeout(serverTimeout);
}

/// Kept in memory. Used in tests and when the server is not set up.
class InMemoryAdminRepository implements AdminRepository {
  InMemoryAdminRepository({
    this.manager = false,
    List<BankQuestion>? questions,
    this.currentNotice = const AppNotice(),
    this.fixedStats,
  }) : questions = questions ?? [];

  bool manager;
  final List<BankQuestion> questions;
  AppNotice currentNotice;
  final ManagerStats? fixedStats;
  int _nextId = 1;

  void _requireManager() {
    if (!manager) throw StateError('not a manager');
  }

  @override
  Future<bool> isManager() async => manager;

  @override
  Future<ManagerStats> stats() async {
    _requireManager();
    return fixedStats ??
        ManagerStats(
          users: 1,
          activeUsers7d: 0,
          interviews: 0,
          interviews7d: 0,
          cvProfiles: 0,
          activeQuestions: questions.where((q) => q.active).length,
        );
  }

  @override
  Future<List<BankQuestion>> allQuestions() async {
    _requireManager();
    return List.of(questions);
  }

  @override
  Future<List<BankQuestion>> activeQuestions(
    InterviewLanguage language,
  ) async => [
    for (final q in questions)
      if (q.active && q.language == language) q,
  ];

  @override
  Future<BankQuestion> addQuestion({
    required String text,
    required InterviewLanguage language,
    required QuestionCategory category,
  }) async {
    _requireManager();
    final question = BankQuestion(
      id: 'q${_nextId++}',
      text: text.trim(),
      language: language,
      category: category,
    );
    questions.add(question);
    return question;
  }

  @override
  Future<void> updateQuestion(BankQuestion question) async {
    _requireManager();
    final i = questions.indexWhere((q) => q.id == question.id);
    if (i >= 0) questions[i] = question;
  }

  @override
  Future<void> deleteQuestion(String id) async {
    _requireManager();
    questions.removeWhere((q) => q.id == id);
  }

  @override
  Future<AppNotice> notice() async => currentNotice;

  @override
  Future<void> saveNotice(AppNotice notice) async {
    _requireManager();
    currentNotice = notice;
  }
}

/// Puts the managers' active questions into a new interview (F8-5).
///
/// A general interview gets up to two of them, a mixed or professional one
/// up to one, so the questions built for the job ad stay the majority. A
/// bank question replaces a question of the same category, never the first
/// question and never one built from the CV.
abstract final class BankQuestionMixer {
  static int slotsFor(InterviewType type) =>
      type == InterviewType.general ? 2 : 1;

  @visibleForTesting
  static List<Question> mix(
    List<Question> questions,
    List<BankQuestion> bank,
    InterviewType type, {
    int? seed,
  }) {
    final present = {for (final q in questions) q.text.trim()};
    final candidates = [
      for (final b in bank)
        if (b.active && !present.contains(b.text.trim())) b,
    ]..shuffle(seed == null ? null : Random(seed));
    if (candidates.isEmpty || questions.length < 2) return questions;

    final result = List.of(questions);
    var used = 0;
    // Replace from the end, so the opening questions stay as built.
    for (var i = result.length - 1; i >= 1; i--) {
      if (used >= slotsFor(type)) break;
      final current = result[i];
      if (current.category == QuestionCategory.cv) continue;
      final pick = candidates.indexWhere((b) => b.category == current.category);
      if (pick < 0) continue;
      final chosen = candidates.removeAt(pick);
      result[i] = Question(
        order: current.order,
        text: chosen.text,
        category: chosen.category,
      );
      used++;
    }
    return result;
  }
}

/// Adds the managers' questions (F8-5) to interviews built by [inner].
///
/// The bank is optional: if it cannot be loaded, the interview is kept as
/// it was built and nothing is shown to the user.
class BankQuestionGenerator implements QuestionGenerator {
  BankQuestionGenerator(this.inner, this.bank);

  final QuestionGenerator inner;
  final AdminRepository bank;

  @override
  Future<GenerationResult> generate(
    InterviewSettings settings, {
    bool forceGeneral = false,
  }) async {
    final result = await inner.generate(settings, forceGeneral: forceGeneral);
    final interview = result.interview;
    if (interview == null) return result;
    final List<BankQuestion> questions;
    try {
      questions = await bank.activeQuestions(interview.language);
    } catch (error) {
      debugPrint('Question bank not loaded, keeping the interview: $error');
      return result;
    }
    final mixed = BankQuestionMixer.mix(
      interview.questions,
      questions,
      interview.type,
    );
    if (identical(mixed, interview.questions)) return result;
    return GenerationResult.success(
      Interview(
        id: interview.id,
        jobTitle: interview.jobTitle,
        jobAdText: interview.jobAdText,
        type: interview.type,
        language: interview.language,
        requirements: interview.requirements,
        questions: mixed,
        createdAt: interview.createdAt,
        status: interview.status,
      ),
      backupCause: result.backupCause,
    );
  }
}
