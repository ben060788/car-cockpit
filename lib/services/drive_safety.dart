/// Video is blocked once GPS speed reaches this threshold.
const double movingSpeedKmh = 5;

/// If GPS is missing, video stays blocked until the driver confirms the car
/// is parked. A later GPS fix that shows motion still hides the video.
class DriveSafety {
  const DriveSafety({
    required this.speedKmh,
    required this.gpsAvailable,
    required this.parkedConfirmed,
  });

  final double? speedKmh;
  final bool gpsAvailable;
  final bool parkedConfirmed;

  bool get isMoving {
    final speed = speedKmh;
    return speed != null && speed >= movingSpeedKmh;
  }

  bool get videoAllowed {
    if (isMoving) {
      return false;
    }
    if (gpsAvailable && speedKmh != null) {
      return true;
    }
    return parkedConfirmed;
  }

  String get blockReason {
    if (isMoving) {
      return '行駛中無法觀看影片，請先停車';
    }
    if (!videoAllowed) {
      return '目前沒有可靠的時速資料，請確認車輛已停妥後再播放';
    }
    return '';
  }
}
