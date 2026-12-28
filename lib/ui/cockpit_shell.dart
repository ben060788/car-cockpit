import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'dashboard_view.dart';
import 'fuel_page.dart';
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
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _StatusBar(controller: controller),
                  if (controller.banner != null)
                    _Banner(controller: controller),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      children: [
                        _SideNav(controller: controller),
                        const SizedBox(width: 8),
                        Expanded(child: _page()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _AppDock(controller: controller),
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
  const _StatusBar({required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final time =
        '${controller.now.hour.toString().padLeft(2, '0')}:${controller.now.minute.toString().padLeft(2, '0')}';
    final temp = controller.weather == null
        ? '--°C'
        : '${controller.weather!.temperatureC.round()}°C';
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: CockpitColors.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CockpitColors.line),
      ),
      child: Row(
        children: [
          const Text(
            'MAZDA3',
            style: TextStyle(
              color: CockpitColors.soulRed,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(width: 8),
          const Text('座艙介面', style: TextStyle(color: CockpitColors.muted)),
          const SizedBox(width: 16),
          Text(time, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(width: 16),
          Text(
            controller.gps == null ? 'GPS 未定位' : 'GPS 已定位',
            style: TextStyle(
              color: controller.gps == null ? CockpitColors.warn : CockpitColors.good,
            ),
          ),
          const SizedBox(width: 16),
          Text(
            controller.bluetoothEnabled ? '藍牙開啟' : '藍牙關閉',
            style: TextStyle(
              color: controller.bluetoothEnabled ? CockpitColors.good : CockpitColors.muted,
            ),
          ),
          const Spacer(),
          Text(temp, style: const TextStyle(fontSize: 18, color: CockpitColors.cyan)),
          const SizedBox(width: 12),
          Text(
            controller.receiverUrls.isEmpty ? '連結接收未就緒' : '可接收手機連結',
            style: const TextStyle(color: CockpitColors.amber),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF3A2410),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              controller.banner!,
              style: const TextStyle(color: CockpitColors.amber, fontSize: 16),
            ),
          ),
          TextButton(onPressed: controller.clearBanner, child: const Text('關閉')),
        ],
      ),
    );
  }
}

class _SideNav extends StatelessWidget {
  const _SideNav({required this.controller});

  final CockpitController controller;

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
      width: 84,
      decoration: BoxDecoration(
        color: CockpitColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CockpitColors.line),
      ),
      child: Column(
        children: items.map((item) {
          final selected = controller.page == item.$1;
          return Expanded(
            child: InkWell(
              onTap: () => controller.setPage(item.$1),
              child: Container(
                width: double.infinity,
                color: selected ? const Color(0xFF1C4E78) : Colors.transparent,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.$2, color: selected ? Colors.white : CockpitColors.cyan),
                    const SizedBox(height: 4),
                    Text(
                      item.$3,
                      style: TextStyle(
                        color: selected ? Colors.white : CockpitColors.text,
                        fontSize: 14,
                      ),
                    ),
                  ],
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
  const _AppDock({required this.controller});

  final CockpitController controller;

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

    return Container(
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
                width: 92,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: missingBrave
                        ? CockpitColors.soulRed
                        : const Color(0xFF1F5F8B),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                    textStyle: const TextStyle(
                      fontSize: 16,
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
            width: 92,
            child: OutlinedButton(
              onPressed: () => _editDock(context),
              child: const Text('新增'),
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
                height: 360,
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
