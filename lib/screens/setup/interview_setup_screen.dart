import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';
import '../../widgets/screen_placeholder.dart';

/// S3 – interview setup: build an interview tailored to a job ad.
class InterviewSetupScreen extends StatelessWidget {
  const InterviewSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ראיון חדש')),
      body: ResponsiveBody(
        bottom: PrimaryButton(
          label: 'צור ראיון',
          onPressed: () => Navigator.pushNamed(context, AppRoutes.interview),
        ),
        children: const [
          ScreenPlaceholder(
            icon: Icons.content_paste_rounded,
            title: 'הגדרת ראיון',
            description:
                'כאן מדביקים את מודעת הדרושים ובוחרים סוג ראיון, '
                'מספר שאלות ושפה.',
            requirements: ['FR-2', 'FR-3', 'FR-4'],
          ),
        ],
      ),
    );
  }
}
