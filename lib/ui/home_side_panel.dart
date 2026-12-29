import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/trip_computer.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'instruments.dart';
import 'layout_metrics.dart';
import 'weather_panel.dart';

class HomeSidePanel extends StatelessWidget {
  const HomeSidePanel({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final layout = CockpitLayout.of(context);
    return Container(
      decoration: cockpitPanelDecoration(),
      padding: EdgeInsets.all(
        layout.short ? 6 : (layout.size.height < 560 ? 8 : 10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: controller.cycleHomePanel,
            child: SizedBox(
              height: layout.short ? 28 : 48,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _title(controller.homePanel),
                      style: TextStyle(
                        color: CockpitColors.cyan,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '點此切換',
                    style: TextStyle(color: CockpitColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(child: _body(context)),
        ],
      ),
    );
  }

  String _title(HomePanel panel) {
    switch (panel) {
      case HomePanel.weather:
        return '天氣';
      case HomePanel.compass:
        return '羅盤';
      case HomePanel.attitude:
        return '姿態';
      case HomePanel.trip:
        return '行程';
      case HomePanel.parking:
        return '車位';
    }
  }

  Widget _body(BuildContext context) {
    switch (controller.homePanel) {
      case HomePanel.weather:
        return WeatherPanel(controller: controller, embedded: true);
      case HomePanel.compass:
        return CompassDial(headingDeg: controller.headingDeg);
      case HomePanel.attitude:
        return AttitudeIndicator(
          pitchDeg: controller.attitude?.pitchDeg,
          rollDeg: controller.attitude?.rollDeg,
        );
      case HomePanel.trip:
        return _TripBody(controller: controller);
      case HomePanel.parking:
        return _ParkingBody(controller: controller);
    }
  }
}

class _TripBody extends StatelessWidget {
  const _TripBody({required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final trip = controller.trip;
    final average = trip.averageSpeedKmh(controller.now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _line('時間', formatTripDuration(trip.durationAt(controller.now))),
        _line('距離', '${(trip.distanceMeters / 1000).toStringAsFixed(1)} km'),
        _line('最高', '${trip.maxSpeedKmh.round()} km/h'),
        _line('平均', average == null ? '無資料' : '${average.round()} km/h'),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: CockpitLayout.of(context).short ? 36 : 48,
          child: OutlinedButton(
            style: CockpitLayout.of(context).short
                ? OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  )
                : null,
            onPressed: controller.resetTrip,
            child: Text('重設行程'),
          ),
        ),
      ],
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        '$label  $value',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: CockpitColors.text, fontSize: 14),
      ),
    );
  }
}

class _ParkingBody extends StatelessWidget {
  const _ParkingBody({required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final spot = controller.parkingSpot;
    final short = CockpitLayout.of(context).short;
    final time = spot == null
        ? ''
        : '${spot.recordedAt.hour.toString().padLeft(2, '0')}:${spot.recordedAt.minute.toString().padLeft(2, '0')}';
    final detail = spot == null
        ? '尚未記住車位'
        : '${spot.automatic ? '自動' : '手動'}  $time\n${spot.latitude.toStringAsFixed(5)}, ${spot.longitude.toStringAsFixed(5)}';
    final buttonHeight = short ? 36.0 : 48.0;
    final remember = SizedBox(
      width: double.infinity,
      height: buttonHeight,
      child: FilledButton(
        style: short
            ? FilledButton.styleFrom(
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              )
            : null,
        onPressed: () => controller.rememberParking(),
        child: Text('記住車位'),
      ),
    );
    final compactButton = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      minimumSize: Size(48, buttonHeight),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    );
    final navigate = SizedBox(
      height: buttonHeight,
      child: OutlinedButton(
        style: short ? compactButton : null,
        onPressed: spot == null ? null : controller.openParkingNavigation,
        child: Text(short ? '導航' : '導航到車位', maxLines: 1),
      ),
    );
    final showMap = SizedBox(
      height: buttonHeight,
      child: OutlinedButton(
        style: short ? compactButton : null,
        onPressed: spot == null
            ? null
            : () => controller.setPage(CockpitPage.navigation),
        child: Text(short ? '地圖' : '在地圖查看', maxLines: 1),
      ),
    );
    if (short) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: CockpitColors.text, fontSize: 12),
          ),
          const Spacer(),
          remember,
          SizedBox(height: short ? 4 : 6),
          Row(
            children: [
              Expanded(child: navigate),
              const SizedBox(width: 4),
              Expanded(child: showMap),
            ],
          ),
        ],
      );
    }
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Text(
          detail,
          style: TextStyle(color: CockpitColors.text, fontSize: 13),
        ),
        const SizedBox(height: 8),
        remember,
        const SizedBox(height: 6),
        SizedBox(width: double.infinity, child: navigate),
        const SizedBox(height: 6),
        SizedBox(width: double.infinity, child: showMap),
      ],
    );
  }
}
