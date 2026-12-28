import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

  test('github release prefers the named cockpit apk', () {
    final manifest = UpdateManifest.fromGithubRelease({
      'tag_name': 'v1.2.1',
      'body': 'versionCode: 5',
      'assets': [
        {
          'name': 'other.apk',
          'browser_download_url':
              'https://github.com/dxcncccteam/mazda3-cockpit/releases/download/v1.2.1/other.apk',
        },
        {
          'name': 'mazda3-cockpit.apk',
          'browser_download_url':
              'https://github.com/dxcncccteam/mazda3-cockpit/releases/download/v1.2.1/mazda3-cockpit.apk',
        },
      ],
    });
    expect(manifest.versionCode, 5);
    expect(manifest.versionName, '1.2.1');
    expect(manifest.apkUrl, contains('mazda3-cockpit.apk'));
  });

  test('github release falls back to apk asset and versionCode in notes', () {
    final manifest = UpdateManifest.fromGithubRelease({
      'tag_name': 'v1.2.1',
      'body': 'versionCode: 5',
      'assets': [
        {
          'name': 'mazda3-cockpit.apk',
          'browser_download_url':
              'https://github.com/dxcncccteam/mazda3-cockpit/releases/download/v1.2.1/mazda3-cockpit.apk',
        },
      ],
    });
    expect(manifest.versionCode, 5);
    expect(manifest.versionName, '1.2.1');
    expect(manifest.apkUrl, contains('mazda3-cockpit.apk'));
  });

  test('github latest release reads update.json when present', () async {
    final client = MockClient((request) async {
      if (request.url.toString() == UpdateService.githubLatestReleaseUrl) {
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.2.1',
            'body': 'ignored',
            'assets': [
              {
                'name': 'update.json',
                'browser_download_url':
                    'https://github.com/dxcncccteam/mazda3-cockpit/releases/download/v1.2.1/update.json',
              },
              {
                'name': 'mazda3-cockpit.apk',
                'browser_download_url':
                    'https://github.com/dxcncccteam/mazda3-cockpit/releases/download/v1.2.1/mazda3-cockpit.apk',
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('update.json')) {
        return http.Response(
          jsonEncode({
            'versionCode': 5,
            'versionName': '1.2.1',
            'apkUrl':
                'https://github.com/dxcncccteam/mazda3-cockpit/releases/download/v1.2.1/mazda3-cockpit.apk',
          }),
          200,
        );
      }
      return http.Response('missing', 404);
    });

    final manifest = await UpdateService(client: client).fetchGithubLatest();
    expect(manifest.versionCode, 5);
    expect(manifest.versionName, '1.2.1');
    expect(manifest.apkUrl, contains('mazda3-cockpit.apk'));
  });

  test('github latest release reports when no release exists', () async {
    final client = MockClient((request) async => http.Response('missing', 404));
    expect(
      () => UpdateService(client: client).fetchGithubLatest(),
      throwsA(
        isA<UpdateException>().having(
          (error) => error.message,
          'message',
          contains('還沒有可下載的 Release'),
        ),
      ),
    );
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
