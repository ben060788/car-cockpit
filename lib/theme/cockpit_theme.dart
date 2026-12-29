import 'package:material_ui/material_ui.dart';

class CockpitPalette {
  const CockpitPalette({
    required this.light,
    required this.background,
    required this.panel,
    required this.panelAlt,
    required this.panelDeep,
    required this.line,
    required this.cyan,
    required this.amber,
    required this.soulRed,
    required this.text,
    required this.muted,
    required this.good,
    required this.warn,
    required this.banner,
    required this.selected,
    required this.dockButton,
    required this.tapeFill,
    required this.tapeBox,
    required this.compassFill,
    required this.shadow,
    required this.highlight,
  });

  final bool light;
  final Color background;
  final Color panel;
  final Color panelAlt;
  final Color panelDeep;
  final Color line;
  final Color cyan;
  final Color amber;
  final Color soulRed;
  final Color text;
  final Color muted;
  final Color good;
  final Color warn;
  final Color banner;
  final Color selected;
  final Color dockButton;
  final Color tapeFill;
  final Color tapeBox;
  final Color compassFill;
  final Color shadow;
  final Color highlight;

  static const dark = CockpitPalette(
    light: false,
    background: Color(0xFF071018),
    panel: Color(0xFF102033),
    panelAlt: Color(0xFF17304A),
    panelDeep: Color(0xFF0C1B2C),
    line: Color(0xFF3D6F99),
    cyan: Color(0xFF7ED0FF),
    amber: Color(0xFFFFC857),
    soulRed: Color(0xFFC41230),
    text: Color(0xFFEAF3FF),
    muted: Color(0xFF9BB0C7),
    good: Color(0xFF5DDB8A),
    warn: Color(0xFFFF8A65),
    banner: Color(0xFF3A2410),
    selected: Color(0xFF1C3148),
    dockButton: Color(0xFF1F5F8B),
    tapeFill: Color(0xCC0B1A2B),
    tapeBox: Color(0xFF1D4E78),
    compassFill: Color(0xFF0C2236),
    shadow: Color(0x66000000),
    highlight: Color(0x33FFFFFF),
  );

  static const day = CockpitPalette(
    light: true,
    background: Color(0xFFD5E3EF),
    panel: Color(0xFFF7FBFE),
    panelAlt: Color(0xFFE4EEF6),
    panelDeep: Color(0xFFD3E2EF),
    line: Color(0xFF6E93B3),
    cyan: Color(0xFF0A6288),
    amber: Color(0xFF8A5A00),
    soulRed: Color(0xFFC41230),
    text: Color(0xFF102033),
    muted: Color(0xFF3E5670),
    good: Color(0xFF146C3A),
    warn: Color(0xFFB5471F),
    banner: Color(0xFFFFE2B8),
    selected: Color(0xFFD3E7F6),
    dockButton: Color(0xFF1F6F9A),
    tapeFill: Color(0xF2F4F8FC),
    tapeBox: Color(0xFFD5E7F5),
    compassFill: Color(0xFFE7F1F8),
    shadow: Color(0x33000000),
    highlight: Color(0x66FFFFFF),
  );
}

class CockpitColors {
  static CockpitPalette current = CockpitPalette.dark;

  static void apply(CockpitPalette palette) {
    current = palette;
  }

  static bool get light => current.light;
  static Color get background => current.background;
  static Color get panel => current.panel;
  static Color get panelAlt => current.panelAlt;
  static Color get panelDeep => current.panelDeep;
  static Color get line => current.line;
  static Color get cyan => current.cyan;
  static Color get amber => current.amber;
  static Color get soulRed => current.soulRed;
  static Color get text => current.text;
  static Color get muted => current.muted;
  static Color get good => current.good;
  static Color get warn => current.warn;
  static Color get banner => current.banner;
  static Color get selected => current.selected;
  static Color get dockButton => current.dockButton;
  static Color get tapeFill => current.tapeFill;
  static Color get tapeBox => current.tapeBox;
  static Color get compassFill => current.compassFill;
}

ThemeData buildCockpitTheme({bool light = false}) {
  final palette = light ? CockpitPalette.day : CockpitPalette.dark;
  final scheme = light
      ? ColorScheme.light(
          primary: palette.cyan,
          secondary: palette.soulRed,
          surface: palette.panel,
          onSurface: palette.text,
        )
      : ColorScheme.dark(
          primary: palette.cyan,
          secondary: palette.soulRed,
          surface: palette.panel,
          onSurface: palette.text,
        );
  return ThemeData(
    brightness: light ? Brightness.light : Brightness.dark,
    scaffoldBackgroundColor: palette.background,
    colorScheme: scheme,
    textTheme: TextTheme(
      bodyMedium: TextStyle(color: palette.text, fontSize: 16),
      bodyLarge: TextStyle(color: palette.text, fontSize: 18),
      titleLarge: TextStyle(
        color: palette.text,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
    ),
    useMaterial3: true,
  );
}

BoxDecoration cockpitPanelDecoration({double radius = 18}) {
  final palette = CockpitColors.current;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: palette.line),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [palette.panelAlt, palette.panelDeep],
    ),
    boxShadow: [
      BoxShadow(
        color: palette.shadow,
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
      BoxShadow(
        color: palette.highlight,
        blurRadius: 0,
        offset: const Offset(0, 1),
        spreadRadius: -1,
      ),
    ],
  );
}
