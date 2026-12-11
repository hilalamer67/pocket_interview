import 'package:material_ui/material_ui.dart';

/// Scrollable page body, centered and capped at 600 px wide so the app reads
/// as one column on tablets too (PRD section 12).
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.children, this.bottom});

  final List<Widget> children;

  /// Optional widget pinned below the scrolling content, e.g. the main button.
  final Widget? bottom;

  static const double maxWidth = 600;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: children,
                ),
              ),
              if (bottom != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: bottom,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
