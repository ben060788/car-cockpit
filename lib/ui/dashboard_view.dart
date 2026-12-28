import 'package:material_ui/material_ui.dart';

import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'instruments.dart';
import 'map_panel.dart';
import 'music_panel.dart';
import 'weather_panel.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final gps = controller.gps;
    return Row(
      children: [
        SizedBox(
          width: 92,
          child: SpeedTape(speedKmh: gps?.speedKmh),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: CockpitColors.panel,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: CockpitColors.line),
            ),
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Expanded(child: MapPanel(controller: controller)),
                const SizedBox(height: 8),
                MusicPanel(controller: controller, compact: true),
                const SizedBox(height: 4),
                Text(
                  gps?.speedKmh == null
                      ? '時速：尚無 GPS 速度資料'
                      : 'GPS 時速 ${gps!.speedKmh!.toStringAsFixed(0)} km/h',
                  style: const TextStyle(color: CockpitColors.text, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 92,
          child: AltitudeTape(altitudeM: gps?.altitudeM),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 250,
          child: WeatherPanel(controller: controller),
        ),
      ],
    );
  }
}
