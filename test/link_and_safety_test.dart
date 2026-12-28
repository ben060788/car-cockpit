import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/services/drive_safety.dart';
import 'package:mazda3_cockpit/services/link_parser.dart';

void main() {
  test('parses YouTube and direct video links', () {
    final youtube = parseVideoLink('https://youtu.be/dQw4w9WgXcQ');
    expect(youtube.isYoutube, isTrue);
    expect(youtube.youtubeId, 'dQw4w9WgXcQ');

    final direct = parseVideoLink('https://cdn.example.com/clip.mp4');
    expect(direct.isDirectVideo, isTrue);
  });

  test('rejects non-http links', () {
    expect(
      () => parseVideoLink('javascript:alert(1)'),
      throwsA(isA<LinkParseException>()),
    );
  });

  test('video is blocked while moving', () {
    const moving = DriveSafety(
      speedKmh: 12,
      gpsAvailable: true,
      parkedConfirmed: true,
    );
    expect(moving.videoAllowed, isFalse);

    const parked = DriveSafety(
      speedKmh: 0,
      gpsAvailable: true,
      parkedConfirmed: false,
    );
    expect(parked.videoAllowed, isTrue);

    const noGps = DriveSafety(
      speedKmh: null,
      gpsAvailable: false,
      parkedConfirmed: false,
    );
    expect(noGps.videoAllowed, isFalse);
  });
}
