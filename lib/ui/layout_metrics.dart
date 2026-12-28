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
  double get statusHeight => short ? 32 : 46;
  double get dockHeight => short ? 50 : 84;
  double get navWidth => short ? 54 : (compact ? 72 : 84);
  double get tapeWidth => short ? 0 : (compact ? 68 : 92);
  double get altitudeWidth => short ? 80 : tapeWidth;
  double get weatherWidth => short ? 156 : (compact ? 200 : 250);
  double get navIconSize => short ? 18 : 24;
  double get navLabelSize => short ? 10 : 14;
  bool get showNavLabels => !short;
}
