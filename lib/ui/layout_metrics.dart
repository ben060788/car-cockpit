import 'package:material_ui/material_ui.dart';

class CockpitLayout {
  const CockpitLayout(this.size);

  factory CockpitLayout.of(BuildContext context) {
    return CockpitLayout(MediaQuery.sizeOf(context));
  }

  final Size size;

  bool get short => size.height < 430;
  bool get compact => short || size.width < 980 || size.height < 560;

  double get pad => short ? 4 : 8;
  double get gap => short ? 4 : 8;
  double get statusHeight => short ? 48 : 52;
  double get dockHeight => short ? 60 : 84;
  double get navWidth => short ? 56 : (compact ? 76 : 88);
  double get tapeWidth => short ? 0 : (compact ? 68 : 92);
  double get speedWidth => short ? 86 : (compact ? 108 : 128);
  double get altitudeWidth => short ? 82 : (compact ? 88 : tapeWidth);
  double get weatherWidth => short ? 142 : (compact ? 200 : 250);
  double get navIconSize => short ? 20 : 24;
  double get navLabelSize => short ? 10 : 14;
  bool get showNavLabels => !short && size.height >= 560;
  bool get scrollNav => short || size.height < 560;
  double get touch => 48;
}
