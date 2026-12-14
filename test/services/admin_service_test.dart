import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/models/question.dart';
import 'package:pocket_interview/services/admin_service.dart';
import 'package:pocket_interview/services/local_question_generator.dart';
import 'package:pocket_interview/services/question_generator.dart';

List<Question> _questions(List<QuestionCategory> categories) => [
  for (final (i, c) in categories.indexed)
    Question(order: i + 1, text: 'Built question number ${i + 1}', category: c),
];

BankQuestion _bank(
  String id, {
  QuestionCategory category = QuestionCategory.general,
  bool active = true,
  InterviewLanguage language = InterviewLanguage.he,
}) => BankQuestion(
  id: id,
  text: 'שאלה מהמאגר מספר $id',
  language: language,
  category: category,
  active: active,
);

const _g = QuestionCategory.general;
const _p = QuestionCategory.professional;
const _cv = QuestionCategory.cv;

class _FailingBank extends InMemoryAdminRepository {
  @override
  Future<List<BankQuestion>> activeQuestions(InterviewLanguage language) =>
      Future.error(Exception('SocketException: Failed host lookup'));
}

void main() {
  group('BankQuestionMixer (F8-5)', () {
    test('a general interview gets up to two bank questions', () {
      final mixed = BankQuestionMixer.mix(
        _questions([_g, _g, _g, _g, _g]),
        [_bank('1'), _bank('2'), _bank('3')],
        InterviewType.general,
        seed: 1,
      );
      expect(mixed.where((q) => q.text.contains('מהמאגר')), hasLength(2));
      expect(mixed, hasLength(5));
      expect([for (final q in mixed) q.order], [1, 2, 3, 4, 5]);
    });

    test('a mixed interview gets one, never in place of the first', () {
      final mixed = BankQuestionMixer.mix(
        _questions([_g, _p, _g]),
        [_bank('1'), _bank('2')],
        InterviewType.mixed,
        seed: 1,
      );
      expect(mixed.where((q) => q.text.contains('מהמאגר')), hasLength(1));
      expect(mixed.first.text, 'Built question number 1');
    });

    test('replaces only a question of the same category, never a CV one', () {
      final mixed = BankQuestionMixer.mix(
        _questions([_p, _cv, _p]),
        [_bank('1')], // general only
        InterviewType.professional,
      );
      expect(mixed.where((q) => q.text.contains('מהמאגר')), isEmpty);

      final withProfessional = BankQuestionMixer.mix(
        _questions([_p, _cv, _cv]),
        [_bank('1', category: _p)],
        InterviewType.professional,
      );
      expect(
        withProfessional.where((q) => q.text.contains('מהמאגר')),
        isEmpty,
        reason: 'only CV questions after the first',
      );
    });

    test('ignores switched-off questions and ones already present', () {
      final questions = _questions([_g, _g, _g]);
      final mixed = BankQuestionMixer.mix(questions, [
        _bank('1', active: false),
        BankQuestion(
          id: '2',
          text: 'Built question number 3',
          language: InterviewLanguage.he,
        ),
      ], InterviewType.general);
      expect(identical(mixed, questions), isTrue);
    });
  });

  group('BankQuestionGenerator', () {
    final settings = InterviewSettings(
      jobAdText:
          'דרוש/ה מפתח/ת Flutter\nדרישות: ניסיון ב-Flutter ו-Dart, עבודת צוות',
      type: InterviewType.general,
      questionCount: 5,
      language: InterviewLanguage.he,
    );

    test('adds the active questions of the interview language', () async {
      final bank = InMemoryAdminRepository(
        questions: [
          _bank('1'),
          _bank('2', language: InterviewLanguage.en),
        ],
      );
      final result = await BankQuestionGenerator(
        LocalQuestionGenerator(delay: Duration.zero),
        bank,
      ).generate(settings);
      final texts = [for (final q in result.interview!.questions) q.text];
      expect(texts, contains('שאלה מהמאגר מספר 1'));
      expect(texts, isNot(contains('שאלה מהמאגר מספר 2')));
    });

    test('keeps the interview when the bank cannot be loaded', () async {
      final result = await BankQuestionGenerator(
        LocalQuestionGenerator(delay: Duration.zero),
        _FailingBank(),
      ).generate(settings);
      expect(result.interview!.questions, hasLength(5));
      expect(result.usedBackup, isFalse);
    });

    test('passes "no job found" through unchanged', () async {
      final result =
          await BankQuestionGenerator(
            LocalQuestionGenerator(delay: Duration.zero),
            InMemoryAdminRepository(questions: [_bank('1')]),
          ).generate(
            InterviewSettings(
              jobAdText: 'מתכון לעוגת שוקולד עם קצפת',
              type: InterviewType.mixed,
              questionCount: 5,
              language: InterviewLanguage.he,
            ),
          );
      expect(result, isA<GenerationResult>());
      expect(result.jobDetected, isFalse);
    });
  });

  test('BankQuestion.validate explains what is wrong', () {
    expect(BankQuestion.validate('קצר'), contains('קצרה מדי'));
    expect(BankQuestion.validate('א' * 301), contains('ארוכה מדי'));
    expect(BankQuestion.validate('ספרו על פרויקט שאתם גאים בו.'), isNull);
  });

  test('ManagerStats reads the server totals, missing ones as 0', () {
    final stats = ManagerStats.fromJson({'users': 12, 'interviews': 30});
    expect(stats.users, 12);
    expect(stats.interviews, 30);
    expect(stats.cvProfiles, 0);
  });

  test('a notice is shown only when switched on and not empty', () {
    expect(const AppNotice(message: 'תחזוקה', active: true).isVisible, isTrue);
    expect(const AppNotice(message: 'תחזוקה').isVisible, isFalse);
    expect(const AppNotice(message: '  ', active: true).isVisible, isFalse);
  });

  test('a non-manager cannot change anything in memory either', () {
    final repo = InMemoryAdminRepository();
    expect(
      () => repo.addQuestion(
        text: 'שאלה חדשה לגמרי במאגר',
        language: InterviewLanguage.he,
        category: _g,
      ),
      throwsStateError,
    );
  });
}
