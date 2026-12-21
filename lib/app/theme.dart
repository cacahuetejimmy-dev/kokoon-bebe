import 'package:material_ui/material_ui.dart';

/// Couleurs de la charte Kokoon (personnalisables plus tard dans Réglages).
class KColors {
  static const sage = Color(0xFF87A96B);
  static const sageDark = Color(0xFF5E7C46);
  static const ink = Color(0xFF2F3A2A);
  static const muted = Color(0xFF5B6652);
  static const sand = Color(0xFFF5F5DC);
  static const cream = Color(0xFFFDFBF7);
  static const line = Color(0xFFECE8DA);
  static const soft = Color(0xFFDDE6D2);
  static const warm = Color(0xFFFBF3E4);
  static const alert = Color(0xFFA3261C);
  static const important = Color(0xFFA64B26);
}

ThemeData kokoonTheme({Color accent = KColors.sageDark}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    primary: accent,
    surface: KColors.cream,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: KColors.cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: KColors.cream,
      foregroundColor: KColors.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: KColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: KColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: KColors.ink,
        minimumSize: const Size(48, 48),
        side: BorderSide(color: accent, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: accent,
      labelStyle: const TextStyle(
        fontWeight: FontWeight.w700,
        color: KColors.ink,
      ),
      secondaryLabelStyle: const TextStyle(
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
      side: const BorderSide(color: Color(0xFFD9D5C3), width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      checkmarkColor: Colors.white,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFC9C5B2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFC9C5B2), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: accent, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color.alphaBlend(
        accent.withValues(alpha: 0.18),
        Colors.white,
      ),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: KColors.ink,
        ),
      ),
    ),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(color: KColors.ink, fontSize: 15),
      bodyLarge: TextStyle(color: KColors.ink, fontSize: 16),
    ),
  );
}

/// Petit titre de section en capitales.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color = KColors.sageDark});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.4,
      color: color,
    ),
  );
}
