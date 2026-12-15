import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Light-weight bar chart (no package). Optional second series is drawn
/// as a lighter bar behind the main one for comparison.
class SimpleBarChart extends StatelessWidget {
  final List<double> values;
  final List<double>? compare;
  final List<String> labels;
  final Color color;
  final double height;
  final String prefix;

  const SimpleBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.compare,
    this.color = AppColors.primary,
    this.height = 170,
    this.prefix = '',
  });

  @override
  Widget build(BuildContext context) {
    // a new instructor has no data yet (empty / all zero)
    if (values.isEmpty) return SizedBox(height: height);
    final all = [...values, if (compare != null && compare!.length >= values.length) ...compare!];
    final top = all.reduce((a, b) => a > b ? a : b);
    final max = top > 0 ? top : 1.0;
    final cmp = compare != null && compare!.length >= values.length ? compare : null;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Tooltip(
                message: '${i < labels.length ? labels[i] : ''}: $prefix${values[i].toStringAsFixed(0)}',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            if (cmp != null)
                              FractionallySizedBox(
                                heightFactor: (cmp[i] / max).clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            FractionallySizedBox(
                              heightFactor: (values[i] / max).clamp(0.0, 1.0),
                              widthFactor: cmp != null ? 0.6 : 1,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(i < labels.length ? labels[i] : '',
                          style: const TextStyle(
                              fontSize: 9.5, color: AppColors.muted)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Simple line chart drawn with a CustomPainter.
class SimpleLineChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final Color color;
  final double minY;
  final double maxY;

  const SimpleLineChart({
    super.key,
    required this.values,
    required this.labels,
    this.color = AppColors.star,
    this.minY = 0,
    this.maxY = 5,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 110,
          width: double.infinity,
          child: CustomPaint(
              painter: _LinePainter(values, color, minY, maxY)),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final l in labels)
              Text(l,
                  style:
                      const TextStyle(fontSize: 10, color: AppColors.muted)),
          ],
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final double minY;
  final double maxY;
  _LinePainter(this.values, this.color, this.minY, this.maxY);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    // one point or none (no reviews yet): only the grid
    if (values.length < 2 || maxY <= minY) return;
    Offset pt(int i) => Offset(
          size.width * i / (values.length - 1),
          size.height -
              (values[i] - minY) / (maxY - minY) * size.height,
        );
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(pt(i).dx, pt(i).dy);
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size));
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke);
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(pt(i), 4, Paint()..color = Colors.white);
      canvas.drawCircle(
          pt(i),
          4,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => old.values != values;
}
