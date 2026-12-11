import 'package:material_ui/material_ui.dart';

/// Shown on a screen whose feature is not implemented yet.
/// It names the PRD requirements the screen will cover, so the skeleton
/// stays honest about what is still missing.
class ScreenPlaceholder extends StatelessWidget {
  const ScreenPlaceholder({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.requirements,
  });

  final IconData icon;
  final String title;
  final String description;

  /// PRD requirement IDs, e.g. `['FR-2', 'FR-3']`.
  final List<String> requirements;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(description, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in requirements)
                  Chip(label: Text(id), visualDensity: VisualDensity.compact),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
