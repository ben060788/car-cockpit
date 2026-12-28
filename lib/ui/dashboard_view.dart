import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'home_side_panel.dart';
import 'instruments.dart';
import 'layout_metrics.dart';
import 'map_panel.dart';
import 'music_panel.dart';
import 'speed_hud.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final gps = controller.gps;
    final layout = CockpitLayout.of(context);
    final useTape = controller.speedDisplayMode == SpeedDisplayMode.tape;
    return Row(
      children: [
        SizedBox(
          width: useTape ? layout.tapeWidth : layout.speedWidth,
          child: SpeedHud(controller: controller),
        ),
        SizedBox(width: layout.gap),
        Expanded(
          child: Container(
            decoration: cockpitPanelDecoration(),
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
          child: HomeSidePanel(controller: controller),
        ),
      ],
    );
  }
}
