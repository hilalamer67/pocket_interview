import 'package:material_ui/material_ui.dart';

import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'screens/feedback/feedback_screen.dart';
import 'screens/interview/interview_screen.dart';
import 'screens/setup/interview_setup_screen.dart';
import 'screens/shell/home_shell.dart';
import 'screens/summary/summary_screen.dart';
import 'screens/welcome/welcome_screen.dart';
import 'services/interview_repository.dart';
import 'services/prefs_interview_repository.dart';
import 'state/app_scope.dart';
import 'state/history_store.dart';

/// Root widget: theme, Hebrew RTL locale and the named routes of screens S1–S8.
class PocketInterviewApp extends StatefulWidget {
  const PocketInterviewApp({super.key, this.repository});

  /// Injected in tests; the app saves on the device (feature 3).
  final InterviewRepository? repository;

  @override
  State<PocketInterviewApp> createState() => _PocketInterviewAppState();
}

class _PocketInterviewAppState extends State<PocketInterviewApp> {
  late final HistoryStore _history = HistoryStore(
    widget.repository ?? PrefsInterviewRepository(),
  )..load();

  @override
  void dispose() {
    _history.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(history: _history, child: _app());
  }

  Widget _app() {
    return MaterialApp(
      title: 'ראיון בכיס',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // Hebrew is the default UI language, so the whole app is laid out RTL (NFR-8).
      locale: const Locale('he'),
      supportedLocales: const [Locale('he'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      initialRoute: AppRoutes.welcome,
      routes: {
        AppRoutes.welcome: (context) => const WelcomeScreen(),
        AppRoutes.home: (context) => const HomeShell(),
        AppRoutes.setup: (context) => const InterviewSetupScreen(),
        AppRoutes.interview: (context) => const InterviewScreen(),
        AppRoutes.feedback: (context) => const FeedbackScreen(),
        AppRoutes.summary: (context) => const SummaryScreen(),
      },
    );
  }
}
