import 'package:material_ui/material_ui.dart';

import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'instruments.dart';
import 'layout_metrics.dart';
import 'map_panel.dart';
import 'music_panel.dart';
import 'weather_panel.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final gps = controller.gps;
    final layout = CockpitLayout.of(context);
    return Row(
      children: [
        if (layout.tapeWidth > 0) ...[
          SizedBox(
            width: layout.tapeWidth,
            child: SpeedTape(speedKmh: gps?.speedKmh),
          ),
          SizedBox(width: layout.gap),
        ],
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: CockpitColors.panel,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: CockpitColors.line),
            ),
            padding: EdgeInsets.all(layout.short ? 6 : 10),
            child: layout.short
                ? Row(
                    children: [
                      Expanded(flex: 3, child: MapPanel(controller: controller)),
                      SizedBox(width: layout.gap),
                      Expanded(
                        flex: 2,
                        child: MusicPanel(controller: controller, compact: true),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: MapPanel(controller: controller)),
                      SizedBox(height: layout.gap),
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
        SizedBox(width: layout.gap),
        SizedBox(
          width: layout.altitudeWidth,
          child: layout.short
              ? AltitudeReadout(altitudeM: gps?.altitudeM)
              : AltitudeTape(altitudeM: gps?.altitudeM),
        ),
        SizedBox(width: layout.gap),
        SizedBox(
          width: layout.weatherWidth,
          child: WeatherPanel(controller: controller),
        ),
      ],
    );
  }
}
