import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fuel/fuel_charts.dart';
import '../theme/cockpit_theme.dart';

class FuelChartCard extends StatelessWidget {
  const FuelChartCard({
    super.key,
    required this.title,
    required this.points,
    required this.unit,
    this.bars = false,
  });

  final String title;
  final List<ChartPoint> points;
  final String unit;
  final bool bars;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
      decoration: BoxDecoration(
        color: CockpitColors.panelAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: CockpitColors.cyan,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Expanded(
            child: points.isEmpty
                ? Center(
                    child: Text(
                      '資料不足',
                      style: TextStyle(color: CockpitColors.muted, fontSize: 12),
                    ),
                  )
                : CustomPaint(
                    painter: _FuelChartPainter(
                      points: points,
                      bars: bars,
                      line: CockpitColors.cyan,
                      fill: CockpitColors.selected,
                      label: CockpitColors.muted,
                      text: CockpitColors.text,
                    ),
                    child: const SizedBox.expand(),
                  ),
          ),
          Text(
            unit,
            style: TextStyle(color: CockpitColors.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _FuelChartPainter extends CustomPainter {
  _FuelChartPainter({
    required this.points,
    required this.bars,
    required this.line,
    required this.fill,
    required this.label,
    required this.text,
  });

  final List<ChartPoint> points;
  final bool bars;
  final Color line;
  final Color fill;
  final Color label;
  final Color text;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }
    final values = points.map((item) => item.value).toList();
    final maxValue = values.reduce(math.max);
    final minValue = bars ? 0.0 : values.reduce(math.min);
    final span = (maxValue - minValue).abs() < 0.001 ? 1.0 : maxValue - minValue;
    final chartHeight = size.height - 14;
    final chartWidth = size.width;

    Offset pointAt(int index) {
      final x = points.length == 1
          ? chartWidth / 2
          : chartWidth * index / (points.length - 1);
      final y = chartHeight - ((points[index].value - minValue) / span) * (chartHeight - 6) - 3;
      return Offset(x, y);
    }

    if (bars) {
      final slot = chartWidth / points.length;
      final barWidth = math.max(4.0, slot * 0.55);
      final paint = Paint()..color = line;
      for (var i = 0; i < points.length; i++) {
        final height = ((points[i].value - minValue) / span) * (chartHeight - 4);
        final left = slot * i + (slot - barWidth) / 2;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, chartHeight - height, barWidth, height),
            const Radius.circular(3),
          ),
          paint,
        );
      }
    } else {
      final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
      for (var i = 1; i < points.length; i++) {
        path.lineTo(pointAt(i).dx, pointAt(i).dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
      final dot = Paint()..color = text;
      for (var i = 0; i < points.length; i++) {
        canvas.drawCircle(pointAt(i), 2.6, dot);
      }
    }

    final first = points.first.label;
    final last = points.last.label;
    _label(canvas, first, Offset(0, size.height - 12), label);
    if (points.length > 1) {
      final painter = TextPainter(
        text: TextSpan(text: last, style: TextStyle(color: label, fontSize: 9)),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(size.width - painter.width, size.height - 12));
    }
  }

  void _label(Canvas canvas, String value, Offset offset, Color color) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: TextStyle(color: color, fontSize: 9)),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _FuelChartPainter oldDelegate) => true;
}
