import 'package:material_ui/material_ui.dart';

import '../../widgets/responsive_body.dart';
import '../../widgets/screen_placeholder.dart';

/// S7 – history: every saved interview, newest first. Shown as a tab in HomeShell.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ResponsiveBody(
      children: [
        ScreenPlaceholder(
          icon: Icons.history,
          title: 'היסטוריית ראיונות',
          description:
              'כאן תוצג רשימת הראיונות השמורים, מהחדש לישן, '
              'עם אפשרות לפתוח ולמחוק ראיון.',
          requirements: ['FR-10', 'FR-11'],
        ),
      ],
    );
  }
}
