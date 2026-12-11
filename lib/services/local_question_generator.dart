import 'dart:math';

import '../models/interview.dart';
import '../models/interview_settings.dart';
import '../models/question.dart';
import 'question_bank.dart';
import 'question_generator.dart';

/// Builds interviews on the device, from fixed rules and [QuestionBank].
///
/// No text leaves the phone and no API key is needed. The same ad and settings
/// always give the same questions, which keeps the behavior testable.
class LocalQuestionGenerator implements QuestionGenerator {
  LocalQuestionGenerator({this.delay = const Duration(milliseconds: 700)});

  /// Short pause so the "building the interview" state is visible, as it will
  /// be with a real model. Tests pass [Duration.zero].
  final Duration delay;

  static const int maxRequirements = 5;
  static const int maxTitleLength = 60;

  /// At least this many job-ad signals (hint words + matched skills) are
  /// needed to treat the text as a job ad.
  static const int minJobSignals = 2;

  @override
  Future<GenerationResult> generate(
    InterviewSettings settings, {
    bool forceGeneral = false,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);

    final text = settings.jobAdText.trim();
    final language = settings.language;
    final found = forceGeneral ? const <_Found>[] : _findRequirements(text);

    if (!forceGeneral && _jobSignals(text) + found.length < minJobSignals) {
      return const GenerationResult.noJobDetected();
    }

    final type = forceGeneral ? InterviewType.general : settings.type;
    final title = forceGeneral ? null : extractJobTitle(text);
    final questionTexts = _buildQuestions(
      type: type,
      count: settings.questionCount,
      language: language,
      found: found,
      seed: text.hashCode,
    );
    final titleInQuestions = _titleForQuestions(title, language);

    return GenerationResult.success(
      Interview(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        jobTitle:
            title ??
            (forceGeneral
                ? (language == InterviewLanguage.he
                      ? 'ראיון כללי'
                      : 'General interview')
                : (language == InterviewLanguage.he
                      ? 'משרה ללא שם'
                      : 'Untitled role')),
        jobAdText: text,
        type: type,
        language: language,
        requirements: [for (final f in found) f.label(language)],
        questions: [
          for (final (i, q) in questionTexts.indexed)
            Question(
              order: i + 1,
              text: q.text.replaceAll(
                QuestionBank.titlePlaceholder,
                titleInQuestions,
              ),
              category: q.category,
            ),
        ],
        createdAt: DateTime.now(),
      ),
    );
  }

  /// The first meaningful line of the ad, without "דרוש/ה" / "Hiring:" and
  /// cut to [maxTitleLength] characters. Null when nothing usable is found.
  static String? extractJobTitle(String text) {
    final firstLine = text
        .split('\n')
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    var title = firstLine
        .replaceFirst(
          RegExp(
            r'^(דרוש(ה|ים|ות)?(/ה|/ות)?|we are hiring|we.re hiring|hiring|job title|position)\s*[:\-–]?\s*',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'[.!:]+$'), '')
        .trim();
    if (title.isEmpty) return null;
    if (title.length > maxTitleLength) {
      final cut = title.substring(0, maxTitleLength);
      final lastSpace = cut.lastIndexOf(' ');
      title = '${lastSpace > 20 ? cut.substring(0, lastSpace) : cut}…';
    }
    return title;
  }

  static String _titleForQuestions(String? title, InterviewLanguage language) {
    if (language == InterviewLanguage.he) return title ?? 'הזה';
    return title == null ? 'this role' : 'the $title role';
  }

  /// Counts the distinct job-ad hint words in [text].
  static int _jobSignals(String text) {
    final lower = text.toLowerCase();
    return QuestionBank.jobAdHints.where((h) => _indexOf(lower, h) >= 0).length;
  }

  /// Requirements in the order they appear in the ad, at most [maxRequirements].
  List<_Found> _findRequirements(String text) {
    final lower = text.toLowerCase();
    final found = <_Found>[];

    final years = RegExp(
      r'(\d{1,2})\s*\+?\s*(?:שנות|שנים של|שנים)\s*ניסיון|(\d{1,2})\s*\+?\s*years',
      caseSensitive: false,
    ).firstMatch(text);
    if (years != null) {
      final n = int.parse(years.group(1) ?? years.group(2)!);
      found.add(_Found.years(n, years.start));
    }

    for (final skill in QuestionBank.skills) {
      final positions = [for (final k in skill.keywords) _indexOf(lower, k)]
          .where((i) => i >= 0);
      if (positions.isNotEmpty) {
        found.add(_Found.skill(skill, positions.reduce(min)));
      }
    }

    found.sort((a, b) => a.position.compareTo(b.position));
    return found.take(maxRequirements).toList();
  }

  /// Index of [keyword] in [lowerText], or -1. Latin keywords must stand as
  /// whole words ("java" does not match "javascript"); Hebrew keywords may
  /// carry a prefix letter, so they match anywhere.
  static int _indexOf(String lowerText, String keyword) {
    final isLatin = RegExp(r'^[a-z0-9 .#+/\-]+$').hasMatch(keyword);
    if (!isLatin) return lowerText.indexOf(keyword);
    final match = RegExp(
      '(?<![a-z0-9+#])${RegExp.escape(keyword)}(?![a-z0-9+#])',
    ).firstMatch(lowerText);
    return match?.start ?? -1;
  }

  List<_Draft> _buildQuestions({
    required InterviewType type,
    required int count,
    required InterviewLanguage language,
    required List<_Found> found,
    required int seed,
  }) {
    final random = Random(seed);
    final intro = _Draft(
      QuestionBank.introQuestion(language),
      QuestionCategory.general,
    );
    final general = [
      for (final q in QuestionBank.general(language))
        _Draft(q, QuestionCategory.general),
    ]..shuffle(random);
    final professional = [
      for (final f in found)
        _Draft(f.question(language), QuestionCategory.professional),
      ...[
        for (final q in QuestionBank.professional(language))
          _Draft(q, QuestionCategory.professional),
      ]..shuffle(random),
    ];

    final result = <_Draft>[];
    switch (type) {
      case InterviewType.general:
        result
          ..add(intro)
          ..addAll(general);
      case InterviewType.professional:
        result.addAll(professional);
      case InterviewType.mixed:
        result.add(intro);
        // Alternate professional and general questions after the intro.
        for (var i = 0; i < max(professional.length, general.length); i++) {
          if (i < professional.length) result.add(professional[i]);
          if (i < general.length) result.add(general[i]);
        }
    }
    // Too few questions of the chosen kind (e.g. a professional interview with
    // no skills found): top up from the other pool so there are always [count].
    for (final draft in [...general, ...professional]) {
      if (result.length >= count) break;
      if (!result.contains(draft)) result.add(draft);
    }
    return result.take(count).toList();
  }
}

/// A question before the job title is filled in.
class _Draft {
  const _Draft(this.text, this.category);
  final String text;
  final QuestionCategory category;
}

/// A requirement found in the ad, with where it first appears.
class _Found {
  _Found.skill(Skill this.skill, this.position) : years = null;
  _Found.years(int this.years, this.position) : skill = null;

  final Skill? skill;
  final int? years;
  final int position;

  String label(InterviewLanguage language) =>
      skill?.label(language) ?? QuestionBank.yearsLabel(years!, language);

  String question(InterviewLanguage language) =>
      skill?.question(language) ?? QuestionBank.yearsQuestion(language);
}
