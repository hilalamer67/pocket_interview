import 'package:material_ui/material_ui.dart';

/// A short message that tells the user what went wrong (or what the app did
/// instead), shown at the top of a screen.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({super.key, required this.message, this.isError = false});

  final String message;

  /// Red for a failure; amber-like for "worked, but in a limited way".
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = isError
        ? scheme.errorContainer
        : scheme.tertiaryContainer;
    final foreground = isError
        ? scheme.onErrorContainer
        : scheme.onTertiaryContainer;
    return Card(
      color: background,
      child: ListTile(
        leading: Icon(
          isError ? Icons.error_outline : Icons.info_outline,
          color: foreground,
        ),
        title: Text(message, style: TextStyle(color: foreground)),
      ),
    );
  }
}
