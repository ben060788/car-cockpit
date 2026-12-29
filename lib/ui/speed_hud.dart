import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/speed_warning.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'instruments.dart';

class SpeedHud extends StatelessWidget {
  const SpeedHud({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.speedDisplayMode == SpeedDisplayMode.tape) {
      return SpeedTape(speedKmh: controller.gps?.speedKmh);
    }
    return DigitalSpeedCard(controller: controller);
  }
}

class DigitalSpeedCard extends StatelessWidget {
  const DigitalSpeedCard({super.key, required this.controller, this.large = false});

  final CockpitController controller;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final speed = controller.gps?.speedKmh;
    final alert = controller.speedAlert;
    final flashOff = alert != SpeedAlertLevel.none && !controller.speedFlashOn;
    final color = switch (alert) {
      SpeedAlertLevel.red => CockpitColors.soulRed,
      SpeedAlertLevel.amber => CockpitColors.amber,
      SpeedAlertLevel.none => CockpitColors.text,
    };
    return Container(
      decoration: cockpitPanelDecoration(radius: 16),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Column(
        children: [
          Text(
            '時速',
            style: TextStyle(
              color: CockpitColors.cyan,
              fontSize: large ? 22 : 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Opacity(
            opacity: flashOff ? 0.25 : 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                speed == null ? '--' : speed.round().toString(),
                style: TextStyle(
                  color: color,
                  fontSize: large ? 96 : 36,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          Text(
            'km/h',
            style: TextStyle(
              color: CockpitColors.amber,
              fontSize: large ? 22 : 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (controller.speedLimitKmh > 0)
            Text(
              '速限 ${controller.speedLimitKmh}',
              style: TextStyle(
                color: alert == SpeedAlertLevel.none ? CockpitColors.muted : color,
                fontSize: large ? 18 : 11,
              ),
            ),
          const Spacer(),
        ],
      ),
    );
  }
}
