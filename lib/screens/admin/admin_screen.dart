import 'package:material_ui/material_ui.dart';

import '../../models/interview_settings.dart';
import '../../models/question.dart';
import '../../services/admin_service.dart';
import '../../services/error_messages.dart';
import '../../state/app_scope.dart';
import '../../widgets/interview_tile.dart';
import '../../widgets/notice_banner.dart';
import '../../widgets/responsive_body.dart';

/// S9 – the content manager's screen (feature 8): usage totals and the
/// notice to all users (F8-2, F8-6), and the general question bank (F8-3).
///
/// The server checks every action (RLS). The screen asks first only so it
/// can tell a non-manager that the screen is not for them (F8-1).
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, this.repository});

  /// Injected in tests; the app takes it from [AppScope].
  final AdminRepository? repository;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late final AdminRepository? _repository =
      widget.repository ?? AppScope.adminOf(context);
  late Future<bool> _isManager = _check();

  Future<bool> _check() async {
    final repository = _repository;
    if (repository == null) return false;
    return repository.isManager();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ממשק ניהול'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.dashboard_outlined), text: 'לוח בקרה'),
              Tab(icon: Icon(Icons.quiz_outlined), text: 'מאגר שאלות'),
            ],
          ),
        ),
        body: FutureBuilder<bool>(
          future: _isManager,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _Problem(
                message: explainError(
                  snapshot.error!,
                  action: 'לא הצלחנו לבדוק את ההרשאות',
                ),
                onRetry: () => setState(() => _isManager = _check()),
              );
            }
            if (snapshot.data != true) {
              return const _Problem(
                message:
                    'המסך הזה מיועד למנהלי התוכן בלבד, ולחשבון שלך אין '
                    'הרשאת ניהול.',
              );
            }
            return TabBarView(
              children: [
                _Dashboard(repository: _repository!),
                _QuestionBankTab(repository: _repository),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A message instead of the content, with an optional retry button.
class _Problem extends StatelessWidget {
  const _Problem({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ResponsiveBody(
      children: [
        NoticeBanner(message: message, isError: onRetry != null),
        if (onRetry != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('נסו שוב'),
            ),
          ),
      ],
    );
  }
}

/// F8-2 and F8-6: usage totals, and the notice every user sees.
class _Dashboard extends StatefulWidget {
  const _Dashboard({required this.repository});

  final AdminRepository repository;

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  late Future<ManagerStats> _stats = widget.repository.stats();
  final _noticeController = TextEditingController();
  bool _noticeActive = false;
  bool _noticeLoaded = false;
  bool _saving = false;
  String? _noticeError;

  @override
  void initState() {
    super.initState();
    _loadNotice();
  }

  Future<void> _loadNotice() async {
    try {
      final notice = await widget.repository.notice();
      if (!mounted) return;
      setState(() {
        _noticeController.text = notice.message;
        _noticeActive = notice.active;
        _noticeLoaded = true;
        _noticeError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _noticeError = explainError(
          error,
          action: 'לא הצלחנו לטעון את ההודעה למשתמשים',
        ),
      );
    }
  }

  Future<void> _saveNotice() async {
    final message = _noticeController.text.trim();
    if (_noticeActive && message.isEmpty) {
      setState(() => _noticeError = 'כדי להציג הודעה, צריך לכתוב אותה.');
      return;
    }
    setState(() {
      _saving = true;
      _noticeError = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.repository.saveNotice(
        AppNotice(message: message, active: _noticeActive),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _noticeActive
                ? 'ההודעה נשמרה ומוצגת לכל המשתמשים'
                : 'ההודעה נשמרה ולא מוצגת',
          ),
        ),
      );
    } catch (error) {
      setState(
        () => _noticeError = explainError(error, action: 'ההודעה לא נשמרה'),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _noticeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ResponsiveBody(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'שימוש באפליקציה',
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'רענון',
              onPressed: () =>
                  setState(() => _stats = widget.repository.stats()),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        FutureBuilder<ManagerStats>(
          future: _stats,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return NoticeBanner(
                isError: true,
                message: explainError(
                  snapshot.error!,
                  action: 'לא הצלחנו לטעון את הנתונים',
                ),
              );
            }
            final stats = snapshot.data;
            if (stats == null) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return Card(
              child: Column(
                children: [
                  _StatTile(
                    Icons.people_outline,
                    'משתמשים רשומים',
                    stats.users,
                  ),
                  _StatTile(
                    Icons.person_search_outlined,
                    'משתמשים פעילים ב-7 הימים האחרונים',
                    stats.activeUsers7d,
                  ),
                  _StatTile(
                    Icons.inventory_2_outlined,
                    'ראיונות שהושלמו',
                    stats.interviews,
                  ),
                  _StatTile(
                    Icons.today_outlined,
                    'ראיונות ב-7 הימים האחרונים',
                    stats.interviews7d,
                  ),
                  _StatTile(
                    Icons.description_outlined,
                    'משתמשים שהעלו קורות חיים',
                    stats.cvProfiles,
                  ),
                  _StatTile(
                    Icons.quiz_outlined,
                    'שאלות פעילות במאגר',
                    stats.activeQuestions,
                  ),
                ],
              ),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'אלה סיכומים בלבד. מנהל התוכן לא רואה ראיונות, תשובות או '
            'קורות חיים של משתמשים.',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 24),
        Text('הודעה לכל המשתמשים', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'מוצגת בראש מסך הבית, למשל על תחזוקה או על תכונה חדשה.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (_noticeError != null) ...[
          NoticeBanner(message: _noticeError!, isError: true),
          const SizedBox(height: 8),
        ],
        TextField(
          key: const Key('noticeField'),
          controller: _noticeController,
          enabled: _noticeLoaded,
          maxLength: AppNotice.maxLength,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'לדוגמה: ביום חמישי בין 22:00 ל-23:00 תתבצע תחזוקה.',
          ),
        ),
        SwitchListTile(
          key: const Key('noticeActive'),
          contentPadding: EdgeInsets.zero,
          title: const Text('להציג את ההודעה לכל המשתמשים'),
          value: _noticeActive,
          onChanged: _noticeLoaded
              ? (value) => setState(() => _noticeActive = value)
              : null,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            key: const Key('saveNotice'),
            onPressed: _noticeLoaded && !_saving ? _saveNotice : null,
            icon: const Icon(Icons.save_outlined),
            label: const Text('שמירת ההודעה'),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: Text('$value', style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

/// F8-3 and F8-4: add, edit, switch off and delete general questions.
class _QuestionBankTab extends StatefulWidget {
  const _QuestionBankTab({required this.repository});

  final AdminRepository repository;

  @override
  State<_QuestionBankTab> createState() => _QuestionBankTabState();
}

class _QuestionBankTabState extends State<_QuestionBankTab> {
  InterviewLanguage _language = InterviewLanguage.he;
  List<BankQuestion>? _questions;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final questions = await widget.repository.allQuestions();
      if (mounted) setState(() => _questions = questions);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = explainError(
          error,
          action: 'לא הצלחנו לטעון את מאגר השאלות',
        ),
      );
    }
  }

  /// Runs a change, reloads the list, and says what went wrong if it failed.
  Future<void> _change(
    Future<void> Function() action, {
    required String failed,
    String? done,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      if (done != null) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(done)));
      }
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(explainError(error, action: failed))),
      );
    }
    await _load();
  }

  Future<void> _add() async {
    final draft = await showDialog<_Draft>(
      context: context,
      builder: (context) => _QuestionDialog(language: _language),
    );
    if (draft == null) return;
    await _change(
      () => widget.repository.addQuestion(
        text: draft.text,
        language: _language,
        category: draft.category,
      ),
      failed: 'השאלה לא נוספה',
      done: 'השאלה נוספה למאגר',
    );
  }

  Future<void> _edit(BankQuestion question) async {
    final draft = await showDialog<_Draft>(
      context: context,
      builder: (context) =>
          _QuestionDialog(language: question.language, initial: question),
    );
    if (draft == null) return;
    await _change(
      () => widget.repository.updateQuestion(
        question.copyWith(text: draft.text, category: draft.category),
      ),
      failed: 'השינוי לא נשמר',
      done: 'השאלה עודכנה',
    );
  }

  Future<void> _delete(BankQuestion question) async {
    final confirmed = await confirmDelete(
      context,
      title: 'למחוק את השאלה?',
      message:
          'השאלה תימחק מהמאגר ולא תופיע בראיונות חדשים. ראיונות שכבר '
          'נשמרו לא ישתנו. אפשר במקום זה לכבות אותה.',
      confirmLabel: 'מחק',
    );
    if (!confirmed) return;
    await _change(
      () => widget.repository.deleteQuestion(question.id),
      failed: 'המחיקה לא הצליחה',
      done: 'השאלה נמחקה',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = [
      for (final q in _questions ?? const <BankQuestion>[])
        if (q.language == _language) q,
    ];
    return ResponsiveBody(
      bottom: FilledButton.icon(
        key: const Key('addQuestion'),
        onPressed: _questions == null ? null : _add,
        icon: const Icon(Icons.add),
        label: const Text('הוספת שאלה'),
      ),
      children: [
        Text(
          'שאלות כלליות שנכנסות לראיונות חדשים: עד שתיים בראיון כללי, '
          'ואחת בראיון מקצועי או משולב. שאלה כבויה לא מופיעה בראיונות.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        SegmentedButton<InterviewLanguage>(
          segments: const [
            ButtonSegment(value: InterviewLanguage.he, label: Text('עברית')),
            ButtonSegment(value: InterviewLanguage.en, label: Text('English')),
          ],
          selected: {_language},
          onSelectionChanged: (s) => setState(() => _language = s.first),
        ),
        const SizedBox(height: 12),
        if (_error != null) ...[
          NoticeBanner(message: _error!, isError: true),
          TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('נסו שוב'),
          ),
        ] else if (_questions == null)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (shown.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'אין עדיין שאלות בשפה הזו. לחצו "הוספת שאלה" כדי להוסיף.',
              ),
            ),
          )
        else
          for (final q in shown)
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      q.text,
                      textDirection: q.language == InterviewLanguage.en
                          ? TextDirection.ltr
                          : TextDirection.rtl,
                      style: TextStyle(
                        color: q.active ? null : theme.colorScheme.outline,
                      ),
                    ),
                    Row(
                      children: [
                        Chip(
                          label: Text(q.category.label),
                          visualDensity: VisualDensity.compact,
                        ),
                        const Spacer(),
                        Text(q.active ? 'פעילה' : 'כבויה'),
                        Switch(
                          value: q.active,
                          onChanged: (value) => _change(
                            () => widget.repository.updateQuestion(
                              q.copyWith(active: value),
                            ),
                            failed: 'השינוי לא נשמר',
                          ),
                        ),
                        IconButton(
                          tooltip: 'עריכה',
                          onPressed: () => _edit(q),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'מחיקה',
                          onPressed: () => _delete(q),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

/// What the manager typed in [_QuestionDialog].
class _Draft {
  const _Draft(this.text, this.category);
  final String text;
  final QuestionCategory category;
}

/// Add or edit one question (F8-3).
class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({required this.language, this.initial});

  final InterviewLanguage language;
  final BankQuestion? initial;

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  late final _controller = TextEditingController(text: widget.initial?.text);
  late QuestionCategory _category =
      widget.initial?.category ?? QuestionCategory.general;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final error = BankQuestion.validate(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, _Draft(_controller.text.trim(), _category));
  }

  @override
  Widget build(BuildContext context) {
    final english = widget.language == InterviewLanguage.en;
    return AlertDialog(
      title: Text(widget.initial == null ? 'שאלה חדשה' : 'עריכת שאלה'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(english ? 'שפה: English' : 'שפה: עברית'),
            const SizedBox(height: 8),
            TextField(
              key: const Key('questionText'),
              controller: _controller,
              autofocus: true,
              maxLength: BankQuestion.maxLength,
              minLines: 2,
              maxLines: 5,
              textDirection: english ? TextDirection.ltr : TextDirection.rtl,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: 'נוסח השאלה',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<QuestionCategory>(
              initialValue: _category,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'סוג השאלה',
              ),
              items: [
                for (final c in [
                  QuestionCategory.general,
                  QuestionCategory.professional,
                ])
                  DropdownMenuItem(value: c, child: Text(c.label)),
              ],
              onChanged: (c) => setState(() => _category = c ?? _category),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ביטול'),
        ),
        FilledButton(
          key: const Key('saveQuestion'),
          onPressed: _save,
          child: const Text('שמירה'),
        ),
      ],
    );
  }
}
