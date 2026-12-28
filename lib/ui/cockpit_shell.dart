import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'dashboard_view.dart';
import 'fuel_page.dart';
import 'layout_metrics.dart';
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
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(layout.pad),
              child: Column(
                children: [
                  _StatusBar(controller: controller, layout: layout),
                  if (controller.banner != null)
                    _Banner(controller: controller),
                  SizedBox(height: layout.gap),
                  Expanded(
                    child: Row(
                      children: [
                        _SideNav(controller: controller, layout: layout),
                        SizedBox(width: layout.gap),
                        Expanded(child: _page()),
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
    switch (controller.page) {
      case CockpitPage.instruments:
        return DashboardView(controller: controller);
      case CockpitPage.navigation:
        return NavigationPage(controller: controller);
      case CockpitPage.music:
        return MusicPage(controller: controller);
      case CockpitPage.video:
        return VideoPage(controller: controller);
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
    final time =
        '${controller.now.hour.toString().padLeft(2, '0')}:${controller.now.minute.toString().padLeft(2, '0')}';
    final temp = controller.weather == null
        ? '--°C'
        : '${controller.weather!.temperatureC.round()}°C';
    final speed = controller.gps?.speedKmh;
    return Container(
      height: layout.statusHeight,
      padding: EdgeInsets.symmetric(horizontal: layout.short ? 8 : 12),
      decoration: BoxDecoration(
        color: CockpitColors.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CockpitColors.line),
      ),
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
            const Text('座艙介面', style: TextStyle(color: CockpitColors.muted)),
          ],
          SizedBox(width: layout.short ? 8 : 16),
          Text(
            time,
            style: TextStyle(
              fontSize: layout.short ? 16 : 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (layout.short) ...[
            const SizedBox(width: 8),
            Text(
              speed == null ? '-- km/h' : '${speed.toStringAsFixed(0)} km/h',
              style: const TextStyle(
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
          SizedBox(width: layout.short ? 8 : 16),
          Text(
            controller.bluetoothEnabled ? '藍牙開啟' : '藍牙關閉',
            style: TextStyle(
              color: controller.bluetoothEnabled ? CockpitColors.good : CockpitColors.muted,
              fontSize: layout.short ? 12 : 14,
            ),
          ),
          const Spacer(),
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
              style: const TextStyle(color: CockpitColors.amber),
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
        title: const Text('輸入車型'),
        content: TextField(
          controller: textController,
          autofocus: true,
          maxLength: 16,
          decoration: const InputDecoration(hintText: '例如：MAZDA3、CX-5'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(context, textController.text),
            child: const Text('儲存'),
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
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF3A2410),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              controller.banner!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: CockpitColors.amber, fontSize: 14),
            ),
          ),
          TextButton(onPressed: controller.clearBanner, child: const Text('關閉')),
        ],
      ),
    );
  }
}

class _SideNav extends StatelessWidget {
  const _SideNav({required this.controller, required this.layout});

  final CockpitController controller;
  final CockpitLayout layout;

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
      width: layout.navWidth,
      decoration: BoxDecoration(
        color: CockpitColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CockpitColors.line),
      ),
      child: Column(
        children: items.map((item) {
          final selected = controller.page == item.$1;
          return Expanded(
            child: Tooltip(
              message: item.$3,
              child: InkWell(
                onTap: () => controller.setPage(item.$1),
                child: Container(
                  width: double.infinity,
                  color: selected ? const Color(0xFF1C4E78) : Colors.transparent,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.$2,
                        size: layout.navIconSize,
                        color: selected ? Colors.white : CockpitColors.cyan,
                      ),
                      if (layout.showNavLabels) ...[
                        SizedBox(height: layout.short ? 1 : 4),
                        Text(
                          item.$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected ? Colors.white : CockpitColors.text,
                            fontSize: layout.navLabelSize,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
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
        apps.add(const LaunchableApp(packageName: 'com.brave.browser', label: 'Brave'));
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

    final buttonWidth = layout.short ? 72.0 : 92.0;
    return Container(
      height: layout.dockHeight,
      padding: EdgeInsets.symmetric(
        horizontal: layout.short ? 6 : 8,
        vertical: layout.short ? 4 : 8,
      ),
      decoration: BoxDecoration(
        color: CockpitColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CockpitColors.line),
      ),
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
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: missingBrave
                        ? CockpitColors.soulRed
                        : const Color(0xFF1F5F8B),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                    textStyle: TextStyle(
                      fontSize: layout.short ? 13 : 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed: () => controller.launchApp(app.packageName),
                  child: Text(
                    missingBrave ? 'Brave\n未安裝' : app.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            );
          }),
          SizedBox(
            width: buttonWidth,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => _editDock(context),
              child: const Text('新增', maxLines: 1),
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
              title: const Text('選擇要放在底部的應用'),
              content: SizedBox(
                width: 520,
                height: 280,
                child: controller.installedApps.isEmpty
                    ? const Text('目前讀不到已安裝應用。Brave 仍會保留在快捷列。')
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
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, selected.toList()),
                  child: const Text('完成'),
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
