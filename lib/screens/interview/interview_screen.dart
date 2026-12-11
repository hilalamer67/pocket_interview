import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../models/answer.dart';
import '../../models/interview.dart';
import '../../models/interview_result.dart';
import '../../models/interview_session.dart';
import '../../models/question.dart';
import '../../services/answer_analyzer.dart';
import '../../services/local_answer_analyzer.dart';
import '../../state/app_scope.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';
import '../../widgets/screen_placeholder.dart';
import '../feedback/feedback_screen.dart';
import '../summary/summary_screen.dart';

/// S4 – the interview.
///
/// Receives the [Interview] built on S3 as the route's arguments (feature 1)
/// and lets the user answer by typing, skip, and get feedback on S5
/// (feature 2: FR-7, FR-8, FR-17).
class InterviewScreen extends StatefulWidget {
  const InterviewScreen({super.key, this.analyzer});

  /// Injected in tests; the app uses [LocalAnswerAnalyzer].
  final AnswerAnalyzer? analyzer;

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  static const int maxAnswerLength = 3000;

  final _answerController = TextEditingController();
  late final AnswerAnalyzer _analyzer =
      widget.analyzer ?? LocalAnswerAnalyzer();

  /// Created once, from the route's arguments. Null if S4 opened without one.
  InterviewSession? _session;
  bool _sessionLoaded = false;

  /// Locks "שלח לניתוח" after the first tap (F2-2).
  bool _isAnalyzing = false;

  /// Set while the finished interview is saved, so it is saved once.
  bool _isFinishing = false;

  @override
  void initState() {
    super.initState();
    _answerController.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sessionLoaded) return;
    _sessionLoaded = true;
    final interview = ModalRoute.of(context)?.settings.arguments as Interview?;
    if (interview != null) _session = InterviewSession(interview);
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  int get _wordCount => AnswerAnalyzer.countWords(_answerController.text);

  bool get _canSubmit => !_isAnalyzing && _wordCount >= AnswerAnalyzer.minWords;

  String? get _wordsHint {
    final missing = AnswerAnalyzer.minWords - _wordCount;
    if (missing <= 0) return null;
    return 'כתבו לפחות ${AnswerAnalyzer.minWords} מילים (חסרות $missing)';
  }

  Future<void> _submit() async {
    final session = _session!;
    if (!_canSubmit) return;
    setState(() => _isAnalyzing = true);
    final question = session.current;
    try {
      final feedback = await _analyzer.analyze(
        interview: session.interview,
        question: question,
        answer: _answerController.text,
      );
      if (!mounted) return;
      final previous = session.latestFor(question.order);
      final answer = Answer(
        questionOrder: question.order,
        text: _answerController.text.trim(),
        attemptNo: session.nextAttemptNo,
        createdAt: DateTime.now(),
        feedback: feedback,
      );
      session.addAnswer(answer);
      setState(() => _isAnalyzing = false);

      final action = await Navigator.pushNamed<FeedbackAction>(
        context,
        AppRoutes.feedback,
        arguments: FeedbackArgs(
          question: question,
          answer: answer,
          language: session.interview.language,
          isLastQuestion: session.isLast,
          previousAverage: previous?.feedback.average,
        ),
      );
      if (!mounted) return;
      if (action == FeedbackAction.next) {
        _goToNextQuestion();
      } else {
        // "ענה שוב", or Back from S5: same question, empty field (F2-8).
        _answerController.clear();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('הניתוח לא הצליח. נסו שוב.')),
        );
    }
  }

  /// F2-7: skipped questions are left out of the overall score.
  void _skip() {
    _session!.skipCurrent();
    _goToNextQuestion();
  }

  void _goToNextQuestion() {
    final session = _session!;
    if (session.isLast) {
      _finish();
      return;
    }
    setState(() {
      session.moveNext();
      _answerController.clear();
    });
  }

  /// F2-9, F3-4: saves the interview (if anything was answered) and
  /// replaces S4 with the summary.
  Future<void> _finish() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    final result = InterviewResult.fromSession(_session!);
    var saveFailed = false;
    if (result.hasAnswers) {
      try {
        await AppScope.readHistory(context).save(result);
      } catch (_) {
        saveFailed = true;
      }
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      AppRoutes.summary,
      arguments: SummaryArgs(result: result, saveFailed: saveFailed),
    );
  }

  /// F2-11: progress is not saved yet, so leaving asks first.
  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('לצאת מהראיון?'),
        content: const Text(
          'הראיון נשמר רק כשמגיעים לסיכום. התשובות עד עכשיו יימחקו.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('להישאר'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('לצאת'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null) return const _MissingInterview();

    final interview = session.interview;
    final hasUnsavedWork =
        session.hasProgress || _answerController.text.trim().isNotEmpty;

    return PopScope(
      canPop: !hasUnsavedWork,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(interview.jobTitle)),
        body: ResponsiveBody(
          bottom: _isAnalyzing
              ? const _AnalyzingIndicator()
              : PrimaryButton(
                  label: 'שלח לניתוח',
                  icon: Icons.send,
                  onPressed: _canSubmit ? _submit : null,
                ),
          children: [
            if (interview.requirements.isNotEmpty) ...[
              _RequirementsCard(requirements: interview.requirements),
              const SizedBox(height: 16),
            ],
            _QuestionCard(
              question: session.current,
              total: session.total,
              textDirection: interview.language.textDirection,
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('answerField'),
              controller: _answerController,
              enabled: !_isAnalyzing,
              minLines: 5,
              maxLines: 12,
              maxLength: maxAnswerLength,
              keyboardType: TextInputType.multiline,
              textDirection: interview.language.textDirection,
              decoration: InputDecoration(
                labelText: 'התשובה שלכם',
                hintText: 'כתבו כאן את התשובה, כמו שהייתם אומרים אותה בראיון…',
                alignLabelWithHint: true,
                helperText: _wordsHint,
                border: const OutlineInputBorder(),
              ),
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                maxLength,
              }) => Text('$_wordCount מילים'),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _isAnalyzing || _isFinishing ? null : _skip,
                icon: const Icon(Icons.skip_next),
                label: const Text('דלג על השאלה'),
              ),
            ),
            const SizedBox(height: 8),
            _AllQuestions(
              session: session,
              textDirection: interview.language.textDirection,
            ),
          ],
        ),
      ),
    );
  }
}

