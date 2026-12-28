import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'layout_metrics.dart';

class MapPanel extends StatefulWidget {
  const MapPanel({super.key, required this.controller});

  final CockpitController controller;

  @override
  State<MapPanel> createState() => _MapPanelState();
}

class _MapPanelState extends State<MapPanel> {
  final MapController _mapController = MapController();
  LatLng? _lastCenter;

  CockpitController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    controller.addListener(_followGps);
  }

  @override
  void dispose() {
    controller.removeListener(_followGps);
    _mapController.dispose();
    super.dispose();
  }

  LatLng get _center {
    final gps = controller.gps;
    if (gps != null) {
      return LatLng(gps.latitude, gps.longitude);
    }
    if (controller.storesReady) {
      return LatLng(controller.settings.manualLat, controller.settings.manualLon);
    }
    return const LatLng(25.0330, 121.5654);
  }

  void _followGps() {
    final next = _center;
    if (_lastCenter != null &&
        _lastCenter!.latitude == next.latitude &&
        _lastCenter!.longitude == next.longitude) {
      return;
    }
    _lastCenter = next;
    try {
      _mapController.move(next, _mapController.camera.zoom);
    } catch (_) {
      // The map may not be ready on the first GPS fix.
    }
  }

  @override
  Widget build(BuildContext context) {
    final gps = controller.gps;
    final center = _center;
    final layout = CockpitLayout.of(context);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                gps == null ? '地圖：尚無 GPS' : '地圖：目前位置',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: gps == null ? CockpitColors.warn : CockpitColors.good,
                  fontWeight: FontWeight.w700,
                  fontSize: layout.short ? 12 : 14,
                ),
              ),
            ),
            SizedBox(
              height: layout.short ? 32 : 40,
              child: FilledButton(
                onPressed: controller.openNavigation,
                child: const Text('開啟導航'),
              ),
            ),
          ],
        ),
        SizedBox(height: layout.short ? 4 : 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: gps == null ? 12 : 16,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'tw.benxiao.mazda3_cockpit',
                ),
                if (gps != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(gps.latitude, gps.longitude),
                        width: 42,
                        height: 42,
                        child: const Icon(
                          Icons.location_on,
                          color: CockpitColors.soulRed,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                SimpleAttributionLayer(
                  backgroundColor: const Color(0xCC102033),
                  foregroundColor: CockpitColors.text,
                  builder: (context) => const Text('© OpenStreetMap contributors'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
