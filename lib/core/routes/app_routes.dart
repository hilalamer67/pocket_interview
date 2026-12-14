/// Route names for the screens defined in the PRD (section 10, S1–S8).
///
/// S2 (home), S7 (history) and S8 (profile) are tabs inside [AppRoutes.home],
/// so they do not have routes of their own.
abstract final class AppRoutes {
  /// S1 – welcome and sign-in.
  static const welcome = '/';

  /// Shell with the bottom navigation: S2 home, S7 history, S8 profile.
  static const home = '/home';

  /// S3 – interview setup (job ad, type, number of questions, language).
  static const setup = '/interview/setup';

  /// S4 – the interview: one question and the user's answer.
  static const interview = '/interview/question';

  /// S5 – feedback on a single answer.
  static const feedback = '/interview/feedback';

  /// S6 – interview summary.
  static const summary = '/interview/summary';

  /// S9 – the content manager's screen (feature 8), for managers only.
  static const admin = '/admin';
}
