import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/models/models.dart';

void main() {
  test('now playing maps native media status', () {
    final playing = NowPlaying.fromMap({
      'permissionGranted': true,
      'hasSession': true,
      'isPlaying': true,
      'title': '夜曲',
      'artist': '測試歌手',
      'appName': 'KKBOX',
      'packageName': 'com.skysoft.kkbox.android',
      'message': '正在播放',
    });
    expect(playing.title, '夜曲');
    expect(playing.isPlaying, isTrue);
    expect(playing.permissionGranted, isTrue);
  });
}
