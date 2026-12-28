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

  /// Picture stays hidden while moving. Audio may continue.
  bool get pictureAllowed => videoAllowed;

  String get blockReason {
    if (isMoving) {
      return '行駛中已隱藏影片畫面，聲音會繼續播放';
    }
    if (!videoAllowed) {
      return '目前沒有可靠的時速資料，請確認車輛已停妥後再顯示影片';
    }
    return '';
  }
}
