import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../state/app_scope.dart';
import '../../widgets/interview_tile.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';

/// S2 – home: the starting point for every action.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final latest = AppScope.historyOf(context).latest;
    return ResponsiveBody(
      bottom: PrimaryButton(
        label: 'ראיון חדש',
        icon: Icons.add,
        onPressed: () => Navigator.pushNamed(context, AppRoutes.setup),
      ),
      children: [
        Text('שלום! 👋', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'מוכנים להתאמן? הדביקו מודעת דרושים ונבנה לכם ראיון.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        Text('הראיון האחרון', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        // F3-8: the latest saved interview opens its summary.
        if (latest != null)
          InterviewTile(result: latest)
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(Icons.inbox_outlined, color: theme.colorScheme.outline),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('אין עדיין ראיונות')),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
