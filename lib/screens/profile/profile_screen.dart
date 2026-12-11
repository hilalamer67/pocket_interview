import 'package:material_ui/material_ui.dart';

import '../../widgets/responsive_body.dart';
import '../../widgets/screen_placeholder.dart';

/// S8 – profile and settings. Shown as a tab in HomeShell.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ResponsiveBody(
      children: [
        ScreenPlaceholder(
          icon: Icons.person_outline,
          title: 'פרופיל והגדרות',
          description: 'כאן בוחרים שפה ומוחקים את כל הנתונים השמורים.',
          requirements: ['FR-11'],
        ),
      ],
    );
  }
}
