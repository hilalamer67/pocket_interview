import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';
import '../../widgets/screen_placeholder.dart';

/// S5 – feedback on one answer.
class FeedbackScreen extends StatelessWidget {
  const FeedbackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('משוב')),
      body: ResponsiveBody(
        bottom: PrimaryButton(
          label: 'לסיכום הראיון',
          onPressed: () => Navigator.pushNamed(context, AppRoutes.summary),
        ),
        children: const [
          ScreenPlaceholder(
            icon: Icons.insights_rounded,
            title: 'משוב לתשובה',
            description:
                'כאן יוצגו ציונים ב־4 מדדים, 2 חוזקות, 2 נקודות לשיפור '
                'ותשובה משופרת לדוגמה.',
            requirements: ['FR-7'],
          ),
        ],
      ),
    );
  }
}
