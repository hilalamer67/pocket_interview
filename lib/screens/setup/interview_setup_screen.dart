import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../models/interview_settings.dart';
import '../../services/admin_service.dart';
import '../../services/ai_engines.dart';
import '../../services/error_messages.dart';
import '../../services/question_generator.dart';
import '../../state/app_scope.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';

/// S3 – interview setup (feature 1: FR-2, FR-3, FR-4).
///
/// The user pastes a job ad, picks type, number of questions and language,
/// and an interview is built and opened on S4.
class InterviewSetupScreen extends StatefulWidget {
  const InterviewSetupScreen({super.key, this.generator});

  /// Injected in tests; the app uses [LocalQuestionGenerator].
  final QuestionGenerator? generator;

  @override
  State<InterviewSetupScreen> createState() => _InterviewSetupScreenState();
}

class _InterviewSetupScreenState extends State<InterviewSetupScreen> {
  final _adController = TextEditingController();
  late final QuestionGenerator _generator = _withBank(
    widget.generator ?? AiEngines.questionGenerator(),
  );

  /// F8-5: the managers' questions join the interview, when there are any.
  QuestionGenerator _withBank(QuestionGenerator generator) {
    final bank = AppScope.adminOf(context);
    return bank == null ? generator : BankQuestionGenerator(generator, bank);
  }

  InterviewType _type = InterviewType.mixed;
  int _questionCount = InterviewSettings.defaultQuestionCount;
  InterviewLanguage _language = InterviewLanguage.he;

  /// F5-6: also ask about the CV, when there is one.
  bool _useCv = true;

