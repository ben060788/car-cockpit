import 'package:material_ui/material_ui.dart';

import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'speed_hud.dart';

class NightHud extends StatelessWidget {
  const NightHud({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final time =
        '${controller.now.hour.toString().padLeft(2, '0')}:${controller.now.minute.toString().padLeft(2, '0')}';
    final title = controller.nowPlaying.hasSession
        ? (controller.nowPlaying.title.isEmpty ? '未知曲名' : controller.nowPlaying.title)
        : '目前沒有曲名';
    return ColoredBox(
      color: Colors.black,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  const Text(
                    '夜間模式',
                    style: TextStyle(color: CockpitColors.muted, fontSize: 16),
                  ),
                  const Spacer(),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () => controller.setNightMode(false),
                      child: const Text('離開夜間'),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          child: Text(
                            time,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 92,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      child: DigitalSpeedCard(controller: controller, large: true),
                    ),
                  ],
                ),
              ),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CockpitColors.cyan,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
