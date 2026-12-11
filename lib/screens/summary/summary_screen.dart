import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';
import '../../widgets/screen_placeholder.dart';

/// S6 – interview summary.
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('סיכום הראיון'),
        // The interview is over: leaving goes home, not back to the last question.
        automaticallyImplyLeading: false,
      ),
      body: ResponsiveBody(
        bottom: PrimaryButton(
          label: 'לבית',
          icon: Icons.home_outlined,
          onPressed: () =>
              Navigator.popUntil(context, ModalRoute.withName(AppRoutes.home)),
        ),
        children: const [
          ScreenPlaceholder(
            icon: Icons.emoji_events_outlined,
            title: 'סיכום',
            description: 'כאן יוצגו ציון כללי, 3 חוזקות ו־3 נקודות לשיפור.',
            requirements: ['FR-9'],
          ),
        ],
      ),
    );
  }
}
