class NavGuidance {
  const NavGuidance({
    required this.active,
    required this.permissionGranted,
    required this.packageName,
    required this.appName,
    required this.instruction,
    required this.street,
    required this.distanceText,
    required this.etaText,
    required this.remainingText,
    required this.detail,
    required this.message,
    this.iconPng,
  });

  final bool active;
  final bool permissionGranted;
  final String packageName;
  final String appName;
  final String instruction;
  final String street;
  final String distanceText;
  final String etaText;
  final String remainingText;
  final String detail;
  final String message;
  final List<int>? iconPng;

  factory NavGuidance.idle({
    required bool permissionGranted,
    String message = '目前沒有進行中的導航',
  }) {
    return NavGuidance(
      active: false,
      permissionGranted: permissionGranted,
      packageName: '',
      appName: '',
      instruction: '',
      street: '',
      distanceText: '',
      etaText: '',
      remainingText: '',
      detail: '',
      message: message,
    );
  }

  factory NavGuidance.fromMap(Map<String, dynamic> map) {
    final rawIcon = map['iconPng'];
    List<int>? icon;
    if (rawIcon is List) {
      icon = rawIcon.whereType<int>().toList();
    }
    final title = map['title'] as String? ?? '';
    final text = map['text'] as String? ?? '';
    final subText = map['subText'] as String? ?? '';
    final bigText = map['bigText'] as String? ?? '';
    final parsed = parseNavNotificationText(
      title: title,
      text: text,
      subText: subText,
      bigText: bigText,
    );
    final active = map['active'] == true;
    return NavGuidance(
      active: active,
      permissionGranted: map['permissionGranted'] == true,
      packageName: map['packageName'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
      instruction: (map['instruction'] as String?)?.trim().isNotEmpty == true
          ? map['instruction'] as String
          : (active ? parsed.instruction : ''),
      street: (map['street'] as String?)?.trim().isNotEmpty == true
          ? map['street'] as String
          : (active ? parsed.street : ''),
      distanceText: (map['distanceText'] as String?)?.trim().isNotEmpty == true
          ? map['distanceText'] as String
          : (active ? parsed.distanceText : ''),
      etaText: (map['etaText'] as String?)?.trim().isNotEmpty == true
          ? map['etaText'] as String
          : (active ? parsed.etaText : ''),
      remainingText: (map['remainingText'] as String?)?.trim().isNotEmpty == true
          ? map['remainingText'] as String
          : (active ? parsed.remainingText : ''),
      detail: map['detail'] as String? ??
          [title, text].where((item) => item.trim().isNotEmpty).join(' · '),
      message: map['message'] as String? ?? '',
      iconPng: icon == null || icon.isEmpty ? null : icon,
    );
  }

  String get compactLine {
    final parts = <String>[
      if (distanceText.isNotEmpty) distanceText,
      if (instruction.isNotEmpty) instruction,
      if (street.isNotEmpty && street != instruction) street,
    ];
    if (parts.isEmpty) {
      return detail.isNotEmpty ? detail : message;
    }
    return parts.join(' · ');
  }
}

const knownNavPackages = <String>{
  'com.google.android.apps.maps',
  'com.kingwaytek.naviking',
  'com.kingwaytek.naviking.telemetrics',
  'com.kingwaytek.naviking.std',
};

bool looksLikeNavPackage(String packageName, [String label = '']) {
  final pkg = packageName.toLowerCase();
  final name = label.toLowerCase();
  if (knownNavPackages.contains(packageName)) {
    return true;
  }
  return pkg.contains('kingwaytek') ||
      pkg.contains('naviking') ||
      pkg.contains('maps') ||
      name.contains('導航') ||
      name.contains('地圖') ||
      name.contains('maps');
}

final _distancePattern = RegExp(
  r'(\d+(?:[.,]\d+)?)\s*(公里|千米|公尺|米|km|m)(?![A-Za-z])',
  caseSensitive: false,
);
final _etaPattern = RegExp(
  r'(抵達|到达|到達|arrive|eta)[^\d]{0,6}(\d{1,2}:\d{2})|(\d{1,2}:\d{2})\s*(抵達|到达|到達)?',
  caseSensitive: false,
);
final _remainingPattern = RegExp(
  r'(剩餘|剩余|remaining)[^\d]{0,4}(\d+(?:[.,]\d+)?\s*(?:公里|千米|公尺|米|km|m)?)|(\d+\s*(?:分鐘|分|min))',
  caseSensitive: false,
);

class ParsedNavText {
  const ParsedNavText({
    required this.instruction,
    required this.street,
    required this.distanceText,
    required this.etaText,
    required this.remainingText,
  });

  final String instruction;
  final String street;
  final String distanceText;
  final String etaText;
  final String remainingText;
}

ParsedNavText parseNavNotificationText({
  required String title,
  required String text,
  String subText = '',
  String bigText = '',
}) {
  final lines = <String>[
    title,
    text,
    subText,
    bigText,
  ].map((item) => item.trim()).where((item) => item.isNotEmpty).toList();

  var distanceText = '';
  var etaText = '';
  var remainingText = '';
  final leftovers = <String>[];

  for (final line in lines) {
    final distance = _distancePattern.firstMatch(line);
    if (distance != null && distanceText.isEmpty) {
      distanceText = distance.group(0)!.replaceAll(',', '.');
    }
    final eta = _etaPattern.firstMatch(line);
    if (eta != null && etaText.isEmpty) {
      etaText = (eta.group(2) ?? eta.group(3) ?? '').trim();
      if (etaText.isNotEmpty) {
        etaText = '抵達 $etaText';
      }
    }
    final remaining = _remainingPattern.firstMatch(line);
    if (remaining != null && remainingText.isEmpty) {
      remainingText = remaining.group(0)!.trim();
    }

    final stripped = line
        .replaceAll(_distancePattern, ' ')
        .replaceAll(_etaPattern, ' ')
        .replaceAll(RegExp(r'[·•|]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (stripped.isNotEmpty &&
        !_isNoise(stripped) &&
        !leftovers.contains(stripped)) {
      leftovers.add(stripped);
    }
  }

  var instruction = leftovers.isEmpty ? title.trim() : leftovers.first;
  var street = '';
  final onto = RegExp(
    r'(?:進入|往|toward|towards|onto|on)\s*(.+)$',
    caseSensitive: false,
  ).firstMatch(instruction);
  if (onto != null) {
    street = onto.group(1)!.trim();
  } else if (leftovers.length > 1) {
    street = leftovers[1];
  }
  if (instruction.isEmpty) {
    instruction = text.trim().isNotEmpty ? text.trim() : '導航中';
  }
  return ParsedNavText(
    instruction: instruction,
    street: street,
    distanceText: distanceText,
    etaText: etaText,
    remainingText: remainingText,
  );
}

bool _isNoise(String value) {
  final lower = value.toLowerCase();
  return lower.contains('exit navigation') ||
      value.contains('結束導航') ||
      value.contains('停止導航');
}

NavGuidance sampleScreenshotGuidance() {
  return const NavGuidance(
    active: true,
    permissionGranted: true,
    packageName: 'com.google.android.apps.maps',
    appName: 'Google 地圖',
    instruction: '右轉',
    street: '忠孝東路四段',
    distanceText: '180 公尺',
    etaText: '抵達 09:24',
    remainingText: '剩餘 4.6 公里',
    detail: '180 公尺 · 右轉 · 忠孝東路四段',
    message: '範例導航指引',
  );
}
