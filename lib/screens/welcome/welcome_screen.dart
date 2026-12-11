import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';

/// S1 – welcome. Shows the app's value and leads into the app.
/// Email sign-in (FR-1) will be added here in a later sprint.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: ResponsiveBody(
        bottom: PrimaryButton(
          label: 'בואו נתחיל',
          // arrow_forward is mirrored in RTL, so it points left = "forward".
          icon: Icons.arrow_forward,
          // pushReplacement: Back from home must not return to the welcome screen.
          onPressed: () =>
              Navigator.pushReplacementNamed(context, AppRoutes.home),
        ),
        children: [
          const SizedBox(height: 48),
          Icon(
            Icons.record_voice_over_rounded,
            size: 96,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'ראיון בכיס',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'מתאמנים על ראיון עבודה שמותאם בדיוק למשרה, '
            'ומקבלים משוב אחרי כל תשובה.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 40),
          const _Step(
            icon: Icons.content_paste_rounded,
            text: 'מדביקים מודעת דרושים',
          ),
          const _Step(
            icon: Icons.quiz_outlined,
            text: 'עונים על שאלות שנבנו מהמודעה',
          ),
          const _Step(
            icon: Icons.insights_rounded,
            text: 'מקבלים ציון, חוזקות ונקודות לשיפור',
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(child: Icon(icon)),
      title: Text(text),
    );
  }
}
