import 'package:material_ui/material_ui.dart';

import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'layout_metrics.dart';

class MusicPanel extends StatelessWidget {
  const MusicPanel({super.key, required this.controller, this.compact = false});

  final CockpitController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final media = controller.nowPlaying;
    final layout = CockpitLayout.of(context);
    final tight = compact || layout.short;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(layout.short ? 2 : (tight ? 6 : 12)),
      decoration: BoxDecoration(
        color: CockpitColors.panelAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: compact && layout.short ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Text('音樂', style: TextStyle(color: CockpitColors.cyan, fontSize: 14)),
          const SizedBox(height: 2),
          Text(
            media.hasSession
                ? (media.title.isEmpty ? '未知曲名' : media.title)
                : media.message,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: CockpitColors.text,
              fontSize: tight ? 14 : 18,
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
                : '可控制音樂 App 或藍牙媒體',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: CockpitColors.muted, fontSize: 12),
          ),
          if (!media.permissionGranted) ...[
            const SizedBox(height: 2),
            Text(
              tight
                  ? '顯示曲名需要通知存取權限'
                  : '需要「通知存取」權限，才能顯示 KKBOX、Spotify 等 App 或藍牙媒體的曲名。Android 9 請到系統設定開啟本 App 的通知存取。',
              maxLines: tight ? 2 : 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: CockpitColors.amber,
                fontSize: tight ? 11 : 13,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  minimumSize: Size(48, layout.short ? 28 : 48),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: controller.native.openNotificationAccessSettings,
                child: const Text('開啟通知存取設定'),
              ),
            ),
          ],
          if (compact && layout.short) const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _MusicButton(
                tooltip: '上一首',
                icon: Icons.skip_previous,
                color: CockpitColors.text,
                onPressed: controller.mediaPrevious,
              ),
              _MusicButton(
                tooltip: media.isPlaying ? '暫停' : '播放',
                icon: media.isPlaying ? Icons.pause_circle : Icons.play_circle,
                color: CockpitColors.amber,
                iconSize: layout.short ? 32 : 40,
                onPressed: controller.mediaPlayPause,
              ),
              _MusicButton(
                tooltip: '下一首',
                icon: Icons.skip_next,
                color: CockpitColors.text,
                onPressed: controller.mediaNext,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MusicButton extends StatelessWidget {
  const _MusicButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.iconSize = 32,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        iconSize: iconSize,
        color: color,
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    );
  }
}
