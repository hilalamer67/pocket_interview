import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';
import '../../widgets/screen_placeholder.dart';

/// S4 – the interview: shows one question and takes the user's answer.
class InterviewScreen extends StatelessWidget {
  const InterviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ראיון')),
      body: ResponsiveBody(
        bottom: PrimaryButton(
          label: 'שלח לניתוח',
          onPressed: () => Navigator.pushNamed(context, AppRoutes.feedback),
        ),
        children: const [
          ScreenPlaceholder(
            icon: Icons.quiz_outlined,
            title: 'שאלה ותשובה',
            description:
                'כאן מוצגת השאלה, והמשתמש עונה בהקלדה (ובהמשך גם בקול), '
                'או מדלג על השאלה.',
            requirements: ['FR-8', 'FR-17'],
          ),
        ],
      ),
    );
  }
}
