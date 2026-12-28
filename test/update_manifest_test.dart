import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/services/update_service.dart';

void main() {
  test('update manifest parses version and apk url', () {
    final manifest = UpdateManifest.parse('''
      {
        "versionCode": 5,
        "versionName": "1.2.1",
        "apkUrl": "https://example.com/mazda3-cockpit.apk"
      }
    ''');
    expect(manifest.versionCode, 5);
    expect(manifest.versionName, '1.2.1');
    expect(manifest.apkUrl, 'https://example.com/mazda3-cockpit.apk');
  });

  test('update manifest rejects a non-http apk url', () {
    expect(
      () => UpdateManifest.parse('''
        {
          "versionCode": 5,
          "versionName": "1.2.1",
          "apkUrl": "file:///tmp/mazda3-cockpit.apk"
        }
      '''),
      throwsA(isA<UpdateException>()),
    );
  });
}
