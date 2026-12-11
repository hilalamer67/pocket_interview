import 'package:material_ui/material_ui.dart';

import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'screens/feedback/feedback_screen.dart';
import 'screens/interview/interview_screen.dart';
import 'screens/setup/interview_setup_screen.dart';
import 'screens/shell/home_shell.dart';
import 'screens/summary/summary_screen.dart';
import 'screens/welcome/welcome_screen.dart';

/// Root widget: theme, Hebrew RTL locale and the named routes of screens S1–S8.
class PocketInterviewApp extends StatelessWidget {
  const PocketInterviewApp({super.key});

  @override
  Widget build(BuildContext context) {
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
