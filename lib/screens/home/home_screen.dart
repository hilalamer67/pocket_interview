import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../services/admin_service.dart';
import '../../state/app_scope.dart';
import '../../widgets/interview_tile.dart';
import '../../widgets/notice_banner.dart';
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
        const _AppNotice(),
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

/// F8-6: the managers' notice to all users, when one is switched on.
class _AppNotice extends StatefulWidget {
  const _AppNotice();

  @override
  State<_AppNotice> createState() => _AppNoticeState();
}

class _AppNoticeState extends State<_AppNotice> {
  AppNotice? _notice;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    _load();
  }

  Future<void> _load() async {
    final admin = AppScope.adminOf(context);
    if (admin == null) return;
    try {
      final notice = await admin.notice();
      if (mounted) setState(() => _notice = notice);
    } catch (error) {
      // The notice is extra information; without it home works as usual.
      debugPrint('App notice not loaded: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = _notice;
    if (notice == null || !notice.isVisible) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: NoticeBanner(key: const Key('appNotice'), message: notice.message),
    );
  }
}
