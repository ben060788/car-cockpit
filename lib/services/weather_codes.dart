String weatherLabel(int code) {
  if (code == 0) return '晴朗';
  if (code == 1) return '大致晴朗';
  if (code == 2) return '局部多雲';
  if (code == 3) return '陰天';
  if (code == 45 || code == 48) return '有霧';
  if (code >= 51 && code <= 57) return '毛毛雨';
  if (code >= 61 && code <= 67) return '下雨';
  if (code >= 71 && code <= 77) return '下雪';
  if (code >= 80 && code <= 82) return '陣雨';
  if (code >= 85 && code <= 86) return '陣雪';
  if (code >= 95) return '雷雨';
  return '天氣代碼 $code';
}

String weatherGlyph(int code) {
  if (code == 0 || code == 1) return '☀';
  if (code == 2) return '⛅';
  if (code == 3) return '☁';
  if (code == 45 || code == 48) return '🌫';
  if (code >= 51 && code <= 67) return '🌧';
  if (code >= 71 && code <= 86) return '❄';
  if (code >= 95) return '⛈';
  return '☁';
}
