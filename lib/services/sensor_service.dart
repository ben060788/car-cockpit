import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

import '../models/models.dart';

class SensorService {
  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<MagnetometerEvent>? _magSub;

  Attitude? attitude;
  double? magneticHeadingDeg;
  bool accelerometerAvailable = false;
  bool magnetometerAvailable = false;

  final _controller = StreamController<void>.broadcast();
  Stream<void> get changes => _controller.stream;

  Future<void> start() async {
    try {
      _accelSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (event) {
          accelerometerAvailable = true;
          final ax = event.x;
          final ay = event.y;
          final az = event.z;
          final roll = math.atan2(ay, az) * 180 / math.pi;
          final pitch = math.atan2(-ax, math.sqrt(ay * ay + az * az)) * 180 / math.pi;
          attitude = Attitude(pitchDeg: pitch, rollDeg: roll);
          _controller.add(null);
        },
        onError: (_) {
          accelerometerAvailable = false;
          attitude = null;
        },
      );
    } catch (_) {
      accelerometerAvailable = false;
      attitude = null;
    }

    try {
      _magSub = magnetometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (event) {
          magnetometerAvailable = true;
          var heading = math.atan2(event.y, event.x) * 180 / math.pi;
          if (heading < 0) {
            heading += 360;
          }
          magneticHeadingDeg = heading;
          _controller.add(null);
        },
        onError: (_) {
          magnetometerAvailable = false;
          magneticHeadingDeg = null;
        },
      );
    } catch (_) {
      magnetometerAvailable = false;
    }
  }

  Future<void> dispose() async {
    await _accelSub?.cancel();
    await _magSub?.cancel();
    await _controller.close();
  }
}
