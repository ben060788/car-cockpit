import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import '../theme/day_night.dart';

import 'dashboard_view.dart';
import 'fuel_page.dart';
import 'layout_metrics.dart';
import 'nav_guidance_panel.dart';
import 'night_hud.dart';
import 'other_pages.dart';
import 'video_page.dart';

class CockpitShell extends StatelessWidget {
  const CockpitShell({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final layout = CockpitLayout.of(context);
        if (controller.nightMode) {
          final videoActive =
              controller.inAppPlayerVisible || controller.activeLink != null;
          return Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              children: [
                if (videoActive)
                  IgnorePointer(
                    child: VideoPage(controller: controller),
                  ),
                NightHud(controller: controller),
              ],
            ),
          );
        }
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(layout.pad),
              child: Column(
                children: [
                  _StatusBar(controller: controller, layout: layout),
                  if (controller.banner != null)
                    _Banner(controller: controller),
                  if (controller.navGuidance.active &&
                      controller.page == CockpitPage.instruments) ...[
                    SizedBox(height: layout.short ? 2 : 4),
                    NavGuidanceCard(
                      guidance: controller.navGuidance,
                      compact: true,
                    ),
                  ],
                  SizedBox(height: layout.gap),
                  Expanded(
                    child: Row(
                      children: [
                        if (controller.sidebarSide == SidebarSide.left) ...[
                          _SideNav(controller: controller, layout: layout),
                          SizedBox(width: layout.gap),
                        ],
                        Expanded(child: _page()),
                        if (controller.sidebarSide == SidebarSide.right) ...[
                          SizedBox(width: layout.gap),
                          _SideNav(controller: controller, layout: layout),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: layout.gap),
                  _AppDock(controller: controller, layout: layout),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _page() {
    final videoActive = controller.inAppPlayerVisible || controller.activeLink != null;
    final showVideo = videoActive || controller.page == CockpitPage.video;
    return Stack(
      children: [
        // Keep the player mounted and painted so audio continues while the
        // picture is covered by the current page or the driving mask.
        if (showVideo) VideoPage(controller: controller),
        if (controller.page != CockpitPage.video)
          Positioned.fill(child: _visiblePage()),
      ],
    );
  }

  Widget _visiblePage() {
    switch (controller.page) {
      case CockpitPage.instruments:
        return DashboardView(controller: controller);
      case CockpitPage.navigation:
        return NavigationPage(controller: controller);
      case CockpitPage.music:
        return MusicPage(controller: controller);
      case CockpitPage.video:
        return const SizedBox.shrink();
      case CockpitPage.fuel:
        return FuelPage(controller: controller);
      case CockpitPage.bluetooth:
        return BluetoothPage(controller: controller);
      case CockpitPage.settings:
        return SettingsPage(controller: controller);
    }
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.controller, required this.layout});

  final CockpitController controller;
  final CockpitLayout layout;

  @override
  Widget build(BuildContext context) {
    final time = statusClockLabel(
      controller.now,
      short: layout.short,
    );
    final temp = controller.weather == null
        ? '--°C'
        : '${controller.weather!.temperatureC.round()}°C';
    final speed = controller.gps?.speedKmh;
    return Container(
      height: layout.statusHeight,
      padding: EdgeInsets.symmetric(horizontal: layout.short ? 8 : 12),
      decoration: cockpitPanelDecoration(radius: 14),
      child: Row(
        children: [
          InkWell(
            onTap: () => _editVehicleName(context, controller),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Text(
                controller.vehicleName,
                style: TextStyle(
                  color: CockpitColors.soulRed,
                  fontWeight: FontWeight.w900,
                  fontSize: layout.short ? 14 : 18,
                ),
              ),
            ),
          ),
          if (!layout.short) ...[
            const SizedBox(width: 8),
            Text('座艙介面', style: TextStyle(color: CockpitColors.muted)),
          ],
          SizedBox(width: layout.short ? 6 : 12),
          Text(
            time,
            key: const Key('status-clock'),
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: layout.short ? 13 : (layout.compact ? 15 : 17),
              fontWeight: FontWeight.w700,
            ),
          ),
          if (layout.short) ...[
            const SizedBox(width: 8),
            Text(
              speed == null ? '-- km/h' : '${speed.toStringAsFixed(0)} km/h',
              style: TextStyle(
                color: CockpitColors.cyan,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          SizedBox(width: layout.short ? 8 : 16),
          Flexible(
            child: Text(
              controller.gps == null ? controller.gpsStatus : 'GPS 已定位',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: controller.gps == null ? CockpitColors.warn : CockpitColors.good,
                fontSize: layout.short ? 12 : 14,
              ),
            ),
          ),
          if (!layout.short) ...[
            const SizedBox(width: 16),
            Text(
              controller.bluetoothEnabled ? '藍牙開啟' : '藍牙關閉',
              style: TextStyle(
                color: controller.bluetoothEnabled ? CockpitColors.good : CockpitColors.muted,
                fontSize: 14,
              ),
            ),
          ],
          const Spacer(),
          SizedBox(
            height: 48,
            child: TextButton(
              key: const Key('night-mode-button'),
              onPressed: () => controller.setNightMode(true),
              child: Text(statusPeriodLabel(controller.useLightTheme)),
            ),
          ),
          Text(
            temp,
            style: TextStyle(
              fontSize: layout.short ? 14 : 18,
              color: CockpitColors.cyan,
            ),
          ),
          if (!layout.compact) ...[
            const SizedBox(width: 12),
            Text(
              controller.receiverUrls.isEmpty ? '連結接收未就緒' : '可接收手機連結',
              style: TextStyle(color: CockpitColors.amber),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> _editVehicleName(
  BuildContext context,
  CockpitController controller,
) async {
  final textController = TextEditingController(text: controller.vehicleName);
  final result = await showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: CockpitColors.panel,
        title: Text('輸入車型'),
        content: TextField(
          controller: textController,
          autofocus: true,
          maxLength: 16,
          decoration: InputDecoration(hintText: '例如：MAZDA3、CX-5'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(context, textController.text),
            child: Text('儲存'),
          ),
        ],
      );
    },
  );
  if (result != null) {
    await controller.setVehicleName(result);
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 28,
      margin: const EdgeInsets.only(top: 3),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: CockpitColors.banner,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              controller.banner!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: CockpitColors.amber, fontSize: 13),
            ),
          ),
          SizedBox(
            height: 28,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(40, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: controller.clearBanner,
              child: Text('關閉'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideNav extends StatefulWidget {
  const _SideNav({required this.controller, required this.layout});

  final CockpitController controller;
  final CockpitLayout layout;

  @override
  State<_SideNav> createState() => _SideNavState();
}

class _SideNavState extends State<_SideNav> {
  CockpitController get controller => widget.controller;
  CockpitLayout get layout => widget.layout;

  @override
  Widget build(BuildContext context) {
    final items = <(CockpitPage, IconData, String)>[
      (CockpitPage.instruments, Icons.speed, '儀表'),
      (CockpitPage.navigation, Icons.navigation, '導航'),
      (CockpitPage.music, Icons.music_note, '音樂'),
      (CockpitPage.video, Icons.ondemand_video, '影片'),
      (CockpitPage.fuel, Icons.local_gas_station, '油耗'),
      (CockpitPage.bluetooth, Icons.bluetooth, '藍牙'),
      (CockpitPage.settings, Icons.settings, '設定'),
    ];
    return Container(
      key: const Key('side-nav'),
      width: layout.navWidth,
      decoration: cockpitPanelDecoration(radius: 16),
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = constraints.maxHeight / items.length;
          final showLabels = layout.showNavLabels && slot >= 46;
          final iconSize = math.min(layout.navIconSize, math.max(14.0, slot - (showLabels ? 16 : 6)));
          return Column(
            children: [
              for (final item in items)
                Expanded(
                  child: _navTile(
                    item,
                    showLabels: showLabels,
                    iconSize: iconSize,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _navTile(
    (CockpitPage, IconData, String) item, {
    required bool showLabels,
    required double iconSize,
  }) {
    final selected = controller.page == item.$1;
    return Tooltip(
      message: item.$3,
      child: InkWell(
        onTap: () => controller.setPage(item.$1),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          decoration: BoxDecoration(
            color: selected ? CockpitColors.selected : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 18,
                decoration: BoxDecoration(
                  color: selected ? CockpitColors.soulRed : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      item.$2,
                      size: iconSize,
                      color: selected ? CockpitColors.text : CockpitColors.cyan,
                    ),
                    if (showLabels)
                      Text(
                        item.$3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected ? CockpitColors.text : CockpitColors.text,
                          fontSize: layout.navLabelSize,
                          height: 1,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppDock extends StatelessWidget {
  const _AppDock({required this.controller, required this.layout});

  final CockpitController controller;
  final CockpitLayout layout;

  @override
  Widget build(BuildContext context) {
    final apps = <LaunchableApp>[];
    for (final packageName in controller.dockPackages) {
      if (packageName == 'com.brave.browser') {
        LaunchableApp brave = const LaunchableApp(
          packageName: 'com.brave.browser',
          label: 'Brave',
        );
        for (final installed in controller.installedApps) {
          if (installed.packageName == 'com.brave.browser') {
            brave = installed;
            break;
          }
        }
        apps.add(brave);
        continue;
      }
      LaunchableApp? match;
      for (final installed in controller.installedApps) {
        if (installed.packageName == packageName) {
          match = installed;
          break;
        }
      }
      if (match != null) {
        apps.add(match);
      }
    }

    final buttonWidth = layout.short ? 108.0 : 120.0;
    return Container(
      height: layout.dockHeight,
      padding: EdgeInsets.symmetric(
        horizontal: layout.short ? 6 : 8,
        vertical: 2,
      ),
      decoration: cockpitPanelDecoration(radius: 16),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ...apps.map((app) {
            final missingBrave =
                app.packageName == 'com.brave.browser' && !controller.braveInstalled;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SizedBox(
                width: buttonWidth,
                height: layout.short ? 44 : 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: missingBrave
                        ? CockpitColors.soulRed
                        : CockpitColors.dockButton,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    textStyle: TextStyle(
                      fontSize: layout.short ? 12 : 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed: () => controller.launchApp(app.packageName),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (app.iconPng != null && app.iconPng!.isNotEmpty) ...[
                        Image.memory(
                          Uint8List.fromList(app.iconPng!),
                          width: layout.short ? 20 : 22,
                          height: layout.short ? 20 : 22,
                          gaplessPlayback: true,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          missingBrave ? 'Brave 未安裝' : app.label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          SizedBox(
            width: buttonWidth,
            height: layout.short ? 44 : 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => _editDock(context),
              child: Text('新增', maxLines: 1),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editDock(BuildContext context) async {
    final selected = {...controller.dockPackages};
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: CockpitColors.panel,
              title: Text('選擇要放在底部的應用'),
              content: SizedBox(
                width: 520,
                height: 280,
                child: controller.installedApps.isEmpty
                    ? Text('目前讀不到已安裝應用。Brave 仍會保留在快捷列。')
                    : ListView(
                        children: controller.installedApps.map((app) {
                          final checked = selected.contains(app.packageName);
                          return CheckboxListTile(
                            value: checked,
                            title: Text(app.label),
                            subtitle: Text(app.packageName),
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  selected.add(app.packageName);
                                } else if (app.packageName != 'com.brave.browser') {
                                  selected.remove(app.packageName);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('取消'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, selected.toList()),
                  child: Text('完成'),
                ),
              ],
            );
          },
        );
      },
    );
    if (result != null) {
      await controller.setDockPackages(result);
    }
  }
}
