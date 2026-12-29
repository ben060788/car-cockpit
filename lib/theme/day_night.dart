enum ThemePreference { auto, light, dark }

/// Asia/Taipei is UTC+8 all year. Daytime is 06:00 inclusive until 18:00.
DateTime taipeiTime([DateTime? now]) {
  final utc = (now ?? DateTime.now()).toUtc();
  return utc.add(const Duration(hours: 8));
}

bool taipeiIsDaytime([DateTime? now]) {
  final local = taipeiTime(now);
  final minutes = local.hour * 60 + local.minute;
  return minutes >= 6 * 60 && minutes < 18 * 60;
}

bool resolveLightTheme(ThemePreference preference, [DateTime? now]) {
  switch (preference) {
    case ThemePreference.light:
      return true;
    case ThemePreference.dark:
      return false;
    case ThemePreference.auto:
      return taipeiIsDaytime(now);
  }
}

/// Status-bar label for the night HUD button. Light mode must not say 夜間.
String statusPeriodLabel(bool lightTheme) => lightTheme ? '日間' : '夜間';

String themePreferenceLabel(ThemePreference preference) {
  switch (preference) {
    case ThemePreference.auto:
      return '自動（台北時間 06:00–18:00 淺色）';
    case ThemePreference.light:
      return '永遠淺色';
    case ThemePreference.dark:
      return '永遠深色';
  }
}
