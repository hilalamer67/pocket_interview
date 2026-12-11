import 'package:material_ui/material_ui.dart';

import '../core/utils/formatters.dart';

/// One point on the chart: when, and the overall score.
typedef ScorePoint = ({DateTime date, double score});

/// FR-15: overall score over time, oldest on the left.
///
/// Drawn with a [CustomPainter] so the app needs no chart package. Time runs
/// left to right even in the Hebrew UI, like any chart.
class ScoreChart extends StatelessWidget {
  const ScoreChart({super.key, required this.points, this.height = 160});

  final List<ScorePoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final first = points.first.date;
    final last = points.last.date;
    return Semantics(
      label:
          'גרף ציונים: ${points.length} ראיונות, '
          'מ-${points.first.score.toStringAsFixed(1)} '
          'עד ${points.last.score.toStringAsFixed(1)}',
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            SizedBox(
              height: height,
              width: double.infinity,
              child: CustomPaint(
                key: const Key('scoreChart'),
                painter: _ChartPainter(
                  scores: [for (final p in points) p.score],
                  line: theme.colorScheme.primary,
                  grid: theme.colorScheme.outlineVariant,
                  label: theme.textTheme.bodySmall!,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: _ChartPainter.axisWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatShortDate(first),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(formatShortDate(last), style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.scores,
    required this.line,
    required this.grid,
    required this.label,
  });

  static const double axisWidth = 24;
  static const double maxScore = 10;

  final List<double> scores;
  final Color line;
  final Color grid;
  final TextStyle label;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 8.0;
    const bottom = 8.0;
    final plot = Rect.fromLTRB(
      axisWidth,
      top,
      size.width - 8,
      size.height - bottom,
    );
    double y(double score) => plot.bottom - score / maxScore * plot.height;
    double x(int i) => scores.length == 1
        ? plot.center.dx
        : plot.left + i / (scores.length - 1) * plot.width;

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final value in [0, 5, 10]) {
      final dy = y(value.toDouble());
      canvas.drawLine(Offset(plot.left, dy), Offset(plot.right, dy), gridPaint);
      final text = TextPainter(
        text: TextSpan(text: '$value', style: label),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(0, dy - text.height / 2));
    }

    final path = Path();
    for (var i = 0; i < scores.length; i++) {
      final point = Offset(x(i), y(scores[i]));
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    final dot = Paint()..color = line;
    for (var i = 0; i < scores.length; i++) {
      canvas.drawCircle(Offset(x(i), y(scores[i])), 5, dot);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.scores != scores || old.line != line || old.grid != grid;
}
