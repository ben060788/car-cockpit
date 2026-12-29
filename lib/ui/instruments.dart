import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/cockpit_theme.dart';

class SpeedTape extends StatelessWidget {
  const SpeedTape({super.key, required this.speedKmh});

  final double? speedKmh;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TapePainter(
        value: speedKmh,
        maxValue: 180,
        unit: 'km/h',
        label: '時速',
      ),
      child: const SizedBox.expand(),
    );
  }
}

class AltitudeTape extends StatelessWidget {
  const AltitudeTape({super.key, required this.altitudeM});

  final double? altitudeM;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: altitudeSemanticsLabel(altitudeM),
      child: CustomPaint(
        painter: _TapePainter(
          value: altitudeM,
          maxValue: 4000,
          unit: '公尺',
          label: '高度',
          missingText: '無高度資料',
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class AltitudeReadout extends StatelessWidget {
  const AltitudeReadout({super.key, required this.altitudeM});

  final double? altitudeM;

  @override
  Widget build(BuildContext context) {
    final altitude = altitudeM;
    return Semantics(
      label: altitudeSemanticsLabel(altitude),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xCC0B1A2B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CockpitColors.line, width: 2),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Column(
          children: [
            const Text(
              '高度',
              style: TextStyle(
                color: CockpitColors.cyan,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            if (altitude == null)
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '無高度資料',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: CockpitColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else ...[
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  altitude.round().toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                '公尺',
                style: TextStyle(
                  color: CockpitColors.amber,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

TextPainter _fitSingleLine(
  String text, {
  required double maxWidth,
  required TextStyle style,
}) {
  var fontSize = style.fontSize ?? 13;
  late TextPainter painter;
  while (true) {
    painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(fontSize: fontSize),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: math.max(0, maxWidth));
    if (!painter.didExceedMaxLines || fontSize <= 7) {
      return painter;
    }
    fontSize -= 0.5;
  }
}

String altitudeSemanticsLabel(double? altitudeM) {
  if (altitudeM == null) {
    return '無高度資料';
  }
  return '高度 ${altitudeM.round()} 公尺';
}

class CompassDial extends StatelessWidget {
  const CompassDial({super.key, required this.headingDeg});

  final double? headingDeg;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CompassPainter(headingDeg),
      child: const SizedBox.expand(),
    );
  }
}

class AttitudeIndicator extends StatelessWidget {
  const AttitudeIndicator({
    super.key,
    required this.pitchDeg,
    required this.rollDeg,
  });

  final double? pitchDeg;
  final double? rollDeg;

  @override
  Widget build(BuildContext context) {
    if (pitchDeg == null || rollDeg == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '此車機沒有姿態感測器',
            textAlign: TextAlign.center,
            style: TextStyle(color: CockpitColors.muted, fontSize: 14),
          ),
        ),
      );
    }
    return CustomPaint(
      painter: _AttitudePainter(pitchDeg: pitchDeg!, rollDeg: rollDeg!),
      child: const SizedBox.expand(),
    );
  }
}

class _TapePainter extends CustomPainter {
  _TapePainter({
    required this.value,
    required this.maxValue,
    required this.unit,
    required this.label,
    this.missingText = '無資料',
  });

  final double? value;
  final double maxValue;
  final String unit;
  final String label;
  final String missingText;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xCC0B1A2B);
    final border = Paint()
      ..color = CockpitColors.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(16),
    );
    canvas.drawRRect(rect, bg);
    canvas.drawRRect(rect, border);

    final title = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(color: CockpitColors.cyan, fontSize: 14),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    title.paint(canvas, Offset((size.width - title.width) / 2, 8));

    if (value == null) {
      final missing = _fitSingleLine(
        missingText,
        maxWidth: size.width - 8,
        style: const TextStyle(
          color: CockpitColors.muted,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      );
      missing.paint(
        canvas,
        Offset(
          (size.width - missing.width) / 2,
          size.height / 2 - missing.height / 2,
        ),
      );
      return;
    }

    final centerY = size.height / 2;
    final tickPaint = Paint()
      ..color = CockpitColors.text
      ..strokeWidth = 1.4;
    final pxPerUnit = size.height / 80;
    for (var mark = 0; mark <= maxValue; mark += 10) {
      final y = centerY - (mark - value!) * pxPerUnit;
      if (y < 28 || y > size.height - 12) {
        continue;
      }
      final major = mark % 20 == 0;
      canvas.drawLine(
        Offset(size.width - (major ? 22 : 14), y),
        Offset(size.width - 6, y),
        tickPaint,
      );
      if (major) {
        final tp = TextPainter(
          text: TextSpan(
            text: mark.toString(),
            style: const TextStyle(color: CockpitColors.text, fontSize: 11),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(6, y - 7));
      }
    }

    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width / 2, centerY),
        width: size.width - 10,
        height: 42,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(box, Paint()..color = const Color(0xFF1D4E78));
    final valueText = TextPainter(
      text: TextSpan(
        text: value!.round().toString(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 26,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    valueText.paint(
      canvas,
      Offset((size.width - valueText.width) / 2, centerY - 18),
    );
    final unitText = TextPainter(
      text: TextSpan(
        text: unit,
        style: const TextStyle(color: CockpitColors.amber, fontSize: 12),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    unitText.paint(
      canvas,
      Offset((size.width - unitText.width) / 2, size.height - 22),
    );
  }

  @override
  bool shouldRepaint(covariant _TapePainter oldDelegate) =>
      oldDelegate.value != value;
}

class _CompassPainter extends CustomPainter {
  _CompassPainter(this.headingDeg);

  final double? headingDeg;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF0C2236));
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = CockpitColors.cyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final heading = headingDeg;
    if (heading == null) {
      final missing = _fitSingleLine(
        '無航向資料',
        maxWidth: size.width - 16,
        style: const TextStyle(color: CockpitColors.muted, fontSize: 18),
      );
      missing.paint(
        canvas,
        Offset(center.dx - missing.width / 2, center.dy - missing.height / 2),
      );
      return;
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-heading * math.pi / 180);
    const labels = {0: 'N', 90: 'E', 180: 'S', 270: 'W'};
    for (var deg = 0; deg < 360; deg += 30) {
      final rad = (deg - 90) * math.pi / 180;
      final outer = Offset(
        math.cos(rad) * (radius - 6),
        math.sin(rad) * (radius - 6),
      );
      final inner = Offset(
        math.cos(rad) * (radius - (deg % 90 == 0 ? 22 : 14)),
        math.sin(rad) * (radius - (deg % 90 == 0 ? 22 : 14)),
      );
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = deg == 0 ? CockpitColors.soulRed : CockpitColors.text
          ..strokeWidth = deg % 90 == 0 ? 2.4 : 1.2,
      );
      final label = labels[deg];
      if (label != null) {
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: deg == 0 ? CockpitColors.soulRed : CockpitColors.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final pos = Offset(
          math.cos(rad) * (radius - 36) - tp.width / 2,
          math.sin(rad) * (radius - 36) - tp.height / 2,
        );
        tp.paint(canvas, pos);
      }
    }
    canvas.restore();

    final pointer = Path()
      ..moveTo(center.dx, center.dy - radius + 10)
      ..lineTo(center.dx - 8, center.dy - radius + 26)
      ..lineTo(center.dx + 8, center.dy - radius + 26)
      ..close();
    canvas.drawPath(pointer, Paint()..color = CockpitColors.amber);

    final text = '${heading.round()}°';
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) =>
      oldDelegate.headingDeg != headingDeg;
}

class _AttitudePainter extends CustomPainter {
  _AttitudePainter({required this.pitchDeg, required this.rollDeg});

  final double pitchDeg;
  final double rollDeg;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(18)));
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-rollDeg * math.pi / 180);
    final pitchOffset = pitchDeg * 3;
    canvas.drawRect(
      Rect.fromLTWH(
        -size.width,
        -size.height + pitchOffset,
        size.width * 2,
        size.height,
      ),
      Paint()..color = const Color(0xFF3E7CB1),
    );
    canvas.drawRect(
      Rect.fromLTWH(-size.width, pitchOffset, size.width * 2, size.height),
      Paint()..color = const Color(0xFF8A5A32),
    );
    canvas.drawLine(
      Offset(-size.width, pitchOffset),
      Offset(size.width, pitchOffset),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2,
    );
    canvas.restore();

    final wing = Paint()
      ..color = CockpitColors.amber
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawLine(Offset(cx - 46, cy), Offset(cx - 12, cy), wing);
    canvas.drawLine(Offset(cx + 12, cy), Offset(cx + 46, cy), wing);
    canvas.drawCircle(Offset(cx, cy), 4, Paint()..color = CockpitColors.amber);
  }

  @override
  bool shouldRepaint(covariant _AttitudePainter oldDelegate) =>
      oldDelegate.pitchDeg != pitchDeg || oldDelegate.rollDeg != rollDeg;
}
