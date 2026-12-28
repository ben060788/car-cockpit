import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/speed_warning.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'layout_metrics.dart';
import 'map_panel.dart';
import 'music_panel.dart';

class BluetoothPage extends StatelessWidget {
  const BluetoothPage({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: '藍牙',
      actions: [
        FilledButton(
          onPressed: controller.refreshBluetooth,
          child: const Text('重新整理'),
        ),
        FilledButton(
          onPressed: controller.scanning ? controller.stopScan : controller.startScan,
          child: Text(controller.scanning ? '停止搜尋' : '搜尋附近裝置'),
        ),
        OutlinedButton(
          onPressed: controller.native.openBluetoothSettings,
          child: const Text('系統藍牙設定'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            controller.bluetoothMessage,
            style: TextStyle(
              color: controller.bluetoothEnabled ? CockpitColors.good : CockpitColors.warn,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          const Text('已配對裝置', style: TextStyle(color: CockpitColors.cyan, fontSize: 16)),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: ListView(
              children: [
                if (controller.bonded.isEmpty)
                  const ListTile(title: Text('目前沒有已配對裝置')),
                ...controller.bonded.map((device) => _DeviceTile(
                      device: device,
                      onPair: null,
                      onConnect: () => controller.connect(device.address),
                    )),
                const SizedBox(height: 8),
                const Text('附近裝置', style: TextStyle(color: CockpitColors.cyan, fontSize: 16)),
                if (controller.nearby.isEmpty)
                  const ListTile(title: Text('尚未發現附近裝置')),
                ...controller.nearby.map((device) => _DeviceTile(
                      device: device,
                      onPair: device.bonded ? null : () => controller.pair(device.address),
                      onConnect: () => controller.connect(device.address),
                    )),
              ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.onPair,
    required this.onConnect,
  });

  final BluetoothDeviceInfo device;
  final VoidCallback? onPair;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(device.name, style: const TextStyle(fontSize: 18)),
      subtitle: Text(
        '${device.address}${device.connected ? '  ·  已連線' : ''}${device.bonded ? '  ·  已配對' : ''}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onPair != null)
            TextButton(onPressed: onPair, child: const Text('配對')),
          TextButton(onPressed: onConnect, child: const Text('連線')),
        ],
      ),
    );
  }
}

class NavigationPage extends StatelessWidget {
  const NavigationPage({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final gps = controller.gps;
    final maps = controller.installedApps.where((app) {
      return app.packageName.contains('maps') ||
          app.label.contains('地圖') ||
          app.label.toLowerCase().contains('maps');
    }).toList();
    return _Panel(
      title: '導航',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            gps == null
                ? controller.gpsStatus
                : '緯度 ${gps.latitude.toStringAsFixed(5)}   經度 ${gps.longitude.toStringAsFixed(5)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 6),
          Expanded(child: MapPanel(controller: controller)),
          if (maps.isNotEmpty) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: maps
                    .map(
                      (app) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilledButton(
                          onPressed: () => controller.launchApp(app.packageName),
                          child: Text(app.label),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class MusicPage extends StatelessWidget {
  const MusicPage({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final musicApps = controller.installedApps.where((app) {
      final label = app.label.toLowerCase();
      return label.contains('音樂') ||
          label.contains('music') ||
          label.contains('kkbox') ||
          label.contains('spotify') ||
          label.contains('radio') ||
          app.packageName.contains('kkbox') ||
          app.packageName.contains('spotify');
    }).toList();
    return _Panel(
      title: '音樂',
      actions: [
        OutlinedButton(
          onPressed: () => controller.setPage(CockpitPage.bluetooth),
          child: const Text('藍牙連線'),
        ),
      ],
      child: ListView(
        children: [
          MusicPanel(controller: controller),
          const SizedBox(height: 8),
          Text(controller.bluetoothMessage, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          const Text('已安裝的音樂應用', style: TextStyle(color: CockpitColors.cyan)),
          const SizedBox(height: 8),
          if (musicApps.isEmpty)
            const Text('這台裝置沒有偵測到音樂應用', style: TextStyle(color: CockpitColors.muted)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: musicApps
                .map(
                  (app) => FilledButton(
                    onPressed: () => controller.launchApp(app.packageName),
                    child: Text(app.label),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: '設定',
      child: Material(
        color: Colors.transparent,
        child: ListView(
        key: const Key('settings-list'),
        children: [
          ListTile(
            title: const Text('車型名稱'),
            subtitle: Text(controller.vehicleName),
            trailing: FilledButton(
              onPressed: () => _editVehicleName(context, controller),
              child: const Text('修改'),
            ),
          ),
          ListTile(
            title: const Text('目前版本'),
            subtitle: Text(
              controller.versionName.isEmpty
                  ? '未知'
                  : '${controller.versionName}（${controller.versionCode}）',
            ),
          ),
          ListTile(
            title: const Text('更新來源'),
            subtitle: Text(
              controller.updateManifestUrl.isEmpty
                  ? 'GitHub：ben060788/car-cockpit 的最新 Release'
                  : controller.updateManifestUrl,
            ),
            trailing: FilledButton(
              onPressed: () => _editUpdateUrl(context, controller),
              child: const Text('設定'),
            ),
          ),
          ListTile(
            title: const Text('檢查更新'),
            subtitle: Text(controller.updateStatus),
            trailing: FilledButton(
              onPressed: controller.updateBusy
                  ? null
                  : () => controller.checkForUpdate(userInitiated: true),
              child: const Text('立即檢查'),
            ),
          ),
          ListTile(
            title: const Text('車機系統'),
            subtitle: Text(
              controller.androidSdk == null
                  ? '目前不是 Android 車機環境'
                  : 'Android API ${controller.androidSdk}',
            ),
          ),
          ListTile(
            title: const Text('定位'),
            subtitle: Text(controller.gpsStatus),
          ),
          ListTile(
            title: const Text('音樂通知存取'),
            subtitle: Text(
              controller.nowPlaying.permissionGranted
                  ? '已開啟，可顯示正在播放的曲名'
                  : '尚未開啟。需要這項權限才能顯示音樂 App 或藍牙媒體的曲名。',
            ),
            trailing: FilledButton(
              onPressed: controller.native.openNotificationAccessSettings,
              child: const Text('開啟設定'),
            ),
          ),
          ListTile(
            title: const Text('天氣城市備援'),
            subtitle: Text(controller.manualCity),
          ),
          SwitchListTile(
            title: const Text('收到連結時預設用 Brave 開啟'),
            value: controller.preferBrave,
            onChanged: controller.setPreferBrave,
          ),
          ListTile(
            title: const Text('時速顯示'),
            subtitle: Text(
              controller.speedDisplayMode == SpeedDisplayMode.tape ? '航空時速帶' : '大型數字時速',
            ),
            trailing: FilledButton(
              onPressed: () => controller.setSpeedDisplayMode(
                controller.speedDisplayMode == SpeedDisplayMode.tape
                    ? SpeedDisplayMode.digital
                    : SpeedDisplayMode.tape,
              ),
              child: const Text('切換'),
            ),
          ),
          ListTile(
            title: const Text('自訂速限'),
            subtitle: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final choice in speedLimitChoices)
                  SizedBox(
                    height: 48,
                    child: ChoiceChip(
                      label: Text(speedLimitLabel(choice)),
                      selected: controller.speedLimitKmh == choice,
                      onSelected: (_) => controller.setSpeedLimitKmh(choice),
                    ),
                  ),
              ],
            ),
          ),
          SwitchListTile(
            title: const Text('超速時播放提示音'),
            value: controller.speedWarningSound,
            onChanged: controller.setSpeedWarningSound,
          ),
          ListTile(
            title: const Text('停車位置'),
            subtitle: Text(
              controller.parkingSpot == null
                  ? '尚未記住車位'
                  : '${controller.parkingSpot!.latitude.toStringAsFixed(5)}, ${controller.parkingSpot!.longitude.toStringAsFixed(5)}',
            ),
            trailing: FilledButton(
              onPressed: () => controller.rememberParking(),
              child: const Text('記住車位'),
            ),
          ),
          ListTile(
            title: const Text('Brave 瀏覽器'),
            subtitle: Text(controller.braveInstalled ? '已安裝' : '尚未安裝'),
          ),
          ListTile(
            title: const Text('手機傳送 PIN'),
            subtitle: Text(controller.pin, style: const TextStyle(fontSize: 24)),
            trailing: FilledButton(
              onPressed: controller.regeneratePin,
              child: const Text('重新產生'),
            ),
          ),
          ListTile(
            title: const Text('手機傳送網址'),
            subtitle: Text(
              controller.receiverUrls.isEmpty
                  ? '尚無區網位址'
                  : controller.receiverUrls.join('\n'),
            ),
          ),
          const ListTile(
            title: Text('行駛安全'),
            subtitle: Text('時速達到 5 km/h 時會隱藏影片畫面，但音樂與影片聲音會繼續。Brave 在背景是否繼續出聲，取決於瀏覽器本身。若沒有 GPS，需先確認已停車才會顯示畫面。'),
          ),
        ],
        ),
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

Future<void> _editUpdateUrl(
  BuildContext context,
  CockpitController controller,
) async {
  final textController = TextEditingController(text: controller.updateManifestUrl);
  final result = await showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: CockpitColors.panel,
        title: const Text('更新來源'),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '留空則檢查 GitHub 最新 Release',
          ),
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
    await controller.setUpdateManifestUrl(result);
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child, this.actions = const []});

  final String title;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final layout = CockpitLayout.of(context);
    return Container(
      decoration: cockpitPanelDecoration(),
      padding: EdgeInsets.all(layout.short ? 8 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  color: CockpitColors.cyan,
                  fontSize: layout.short ? 16 : 22,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: actions),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: layout.short ? 4 : 8),
          Expanded(child: child),
        ],
      ),
    );
  }
}
