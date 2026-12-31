import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/theme/day_night.dart';

void main() {
  test('Taipei daytime starts at 06:00 and night starts at 18:00', () {
    expect(taipeiIsDaytime(DateTime.utc(2026, 12, 28, 21, 59)), isFalse); // 05:59
    expect(taipeiIsDaytime(DateTime.utc(2026, 12, 28, 22, 0)), isTrue); // 06:00
    expect(taipeiIsDaytime(DateTime.utc(2026, 12, 29, 9, 59)), isTrue); // 17:59
    expect(taipeiIsDaytime(DateTime.utc(2026, 12, 29, 10, 0)), isFalse); // 18:00
  });

  test('theme override ignores the clock', () {
    final night = DateTime.utc(2026, 12, 29, 12);
    expect(resolveLightTheme(ThemePreference.auto, night), isFalse);
    expect(resolveLightTheme(ThemePreference.light, night), isTrue);
    expect(resolveLightTheme(ThemePreference.dark, night), isFalse);
  });

  test('status bar says 日間 in light mode and 夜間 in dark mode', () {
    expect(statusPeriodLabel(true), '日間');
    expect(statusPeriodLabel(false), '夜間');
  });

  test('status clock uses Taipei date, weekday, and time', () {
    final instant = DateTime.utc(2026, 12, 31, 2, 39);
    expect(statusClockLabel(instant, short: false), '2026/12/31 週四 10:39');
    expect(statusClockLabel(instant, short: true), '12/31 週四 10:39');
  });
}
