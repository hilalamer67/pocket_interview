import '../models/answer_feedback.dart';
import '../models/interview.dart';
import '../models/question.dart';
import 'answer_analyzer.dart';
import 'feedback_texts.dart';

/// Scores answers on the device with fixed rules that mimic what an
/// interviewer listens for (see docs/features/F2-answer-feedback.md, section 4).
///
/// Nothing leaves the phone; the same answer always gets the same feedback.
class LocalAnswerAnalyzer implements AnswerAnalyzer {
  LocalAnswerAnalyzer({this.delay = const Duration(milliseconds: 900)});

  /// Short pause so the "analyzing" state is visible, as it will be with a
  /// real model. Tests pass [Duration.zero].
  final Duration delay;

  @override
  Future<AnswerFeedback> analyze({
    required Interview interview,
    required Question question,
    required String answer,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final wordCount = AnswerAnalyzer.countWords(answer);
    if (wordCount < AnswerAnalyzer.minWords) {
      throw AnswerTooShortException(wordCount);
    }
    return _Analysis(
      texts: FeedbackTexts.of(interview.language),
      question: question,
      requirements: interview.requirements,
      answer: answer.trim(),
    ).build();
  }
}

/// One analysis run. Holds the measurements, then turns them into feedback.
class _Analysis {
  _Analysis({
    required this.texts,
    required this.question,
    required this.requirements,
    required this.answer,
  }) : lower = answer.toLowerCase() {
    words = _words(lower);
    sentences = _sentences(answer);
    _measure();
  }

  final FeedbackTexts texts;
  final Question question;
  final List<String> requirements;
  final String answer;
  final String lower;

  late final List<String> words;
  late final List<String> sentences;

  // Measurements.
  late final Set<String> overlap;
  late final bool offTopic;
  late final bool hasExample;
  late final List<StarPart> starFound;
  late final double avgSentenceLength;
  late final int longestSentence;
  late final bool hasConnectors;
  late final List<String> fillersFound;
  late final int fillerCount;
  late final String? repeatedWord;

  // Scores.
  late final int content;
  late final int structure;
  late final int clarity;
  late final int language;

  /// Below this many words an answer is "short" (see [_measure]).
  static const int shortAnswerWords = 20;

  static final _nonWord = RegExp(r"[^\p{L}\p{N}+#'\s]", unicode: true);
  static final _hebrew = RegExp('[א-ת]');
  static const _hebrewPrefixes = 'ובלהמשכ';

