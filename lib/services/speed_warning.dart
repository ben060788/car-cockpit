const speedLimitChoices = <int>[0, 60, 90, 110];

enum SpeedAlertLevel { none, amber, red }

SpeedAlertLevel speedAlertLevel({
  required double? speedKmh,
  required int limitKmh,
}) {
  if (speedKmh == null || limitKmh <= 0 || speedKmh <= limitKmh) {
    return SpeedAlertLevel.none;
  }
  if (speedKmh >= limitKmh + 10) {
    return SpeedAlertLevel.red;
  }
  return SpeedAlertLevel.amber;
}

String speedLimitLabel(int limitKmh) {
  if (limitKmh <= 0) {
    return '關閉';
  }
  return '$limitKmh km/h';
}
