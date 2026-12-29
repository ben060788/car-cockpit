import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/nav/nav_guidance.dart';

void main() {
  test('parses Google Maps style distance and arrival text', () {
    final parsed = parseNavNotificationText(
      title: '180 公尺 · 右轉進入忠孝東路四段',
      text: '12 分鐘 · 4.6 公里 · 抵達 09:24',
    );
    expect(parsed.distanceText, contains('180'));
    expect(parsed.instruction, contains('右轉'));
    expect(parsed.street, contains('忠孝東路'));
    expect(parsed.etaText, contains('09:24'));
  });

  test('falls back to raw notification text', () {
    final guidance = NavGuidance.fromMap({
      'active': true,
      'permissionGranted': true,
      'packageName': 'com.kingwaytek.naviking',
      'appName': '導航王',
      'title': '前方路口右轉',
      'text': '350 公尺',
    });
    expect(guidance.active, isTrue);
    expect(guidance.instruction, contains('右轉'));
    expect(guidance.distanceText, contains('350'));
    expect(looksLikeNavPackage('com.kingwaytek.naviking', '導航王'), isTrue);
  });
}