  static List<String> _words(String lowerText) => lowerText
      .replaceAll(_nonWord, ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();

  static List<String> _sentences(String text) => text
      .split(RegExp(r'[.!?\n]+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  /// Hebrew words may carry a one-letter prefix (ו, ב, ל…): strip it so
  /// "בפרויקט" and "פרויקט" match.
  static String _stem(String word) {
    if (word.length > 3 &&
        _hebrew.hasMatch(word[0]) &&
        _hebrewPrefixes.contains(word[0])) {
      return word.substring(1);
    }
    return word;
  }

  Set<String> _keywords(String text) => {
    for (final w in _words(text.toLowerCase()))
      if (w.length >= 3 && !texts.stopwords.contains(w)) ...{w, _stem(w)},
  };

  /// Latin phrases match as whole words; Hebrew phrases anywhere.
  static bool _containsPhrase(String lowerText, String phrase) {
    if (_hebrew.hasMatch(phrase)) return lowerText.contains(phrase);
    return RegExp('(?<![a-z0-9])${RegExp.escape(phrase)}(?![a-z0-9])')
        .hasMatch(lowerText);
  }

  int _countFiller(String filler) {
    if (filler.contains(' ')) {
      return RegExp('(?<![a-z0-9])${RegExp.escape(filler)}(?![a-z0-9])')
          .allMatches(lower)
          .length;
    }
    return words.where((w) => w == filler).length;
  }

  void _measure() {
    final answerKeys = {
      for (final w in words) ...{w, _stem(w)},
    };
    final questionKeys = _keywords(question.text);
    final requirementKeys = _keywords(requirements.join(' '));
    overlap = answerKeys.intersection({...questionKeys, ...requirementKeys});
    offTopic =
        question.category == QuestionCategory.professional && overlap.isEmpty;
    hasExample =
        RegExp(r'\d').hasMatch(answer) ||
        texts.exampleMarkers.any((m) => _containsPhrase(lower, m));

    starFound = [
      for (final part in StarPart.values)
        if (texts.starMarkers[part]!.any((m) => _containsPhrase(lower, m)))
          part,
    ];

    final lengths = [for (final s in sentences) _words(s).length];
    avgSentenceLength = words.length / sentences.length;
    longestSentence = lengths.reduce((a, b) => a > b ? a : b);
    hasConnectors = texts.connectors.any((c) => _containsPhrase(lower, c));

    final counts = {
      for (final f in texts.fillers)
        if (_countFiller(f) case final n when n > 0) f: n,
    };
    fillersFound = counts.keys.take(3).toList();
    fillerCount = counts.values.fold(0, (a, b) => a + b);

    final frequency = <String, int>{};
    for (final w in words) {
      if (w.length < 3 || texts.stopwords.contains(w)) continue;
      if (overlap.contains(w)) continue; // repeating a job term is fine
      frequency[w] = (frequency[w] ?? 0) + 1;
    }
    final repeated = frequency.entries.where((e) => e.value >= 4).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    repeatedWord = repeated.isEmpty ? null : repeated.first.key;

    content = _contentScore();
    structure = _structureScore();
    // A very short answer gives little evidence of clear, clean speech,
    // so it cannot get top marks there.
    final isShort = words.length < shortAnswerWords;
    clarity = isShort ? _clarityScore().clamp(1, 7) : _clarityScore();
    language = isShort ? _languageScore().clamp(1, 8) : _languageScore();
  }

  int _contentScore() {
    final n = overlap.length;
    var relevance = n == 0 ? 0 : (n == 1 ? 2 : (n <= 3 ? 3 : 4));
    if (question.category == QuestionCategory.general && relevance < 2) {
      relevance =
          2; // "tell me about yourself" shares few words with any answer
    }
    final count = words.length;
    final lengthPoints = count < 20
        ? 1
        : (count < 40 ? 2 : (count <= 220 ? 3 : 2));
    final score = 1 + relevance + (hasExample ? 2 : 0) + lengthPoints;
    return offTopic ? score.clamp(1, 3) : score;
  }

  int _structureScore() =>
      2 + 2 * starFound.length - (sentences.length < 2 ? 1 : 0);

  int _clarityScore() {
    var score = avgSentenceLength < 6
        ? 6
        : avgSentenceLength <= 22
        ? 9
        : avgSentenceLength <= 30
        ? 7
        : 5;
    if (longestSentence > 45) score -= 2;
    if (hasConnectors) score += 1;
    return score;
  }

  int _languageScore() =>
      10 - (fillerCount * 1.5).round() - (repeatedWord != null ? 1 : 0);

  AnswerFeedback build() {
    final feedback = AnswerFeedback(
      contentScore: content,
      structureScore: structure,
      clarityScore: clarity,
      languageScore: language,
      strengths: const [],
      improvements: const [],
      improvedAnswer: '',
    );

    // Highest two scores become strengths, lowest two become improvements.
    // Ties keep the order content, structure, clarity, language.
    final ranked = [
      (_Criterion.content, feedback.contentScore),
      (_Criterion.structure, feedback.structureScore),
      (_Criterion.clarity, feedback.clarityScore),
      (_Criterion.language, feedback.languageScore),
    ];
    final byScore = [...ranked]..sort((a, b) => b.$2.compareTo(a.$2));
    final strengths = [for (final c in byScore.take(2)) _strength(c.$1, c.$2)];
    final improvements = [
      for (final c in byScore.reversed.take(2)) _improvement(c.$1),
    ];
    // An off-topic answer always leads with that improvement.
    if (offTopic) {
      improvements
        ..remove(texts.offTopic())
        ..insert(0, texts.offTopic());
      if (improvements.length > 2) improvements.removeLast();
    }

    return AnswerFeedback(
      contentScore: content,
      structureScore: structure,
      clarityScore: clarity,
      languageScore: language,
      strengths: strengths,
      improvements: improvements,
      improvedAnswer: _improvedAnswer(),
    );
  }

  /// The first requirement from the ad that the answer does not mention.
  String? _unusedRequirement() {
    final answerKeys = {
      for (final w in words) ...{w, _stem(w)},
    };
    for (final requirement in requirements) {
      // "At least 2 years of experience" is not a term to drop into an answer.
      if (RegExp(r'\d').hasMatch(requirement)) continue;
      if (_keywords(requirement).intersection(answerKeys).isEmpty) {
        return requirement;
      }
    }
    return null;
  }

  String _strength(_Criterion criterion, int score) {
    final strong = score >= 6;
    switch (criterion) {
      case _Criterion.content:
        if (!strong) return texts.contentWeak();
        if (hasExample) return texts.contentWithExample();
        return texts.contentRelevant(
          overlap.isEmpty ? words.first : overlap.first,
        );
      case _Criterion.structure:
        return strong && starFound.isNotEmpty
            ? texts.structureStrong(starFound)
            : texts.structureWeak();
      case _Criterion.clarity:
        return strong ? texts.clarityStrong() : texts.clarityWeak();
      case _Criterion.language:
        if (!strong) return texts.languageWeak();
        return fillerCount == 0
            ? texts.languageClean()
            : texts.languageFewFillers();
    }
  }

  String _improvement(_Criterion criterion) {
    switch (criterion) {
      case _Criterion.content:
        if (offTopic) return texts.offTopic();
        if (!hasExample) return texts.noExample();
        if (words.length < 40) return texts.tooShort();
        if (words.length > 220) return texts.tooLong();
        final unused = _unusedRequirement();
        if (unused != null && unused == requirements.first) {
          return texts.linkRequirement(unused);
        }
        return texts.closeWithJobLink();
      case _Criterion.structure:
        final missing = [
          for (final p in StarPart.values)
            if (!starFound.contains(p)) p,
        ];
        if (missing.isNotEmpty) return texts.missingStarParts(missing);
        if (!RegExp(r'\d').hasMatch(answer)) return texts.measurableResult();
        return texts.moreOnActions();
      case _Criterion.clarity:
        if (avgSentenceLength > 22 || longestSentence > 45) {
          return texts.longSentences();
        }
        if (avgSentenceLength < 6) return texts.choppySentences();
        if (!hasConnectors) return texts.useConnectors();
        return texts.openWithSummary();
      case _Criterion.language:
        if (fillersFound.isNotEmpty) return texts.removeFillers(fillersFound);
        if (repeatedWord != null) return texts.avoidRepeating(repeatedWord!);
        final unused = _unusedRequirement();
        return unused != null ? texts.useJobTerms(unused) : texts.readAloud();
    }
  }

  /// A sample answer made from the user's own sentences, reordered into STAR
  /// (or present / past / future for the intro question). Missing parts get
  /// a bracketed hint.
  String _improvedAnswer() {
    final clean = [for (final s in sentences) _withoutFillers(s)]
      ..removeWhere((s) => s.isEmpty);

    if (question.text.toLowerCase().startsWith(texts.introPrefix)) {
      final parts = [
        clean.isNotEmpty ? clean.first : null,
        clean.length > 2
            ? clean.sublist(1, clean.length - 1).join(' ')
            : (clean.length == 2 ? clean[1] : null),
        clean.length > 2 ? clean.last : null,
      ];
      return [
        for (var i = 0; i < 3; i++)
          '${texts.introLabels[i]}: ${parts[i] ?? texts.introPlaceholders[i]}',
      ].join('\n\n');
    }

    final byPart = {for (final p in StarPart.values) p: <String>[]};
    for (final sentence in clean) {
      final lowerSentence = sentence.toLowerCase();
      // Result first ("in the end we managed…" also has action words); a
      // scene-setting sentence is the Situation while none is placed yet.
      final part =
          [
            StarPart.result,
            if (byPart[StarPart.situation]!.isEmpty) StarPart.situation,
            StarPart.task,
            StarPart.action,
            StarPart.situation,
          ].firstWhere(
            (p) => texts.starMarkers[p]!.any(
              (m) => _containsPhrase(lowerSentence, m),
            ),
            orElse: () => byPart[StarPart.situation]!.isEmpty
                ? StarPart.situation
                : StarPart.action,
          );
      byPart[part]!.add(sentence);
    }
    return [
      for (final p in StarPart.values)
        '${texts.starLabels[p]}: ${byPart[p]!.isEmpty ? texts.starPlaceholders[p] : byPart[p]!.join(' ')}',
    ].join('\n\n');
  }

  /// Removes filler words and tidies spaces; ends the sentence with a period.
  String _withoutFillers(String sentence) {
    var result = sentence;
    for (final filler in texts.fillers) {
      result = result.replaceAll(
        RegExp(
          '(?<=^|[\\s,])${RegExp.escape(filler)}(?=\$|[\\s,])',
          caseSensitive: false,
        ),
        '',
      );
    }
    result = result
        .replaceAll(RegExp(r'\s*,\s*,'), ',')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[\s,]+|[\s,]+$'), '')
        .trim();
    if (result.isEmpty) return result;
    return RegExp(r'[.!?]$').hasMatch(result) ? result : '$result.';
  }
}

enum _Criterion { content, structure, clarity, language }
