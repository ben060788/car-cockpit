import 'package:material_ui/material_ui.dart';

import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';

class MusicPanel extends StatelessWidget {
  const MusicPanel({super.key, required this.controller, this.compact = false});

  final CockpitController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final media = controller.nowPlaying;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 8 : 12),
      decoration: BoxDecoration(
        color: CockpitColors.panelAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('音樂', style: TextStyle(color: CockpitColors.cyan, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            media.hasSession
                ? (media.title.isEmpty ? '未知曲名' : media.title)
                : media.message,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            media.hasSession
                ? [
                    if (media.artist.isNotEmpty) media.artist,
                    if (media.appName.isNotEmpty) media.appName,
                    media.isPlaying ? '播放中' : '暫停',
                  ].join(' · ')
                : '可控制已安裝的音樂 App 或藍牙媒體',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: CockpitColors.muted, fontSize: 13),
          ),
          if (!media.permissionGranted) ...[
            const SizedBox(height: 4),
            Text(
              '需要「通知存取」權限，才能顯示 KKBOX、Spotify 等 App 或藍牙媒體的曲名。Android 9 請到系統設定開啟本 App 的通知存取。',
              style: TextStyle(
                color: CockpitColors.amber,
                fontSize: compact ? 12 : 13,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: controller.native.openNotificationAccessSettings,
                child: const Text('開啟通知存取設定'),
              ),
            ),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                iconSize: 36,
                color: Colors.white,
                onPressed: controller.mediaPrevious,
                icon: const Icon(Icons.skip_previous),
              ),
              IconButton(
                iconSize: 44,
                color: CockpitColors.amber,
                onPressed: controller.mediaPlayPause,
                icon: Icon(media.isPlaying ? Icons.pause_circle : Icons.play_circle),
              ),
              IconButton(
                iconSize: 36,
                color: Colors.white,
                onPressed: controller.mediaNext,
                icon: const Icon(Icons.skip_next),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
