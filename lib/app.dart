import 'package:material_ui/material_ui.dart';

import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'screens/admin/admin_screen.dart';
import 'screens/feedback/feedback_screen.dart';
import 'screens/interview/interview_screen.dart';
import 'screens/setup/interview_setup_screen.dart';
import 'screens/shell/home_shell.dart';
import 'screens/summary/summary_screen.dart';
import 'screens/welcome/new_password_dialog.dart';
import 'screens/welcome/welcome_screen.dart';
import 'services/admin_service.dart';
import 'services/ai_client.dart';
import 'services/auth_service.dart';
import 'services/cloud_interview_repository.dart';
import 'services/cv_service.dart';
import 'services/interview_repository.dart';
import 'state/app_scope.dart';
import 'state/cv_store.dart';
import 'state/history_store.dart';
import 'state/session.dart';

/// Root widget: theme, Hebrew RTL locale and the named routes of screens S1–S8.
class PocketInterviewApp extends StatefulWidget {
  const PocketInterviewApp({
    super.key,
    this.auth,
    this.repositoryFor,
    this.cvRepositoryFor,
    this.cvReader,
    this.admin,
  });

  /// Injected in tests; the app signs in with Supabase (feature 6).
  final AuthService? auth;

  /// Where a user's interviews are kept. Injected in tests; the app keeps
  /// them in the user's account with a copy on the device.
  final InterviewRepository Function(AppUser user)? repositoryFor;

  /// Where a user's CV summary is kept, and who reads new CVs (feature 5).
  /// Injected in tests; the app uses Supabase and the AI on the server.
  final CvRepository Function(AppUser user)? cvRepositoryFor;
  final CvReader? cvReader;

  /// The content manager's data (feature 8). Injected in tests; the app
  /// uses Supabase.
  final AdminRepository? admin;

  @override
  State<PocketInterviewApp> createState() => _PocketInterviewAppState();
}

class _PocketInterviewAppState extends State<PocketInterviewApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  late final HistoryStore _history = HistoryStore(
    InMemoryInterviewRepository(),
  );

  final CvStore _cv = CvStore();

  late final AdminRepository _admin =
      widget.admin ??
      (SupabaseAiClient.isAvailable
          ? SupabaseAdminRepository()
          : InMemoryAdminRepository());

  late final Session _session = Session(
    cv: _cv,
    // Without Supabase (tests), the CV stays in memory and cannot be read.
    cvRepositoryFor:
        widget.cvRepositoryFor ??
        (_) => SupabaseAiClient.isAvailable
            ? SupabaseCvRepository()
            : InMemoryCvRepository(),
    cvReaderFor: (_) =>
        widget.cvReader ??
        (SupabaseAiClient.isAvailable ? CvReader(SupabaseAiClient()) : null),
    auth: widget.auth ?? SupabaseAuthService(),
    history: _history,
    repositoryFor:
        widget.repositoryFor ??
        (_) => CloudInterviewRepository(SupabaseInterviewStore()),
  );

  late bool _wasSignedIn;

  @override
  void initState() {
    super.initState();
    _wasSignedIn = _session.isSignedIn;
    _session.addListener(_onSessionChanged);
  }

  /// Moves between S1 and home when the user signs in or out (F6-5).
  void _onSessionChanged() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    if (_session.isSignedIn != _wasSignedIn) {
      _wasSignedIn = _session.isSignedIn;
      navigator.pushNamedAndRemoveUntil(
        _session.isSignedIn ? AppRoutes.home : AppRoutes.welcome,
        (_) => false,
      );
    }
    if (_session.passwordRecovery) {
      _session.passwordRecoveryHandled();
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final context = _navigatorKey.currentContext;
        if (context == null) return;
        final saved = await showNewPasswordDialog(context, _session.auth);
        if (saved && context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('הסיסמה החדשה נשמרה')));
        }
      });
    }
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    _session.dispose();
    _history.dispose();
    _cv.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      history: _history,
      session: _session,
      cv: _cv,
      admin: _admin,
      child: _app(),
    );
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
      navigatorKey: _navigatorKey,
      // Signed in earlier: straight to home (F6-5).
      initialRoute: _session.isSignedIn ? AppRoutes.home : AppRoutes.welcome,
      routes: {
        AppRoutes.welcome: (context) => const WelcomeScreen(),
        AppRoutes.home: (context) => const HomeShell(),
        AppRoutes.setup: (context) => const InterviewSetupScreen(),
        AppRoutes.interview: (context) => const InterviewScreen(),
        AppRoutes.feedback: (context) => const FeedbackScreen(),
        AppRoutes.summary: (context) => const SummaryScreen(),
        AppRoutes.admin: (context) => const AdminScreen(),
      },
    );
  }
}