  /// Locks "צור ראיון" after the first tap (PRD section 09: one request only).
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    // Rebuild on every keystroke so the button and the hint stay current.
    _adController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _adController.dispose();
    super.dispose();
  }

  bool get _canCreate =>
      !_isGenerating && InterviewSettings.isValidAdLength(_adController.text);

  /// Explains why the button is disabled, or null when the ad is long enough.
  String? get _lengthHint {
    final missing =
        InterviewSettings.minAdLength - _adController.text.trim().length;
    if (missing <= 0) return null;
    return 'יש להדביק לפחות ${InterviewSettings.minAdLength} תווים (חסרים $missing)';
  }

  Future<void> _pasteFromClipboard() async {
    final String text;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      text = data?.text?.trim() ?? '';
    } catch (_) {
      // The browser can refuse access to the clipboard.
      if (mounted) {
        _showMessage('אין גישה ללוח. הדביקו את המודעה ידנית (Ctrl+V).');
      }
      return;
    }
    if (!mounted) return;
    if (text.isEmpty) {
      _showMessage('אין טקסט בלוח');
      return;
    }
    // maxLength only limits typing, so cut pasted text here as well.
    _adController.text = text.length > InterviewSettings.maxAdLength
        ? text.substring(0, InterviewSettings.maxAdLength)
        : text;
  }

  Future<void> _createInterview({bool forceGeneral = false}) async {
    if (!forceGeneral && !_canCreate) return;
    setState(() => _isGenerating = true);
    final settings = InterviewSettings(
      jobAdText: _adController.text,
      type: _type,
      questionCount: _questionCount,
      language: _language,
      cv: _useCv ? AppScope.cvOf(context)?.cv : null,
    );
    try {
      final result = await _generator.generate(
        settings,
        forceGeneral: forceGeneral,
      );
      if (!mounted) return;
      if (!result.jobDetected) {
        setState(() => _isGenerating = false);
        await _offerGeneralInterview();
        return;
      }
      setState(() => _isGenerating = false);
      if (result.usedBackup) {
        _showMessage(
          'ה-AI לא זמין כרגע (${result.backupCause}), אז השאלות נבנו '
          'במצב בסיסי. אפשר לנסות שוב בעוד כמה דקות.',
        );
      }
      await Navigator.pushNamed(
        context,
        AppRoutes.interview,
        arguments: result.interview,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isGenerating = false);
      _showMessage(explainError(error, action: 'לא הצלחנו ליצור ראיון'));
    }
  }

  /// PRD section 09: text that is not a job ad → offer a general interview.
  Future<void> _offerGeneralInterview() async {
    final startGeneral = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.help_outline),
        title: const Text('לא זיהינו מודעת דרושים'),
        content: const Text(
          'הטקסט לא נראה כמו מודעת דרושים. אפשר לתקן אותו, '
          'או להתחיל ראיון כללי עם שאלות שמתאימות לכל משרה.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('לתקן את הטקסט'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ראיון כללי'),
          ),
        ],
      ),
    );
    if (startGeneral == true && mounted) {
      await _createInterview(forceGeneral: true);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('ראיון חדש')),
      body: ResponsiveBody(
        bottom: _isGenerating
            ? const _GeneratingIndicator()
            : PrimaryButton(
                label: 'צור ראיון',
                icon: Icons.auto_awesome,
                onPressed: _canCreate ? _createInterview : null,
              ),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'מודעת הדרושים',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: _isGenerating ? null : _pasteFromClipboard,
                icon: const Icon(Icons.content_paste),
                label: const Text('הדבקה'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('jobAdField'),
            controller: _adController,
            enabled: !_isGenerating,
            minLines: 6,
            maxLines: 12,
            maxLength: InterviewSettings.maxAdLength,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              hintText: 'הדביקו כאן את הטקסט של מודעת הדרושים…',
              helperText: _lengthHint,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Text('סוג ראיון', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<InterviewType>(
            segments: [
              for (final type in InterviewType.values)
                ButtonSegment(value: type, label: Text(type.label)),
            ],
            selected: {_type},
            onSelectionChanged: _isGenerating
                ? null
                : (selection) => setState(() => _type = selection.first),
          ),
          const SizedBox(height: 20),
          Text(
            'מספר שאלות: $_questionCount',
            style: theme.textTheme.titleMedium,
          ),
          Slider(
            value: _questionCount.toDouble(),
            min: InterviewSettings.minQuestions.toDouble(),
            max: InterviewSettings.maxQuestions.toDouble(),
            divisions:
                InterviewSettings.maxQuestions - InterviewSettings.minQuestions,
            label: '$_questionCount',
            onChanged: _isGenerating
                ? null
                : (value) => setState(() => _questionCount = value.round()),
          ),
          const SizedBox(height: 8),
          Text('שפת הראיון', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<InterviewLanguage>(
            segments: [
              for (final language in InterviewLanguage.values)
                ButtonSegment(value: language, label: Text(language.label)),
            ],
            selected: {_language},
            onSelectionChanged: _isGenerating
                ? null
                : (selection) => setState(() => _language = selection.first),
          ),
          _CvOption(
            value: _useCv,
            enabled: !_isGenerating,
            onChanged: (value) => setState(() => _useCv = value),
          ),
        ],
      ),
    );
  }
}

/// Replaces the main button while the interview is being built (F1-7).
class _GeneratingIndicator extends StatelessWidget {
  const _GeneratingIndicator();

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
          Text('בונה את הראיון…'),
        ],
      ),
    );
  }
}

/// F5-6: "לשלב שאלות מקורות החיים", or a pointer to upload one.
class _CvOption extends StatelessWidget {
  const _CvOption({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.cvOf(context);
    if (store == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final cv = store.cv;
        if (cv == null) {
          if (store.reader == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Row(
              children: [
                Icon(
                  Icons.description_outlined,
                  color: Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'העלו קורות חיים בפרופיל, כדי לקבל גם שאלות '
                    'על הניסיון והפרויקטים שלכם.',
                  ),
                ),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SwitchListTile(
            key: const Key('useCvSwitch'),
            contentPadding: EdgeInsets.zero,
            value: value,
            onChanged: enabled ? onChanged : null,
            title: const Text('לשלב שאלות מקורות החיים'),
            subtitle: Text(cv.fileName, textDirection: TextDirection.ltr),
          ),
        );
      },
    );
  }
}
