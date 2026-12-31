import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'layout_metrics.dart';

class MapPanel extends StatefulWidget {
  const MapPanel({
    super.key,
    required this.controller,
    this.showParking = false,
    this.denseHeader = false,
  });

  final CockpitController controller;
  final bool showParking;
  final bool denseHeader;

  @override
  State<MapPanel> createState() => _MapPanelState();
}

class _MapPanelState extends State<MapPanel> {
  final MapController _mapController = MapController();
  LatLng? _lastCenter;
  bool _follow = true;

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
    if (!_follow) {
      return;
    }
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

  void _recenter() {
    setState(() => _follow = true);
    _lastCenter = null;
    _followGps();
  }

  @override
  Widget build(BuildContext context) {
    final gps = controller.gps;
    final center = _center;
    final layout = CockpitLayout.of(context);
    final heading = controller.headingDeg;
    final parking = controller.parkingSpot;
    final buttonSize = layout.short ? 40.0 : 48.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: gps == null ? 12 : 16,
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture && _follow) {
                  setState(() => _follow = false);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'tw.benxiao.mazda3_cockpit',
                tileBuilder: CockpitColors.light
                    ? null
                    : (context, tileWidget, tile) {
                        return ColorFiltered(
                          colorFilter: const ColorFilter.matrix(<double>[
                            -0.28, 0.02, 0.04, 0, 78,
                            0.02, -0.24, 0.06, 0, 86,
                            0.03, 0.05, -0.16, 0, 108,
                            0, 0, 0, 1, 0,
                          ]),
                          child: tileWidget,
                        );
                      },
              ),
              if (parking != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(parking.latitude, parking.longitude),
                      width: 36,
                      height: 36,
                      child: Icon(
                        Icons.local_parking,
                        color: CockpitColors.amber,
                        size: 28,
                      ),
                    ),
                  ],
                ),
              if (gps != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(gps.latitude, gps.longitude),
                      width: 42,
                      height: 42,
                      child: Transform.rotate(
                        angle: ((heading ?? 0) * 3.1415926535) / 180,
                        child: Icon(
                          Icons.navigation,
                          color: heading == null ? CockpitColors.muted : CockpitColors.soulRed,
                          size: 34,
                        ),
                      ),
                    ),
                  ],
                ),
              SimpleAttributionLayer(
                alignment: Alignment.bottomLeft,
                backgroundColor: CockpitColors.panel.withValues(alpha: 0.86),
                foregroundColor: CockpitColors.text,
                builder: (context) => Text(
                  '© OpenStreetMap',
                  style: TextStyle(fontSize: layout.short ? 9 : 11),
                ),
              ),
            ],
          ),
          if (!widget.denseHeader)
            Positioned(
              left: 8,
              top: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: CockpitColors.panel.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    gps == null ? '地圖：尚無 GPS' : '地圖：目前位置',
                    style: TextStyle(
                      color: gps == null ? CockpitColors.warn : CockpitColors.good,
                      fontWeight: FontWeight.w700,
                      fontSize: layout.short ? 11 : 13,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Material(
              color: CockpitColors.panel.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: buttonSize,
                      height: buttonSize,
                      child: IconButton(
                        tooltip: '回到目前位置',
                        padding: EdgeInsets.zero,
                        onPressed: _recenter,
                        icon: Icon(Icons.my_location, color: CockpitColors.cyan),
                      ),
                    ),
                    SizedBox(
                      height: buttonSize,
                      child: layout.short
                          ? IconButton(
                              tooltip: '開啟導航',
                              padding: EdgeInsets.zero,
                              onPressed: controller.openNavigation,
                              icon: Icon(Icons.navigation, color: CockpitColors.cyan),
                            )
                          : FilledButton(
                              onPressed: controller.openNavigation,
                              child: const Text('開啟導航'),
                            ),
                    ),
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
