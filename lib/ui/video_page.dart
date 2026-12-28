import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/models.dart';
import '../services/link_parser.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'layout_metrics.dart';

class VideoPage extends StatefulWidget {
  const VideoPage({super.key, required this.controller});

  final CockpitController controller;

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  final _linkController = TextEditingController();
  VideoPlayerController? _video;
  WebViewController? _web;
  String? _loadedUrl;
  String? _playerError;

  CockpitController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    controller.addListener(_onController);
    _syncPlayer();
  }

  @override
  void dispose() {
    controller.removeListener(_onController);
    _video?.dispose();
    _linkController.dispose();
    super.dispose();
  }

  void _onController() {
    _syncPlayer();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _syncPlayer() async {
    if (!controller.inAppPlayerVisible) {
      return;
    }
    final url = controller.activeLink;
    if (url == null) {
      return;
    }
    if (url == _loadedUrl) {
      return;
    }
    _loadedUrl = url;
    _playerError = null;
    await _video?.dispose();
    _video = null;
    _web = null;

    final parsed = parseVideoLink(url);
    if (parsed.isYoutube) {
      if (defaultTargetPlatform != TargetPlatform.android) {
        _playerError = '內建 YouTube 播放僅支援車機 Android，請改用 Brave';
        if (mounted) setState(() {});
        return;
      }
      final web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..loadRequest(Uri.parse(youtubeEmbedUrl(parsed.youtubeId!)));
      _web = web;
      if (mounted) setState(() {});
      return;
    }
    if (parsed.isDirectVideo) {
      final video = VideoPlayerController.networkUrl(parsed.uri);
      try {
        await video.initialize();
        await video.play();
        _video = video;
      } catch (_) {
        await video.dispose();
        _playerError = '這個影片無法在內建播放器開啟，請改用 Brave';
      }
      if (mounted) setState(() {});
      return;
    }
    _playerError = '這個連結不是直接影片檔，請用 Brave 開啟';
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final safety = controller.safety;
    final layout = CockpitLayout.of(context);
    return Container(
      decoration: cockpitPanelDecoration(),
      padding: EdgeInsets.all(layout.short ? 6 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '影片',
            style: TextStyle(
              color: CockpitColors.cyan,
              fontSize: layout.short ? 16 : 22,
            ),
          ),
          if (!layout.short) ...[
            const SizedBox(height: 6),
            const Text(
              '手機請連上與車機相同的網路，開啟下方網址並輸入 PIN。預設會用 Brave 播放。',
              style: TextStyle(color: CockpitColors.muted, fontSize: 14),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            controller.receiverUrls.isEmpty
                ? '目前沒有可用的區網位址，請先連接 Wi-Fi 或熱點'
                : controller.receiverUrls.join('   '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: CockpitColors.amber,
              fontSize: layout.short ? 13 : 18,
            ),
          ),
          Text(
            'PIN：${controller.pin}',
            style: TextStyle(
              color: Colors.white,
              fontSize: layout.short ? 16 : 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (controller.receiverError != null)
            Text(controller.receiverError!, style: const TextStyle(color: CockpitColors.warn)),
          SizedBox(height: layout.short ? 4 : 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _linkController,
                  decoration: const InputDecoration(
                    hintText: '在車機直接輸入連結',
                    filled: true,
                    fillColor: Color(0xFF0C1A2A),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () => _open(VideoOpenMode.brave),
                  child: const Text('用 Brave 開啟'),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () => _open(VideoOpenMode.inApp),
                  child: const Text('內建播放'),
                ),
              ),
            ],
          ),
          if (controller.pendingLink != null) ...[
            const SizedBox(height: 6),
            Text(
              '待播連結：${controller.pendingLink}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: CockpitColors.text),
            ),
          ],
          SizedBox(height: layout.short ? 4 : 8),
          Expanded(child: _playerArea(safety.videoAllowed, safety.blockReason)),
        ],
      ),
    );
  }

  Widget _playerArea(bool allowed, String reason) {
    final playing = controller.inAppPlayerVisible && (_video != null || _web != null);
    if (!allowed && !playing) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(reason, style: const TextStyle(color: CockpitColors.warn, fontSize: 20)),
            const SizedBox(height: 12),
            if (!controller.safety.gpsAvailable || controller.gps?.speedKmh == null)
              FilledButton(
                onPressed: controller.confirmParked,
                child: const Text('我已停車，可以看影片'),
              ),
          ],
        ),
      );
    }
    if (!controller.inAppPlayerVisible) {
      return Center(
        child: Text(
          controller.braveInstalled
              ? '停車後可用 Brave 或內建播放器觀看'
              : '尚未安裝 Brave，可改用內建播放器',
          style: const TextStyle(color: CockpitColors.muted, fontSize: 18),
        ),
      );
    }
    if (_playerError != null) {
      return Center(
        child: Text(_playerError!, style: const TextStyle(color: CockpitColors.warn, fontSize: 18)),
      );
    }
    if (_web != null) {
      return _pictureGate(
        allowed: allowed,
        reason: reason,
        child: WebViewWidget(controller: _web!),
      );
    }
    final video = _video;
    if (video != null && video.value.isInitialized) {
      return Column(
        children: [
          Expanded(
            child: _pictureGate(
              allowed: allowed,
              reason: reason,
              child: Center(
                child: AspectRatio(
                  aspectRatio: video.value.aspectRatio == 0 ? 16 / 9 : video.value.aspectRatio,
                  child: VideoPlayer(video),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                iconSize: 40,
                onPressed: () {
                  if (video.value.isPlaying) {
                    video.pause();
                  } else {
                    video.play();
                  }
                  setState(() {});
                },
                icon: Icon(video.value.isPlaying ? Icons.pause : Icons.play_arrow),
              ),
            ],
          ),
        ],
      );
    }
    return const Center(child: CircularProgressIndicator());
  }

  Widget _pictureGate({
    required bool allowed,
    required String reason,
    required Widget child,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (!allowed)
          ColoredBox(
            color: CockpitColors.background,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '$reason\n播放位置會保留，停車後畫面會回來。',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: CockpitColors.warn, fontSize: 18),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _open(VideoOpenMode mode) async {
    final raw = _linkController.text.trim().isEmpty
        ? (controller.pendingLink ?? '')
        : _linkController.text;
    final error = await controller.submitLink(raw, mode: mode);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }
}
