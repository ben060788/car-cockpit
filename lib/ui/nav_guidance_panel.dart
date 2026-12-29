import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../nav/nav_guidance.dart';
import '../theme/cockpit_theme.dart';
import 'layout_metrics.dart';

class NavGuidanceCard extends StatelessWidget {
  const NavGuidanceCard({
    super.key,
    required this.guidance,
    this.compact = false,
  });

  final NavGuidance guidance;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final layout = CockpitLayout.of(context);
    final iconSize = compact
        ? (layout.short ? 22.0 : 28.0)
        : (layout.short ? 40.0 : 56.0);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? (layout.short ? 2 : 4) : 8,
      ),
      decoration: BoxDecoration(
        color: CockpitColors.panelAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CockpitColors.line),
      ),
      child: Row(
        children: [
          _ManeuverIcon(guidance: guidance, size: iconSize),
          SizedBox(width: compact ? 8 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  [
                    if (guidance.distanceText.isNotEmpty) guidance.distanceText,
                    if (guidance.instruction.isNotEmpty) guidance.instruction,
                    if (compact &&
                        layout.short &&
                        guidance.street.isNotEmpty)
                      guidance.street,
                  ].join('  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: CockpitColors.text,
                    fontSize: compact ? 14 : (layout.short ? 16 : 22),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if ((!compact || guidance.street.isNotEmpty) &&
                    !(compact && layout.short))
                  Text(
                    guidance.street.isNotEmpty
                        ? guidance.street
                        : (guidance.detail.isNotEmpty
                            ? guidance.detail
                            : guidance.appName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CockpitColors.cyan,
                      fontSize: compact ? 12 : 15,
                    ),
                  ),
              ],
            ),
          ),
          if (guidance.etaText.isNotEmpty || guidance.remainingText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (guidance.etaText.isNotEmpty)
                    Text(
                      guidance.etaText,
                      style: TextStyle(
                        color: CockpitColors.amber,
                        fontWeight: FontWeight.w700,
                        fontSize: compact ? 12 : 16,
                      ),
                    ),
                  if (guidance.remainingText.isNotEmpty)
                    Text(
                      guidance.remainingText,
                      style: TextStyle(
                        color: CockpitColors.muted,
                        fontSize: compact ? 11 : 13,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ManeuverIcon extends StatelessWidget {
  const _ManeuverIcon({required this.guidance, required this.size});

  final NavGuidance guidance;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bytes = guidance.iconPng;
    if (bytes != null && bytes.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          Uint8List.fromList(bytes),
          width: size,
          height: size,
          fit: BoxFit.contain,
          gaplessPlayback: true,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: CockpitColors.selected,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        _fallbackIcon(guidance.instruction),
        color: CockpitColors.soulRed,
        size: size * 0.7,
      ),
    );
  }

  IconData _fallbackIcon(String instruction) {
    if (instruction.contains('右')) {
      return Icons.turn_right;
    }
    if (instruction.contains('左')) {
      return Icons.turn_left;
    }
    if (instruction.contains('迴') || instruction.contains('回轉')) {
      return Icons.u_turn_left;
    }
    if (instruction.contains('出口') || instruction.contains('交流道')) {
      return Icons.fork_right;
    }
    return Icons.navigation;
  }
}