/// Replaces the main button while the answer is analyzed (F2-3).
class _AnalyzingIndicator extends StatelessWidget {
  const _AnalyzingIndicator();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 52,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          SizedBox(width: 12),
          Text('מנתח את התשובה…'),
        ],
      ),
    );
  }
}

class _RequirementsCard extends StatelessWidget {
  const _RequirementsCard({required this.requirements});

  final List<String> requirements;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('דרישות שזוהו במודעה', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final requirement in requirements)
                  Chip(
                    avatar: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(requirement),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.total,
    required this.textDirection,
  });

  final Question question;
  final int total;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'שאלה ${question.order} מתוך $total',
                  style: theme.textTheme.labelLarge,
                ),
                const Spacer(),
                Chip(
                  label: Text(question.category.label),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: question.order / total),
            const SizedBox(height: 16),
            // English questions read left-to-right even in the Hebrew UI (F1-13).
            Text(
              question.text,
              textDirection: textDirection,
              style: theme.textTheme.titleLarge,
            ),
          ],
        ),
      ),
    );
  }
}

/// Every question with its status: current, answered (with score) or skipped.
class _AllQuestions extends StatelessWidget {
  const _AllQuestions({required this.session, required this.textDirection});

  final InterviewSession session;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    final questions = session.interview.questions;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: const Icon(Icons.list_alt),
        title: Text('כל השאלות (${questions.length})'),
        children: [
          for (final question in questions)
            ListTile(
              leading: CircleAvatar(child: Text('${question.order}')),
              title: Text(question.text, textDirection: textDirection),
              subtitle: Text(_status(question)),
              selected: question.order == session.current.order,
            ),
        ],
      ),
    );
  }

  String _status(Question question) {
    if (session.isSkipped(question.order)) return 'דולגה';
    final latest = session.latestFor(question.order);
    if (latest != null) {
      return 'נענתה · ציון ${latest.feedback.average.toStringAsFixed(1)}';
    }
    if (question.order == session.current.order) return 'שאלה נוכחית';
    return question.category.label;
  }
}

/// Shown if S4 is opened without an interview (e.g. a reloaded web page).
class _MissingInterview extends StatelessWidget {
  const _MissingInterview();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ראיון')),
      body: ResponsiveBody(
        bottom: PrimaryButton(
          label: 'לבית',
          icon: Icons.home_outlined,
          onPressed: () => Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.home,
            (route) => false,
          ),
        ),
        children: const [
          ScreenPlaceholder(
            icon: Icons.search_off,
            title: 'לא נמצא ראיון',
            description: 'צרו ראיון חדש ממסך הבית.',
            requirements: [],
          ),
        ],
      ),
    );
  }
}
