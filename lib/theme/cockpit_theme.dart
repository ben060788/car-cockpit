import 'package:material_ui/material_ui.dart';

class CockpitColors {
  static const background = Color(0xFF071018);
  static const panel = Color(0xFF102033);
  static const panelAlt = Color(0xFF17304A);
  static const line = Color(0xFF3D6F99);
  static const cyan = Color(0xFF7ED0FF);
  static const amber = Color(0xFFFFC857);
  static const soulRed = Color(0xFFC41230);
  static const text = Color(0xFFEAF3FF);
  static const muted = Color(0xFF9BB0C7);
  static const good = Color(0xFF5DDB8A);
  static const warn = Color(0xFFFF8A65);
}

ThemeData buildCockpitTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: CockpitColors.background,
    colorScheme: const ColorScheme.dark(
      primary: CockpitColors.cyan,
      secondary: CockpitColors.soulRed,
      surface: CockpitColors.panel,
    ),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(color: CockpitColors.text, fontSize: 16),
      bodyLarge: TextStyle(color: CockpitColors.text, fontSize: 18),
      titleLarge: TextStyle(
        color: CockpitColors.text,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
    ),
    useMaterial3: true,
  );
}

BoxDecoration cockpitPanelDecoration({double radius = 18}) {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: CockpitColors.line),
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF17304A), Color(0xFF0C1B2C)],
    ),
    boxShadow: const [
      BoxShadow(
        color: Color(0x66000000),
        blurRadius: 10,
        offset: Offset(0, 3),
      ),
      BoxShadow(
        color: Color(0x33FFFFFF),
        blurRadius: 0,
        offset: Offset(0, 1),
        spreadRadius: -1,
      ),
    ],
  );
}
