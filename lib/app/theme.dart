import 'package:material_ui/material_ui.dart';

/// Une ambiance : fond, texte, cartes… La couleur principale se choisit à part.
class KPalette {
  const KPalette({
    required this.label,
    required this.dark,
    required this.bg,
    required this.card,
    required this.ink,
    required this.muted,
    required this.line,
    required this.soft,
    required this.warm,
    required this.sand,
    required this.frame,
    required this.hero,
    required this.alertSoft,
    required this.defaultAccent,
    required this.defaultFont,
    this.alert = const Color(0xFFA3261C),
    this.important = const Color(0xFFA64B26),
  });
  final String label;
  final bool dark;
  final Color bg, card, ink, muted, line, soft, warm, sand, frame, hero;
  final Color alertSoft, alert, important, defaultAccent;
  final KFont defaultFont;
}

enum KFont { inter, nunito, system }

extension KFontInfo on KFont {
  String get label => switch (this) {
    KFont.inter => 'Moderne',
    KFont.nunito => 'Arrondie',
    KFont.system => 'Du téléphone',
  };
  String? get family => switch (this) {
    KFont.inter => 'Inter',
    KFont.nunito => 'Nunito',
    KFont.system => null,
  };
}

/// Ambiances proposées dans Réglages > Apparence.
const palettes = <String, KPalette>{
  'cocon': KPalette(
    label: 'Cocon',
    dark: false,
    bg: Color(0xFFF3F8F8),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF12302F),
    muted: Color(0xFF4C6665),
    line: Color(0xFFDCE8E7),
    soft: Color(0xFFDDF1EE),
    warm: Color(0xFFFFF0DE),
    sand: Color(0xFFEAF3F3),
    frame: Color(0xFFE2ECEC),
    hero: Color(0xFF0E4F4D),
    alertSoft: Color(0xFFFBE7E4),
    defaultAccent: Color(0xFF0E6E6B),
    defaultFont: KFont.nunito,
  ),
  'pro': KPalette(
    label: 'Pro',
    dark: false,
    bg: Color(0xFFF5F8FB),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF0F2540),
    muted: Color(0xFF4B5D73),
    line: Color(0xFFDCE4EC),
    soft: Color(0xFFE3F2F1),
    warm: Color(0xFFFFF1DA),
    sand: Color(0xFFEEF3F8),
    frame: Color(0xFFE2E9F0),
    hero: Color(0xFF0F2540),
    alertSoft: Color(0xFFFBE7E4),
    defaultAccent: Color(0xFF12355B),
    defaultFont: KFont.inter,
  ),
  'douce': KPalette(
    label: 'Douce',
    dark: false,
    bg: Color(0xFFFDFBF7),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF2F3A2A),
    muted: Color(0xFF5B6652),
    line: Color(0xFFECE8DA),
    soft: Color(0xFFDDE6D2),
    warm: Color(0xFFFBF3E4),
    sand: Color(0xFFF5F5DC),
    frame: Color(0xFFEFECE0),
    hero: Color(0xFF4A6638),
    alertSoft: Color(0xFFFBEFE8),
    defaultAccent: Color(0xFF5E7C46),
    defaultFont: KFont.nunito,
  ),
  'lin': KPalette(
    label: 'Lin',
    dark: false,
    bg: Color(0xFFFBF6F0),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF3A2A22),
    muted: Color(0xFF6B5A4E),
    line: Color(0xFFEDE1D6),
    soft: Color(0xFFF3E3D6),
    warm: Color(0xFFFBEBD9),
    sand: Color(0xFFF5ECE2),
    frame: Color(0xFFEFE4D8),
    hero: Color(0xFF6E3A2A),
    alertSoft: Color(0xFFFBE6E1),
    defaultAccent: Color(0xFFB4533C),
    defaultFont: KFont.nunito,
  ),
  'sombre': KPalette(
    label: 'Sombre',
    dark: true,
    bg: Color(0xFF0E1824),
    card: Color(0xFF172333),
    ink: Color(0xFFE6EDF5),
    muted: Color(0xFFA3B2C2),
    line: Color(0xFF2A394B),
    soft: Color(0xFF1D3836),
    warm: Color(0xFF3A2E1C),
    sand: Color(0xFF1B2838),
    frame: Color(0xFF0A121B),
    hero: Color(0xFF0A121B),
    alertSoft: Color(0xFF3B2221),
    alert: Color(0xFFFF8A80),
    important: Color(0xFFFFB088),
    defaultAccent: Color(0xFF0E6E6B),
    defaultFont: KFont.inter,
  ),
};

/// Couleurs en cours, mises à jour quand l'apparence change (voir [KColors.apply]).
class KColors {
  static Color sage = const Color(0xFF87A96B);
  static Color sageDark = const Color(0xFF5E7C46);
  static Color accent = const Color(0xFF5E7C46);
  static Color ink = const Color(0xFF2F3A2A);
  static Color muted = const Color(0xFF5B6652);
  static Color sand = const Color(0xFFF5F5DC);
  static Color cream = const Color(0xFFFDFBF7);
  static Color card = Colors.white;
  static Color line = const Color(0xFFECE8DA);
  static Color soft = const Color(0xFFDDE6D2);
  static Color warm = const Color(0xFFFBF3E4);
  static Color frame = const Color(0xFFEFECE0);
  static Color hero = const Color(0xFF4A6638);
  static Color alert = const Color(0xFFA3261C);
  static Color alertSoft = const Color(0xFFFBEFE8);
  static Color important = const Color(0xFFA64B26);
  static bool dark = false;

  /// Arrondi des cartes, relief et police des grands titres, selon
  /// Réglages > Apparence.
  static double radius = 26;
  static bool depth = true;
  static String? display = 'Jakarta';

  /// Ombre douce teintée des cartes ; rien quand le relief est coupé.
  static List<BoxShadow> get shadow => [
    if (depth)
      BoxShadow(
        color: (dark ? Colors.black : accent).withValues(
          alpha: dark ? 0.4 : 0.14,
        ),
        blurRadius: 24,
        offset: const Offset(0, 10),
      ),
  ];

  /// Pastilles : 0 repas, 1 dodo, 2 change, 3 température, 4 notes.
  static Color tint(int i) {
    const tints = [
      Color(0xFFFFE3CC),
      Color(0xFFDEE0FB),
      Color(0xFFD2F0E6),
      Color(0xFFFFDAE0),
      Color(0xFFFFF1BF),
    ];
    return dark ? Color.lerp(card, tints[i], 0.22)! : tints[i];
  }

  static void apply(KPalette p, Color accentColor) {
    dark = p.dark;
    accent = accentColor;
    // Couleur principale utilisée en texte : éclaircie sur fond sombre.
    sageDark = p.dark
        ? Color.lerp(accentColor, Colors.white, 0.5)!
        : accentColor;
    sage = Color.lerp(accentColor, p.dark ? Colors.white : p.bg, 0.35)!;
    ink = p.ink;
    muted = p.muted;
    sand = p.sand;
    cream = p.bg;
    card = p.card;
    line = p.line;
    soft = p.soft;
    warm = p.warm;
    frame = p.frame;
    hero = p.hero;
    alert = p.alert;
    alertSoft = p.alertSoft;
    important = p.important;
  }
}

/// Tout ce qui fait l'apparence choisie par la personne.
class KLook {
  const KLook({
    this.palette = 'cocon',
    this.accent,
    this.font,
    this.sharp = false,
    this.textScale = 1,
    this.animations = true,
    this.depth = true,
  });
  final bool animations;

  /// Cartes en relief (ombre douce) plutôt qu'à plat.
  final bool depth;
  final String palette;
  final Color? accent;
  final KFont? font;
  final bool sharp;
  final double textScale;

  KPalette get p => palettes[palette] ?? palettes['cocon']!;
  Color get accentColor => accent ?? p.defaultAccent;
  KFont get fontOrDefault => font ?? p.defaultFont;
  double get radius => sharp ? 10 : 26;

  @override
  bool operator ==(Object other) =>
      other is KLook &&
      other.palette == palette &&
      other.accent == accent &&
      other.font == font &&
      other.sharp == sharp &&
      other.textScale == textScale &&
      other.animations == animations &&
      other.depth == depth;
  @override
  int get hashCode =>
      Object.hash(palette, accent, font, sharp, textScale, animations, depth);
}

ThemeData kokoonTheme([KLook look = const KLook()]) {
  final p = look.p;
  final accent = look.accentColor;
  KColors.apply(p, accent);
  KColors.radius = look.radius;
  KColors.depth = look.depth;
  // Une police choisie dans les Réglages vaut aussi pour les titres.
  KColors.display = look.font == null ? 'Jakarta' : look.font!.family;
  final r = look.radius;
  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: p.dark ? Brightness.dark : Brightness.light,
    primary: p.dark ? KColors.sageDark : accent,
    onPrimary: p.dark ? const Color(0xFF0E1824) : Colors.white,
    surface: p.bg,
    onSurface: p.ink,
  );
  final family = look.fontOrDefault.family;
  final base = ThemeData(
    brightness: p.dark ? Brightness.dark : Brightness.light,
    colorScheme: scheme,
    fontFamily: family,
  );
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    dividerColor: p.line,
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: KColors.display,
        fontSize: 25,
        letterSpacing: -0.35,
        fontWeight: FontWeight.w800,
        color: p.ink,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(
          look.depth ? BorderSide.none : BorderSide(color: p.line),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(r)),
        ),
        textStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: family,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? accent : p.card,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? Colors.white : p.ink,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: look.depth ? 10 : 0,
      shadowColor: look.depth
          ? (p.dark ? Colors.black : accent).withValues(
              alpha: p.dark ? 0.6 : 0.22,
            )
          : null,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r),
        side: look.depth ? BorderSide.none : BorderSide(color: p.line),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.bg,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r * 0.8),
        ),
        textStyle: TextStyle(
          fontFamily: family,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        minimumSize: const Size(48, 48),
        side: BorderSide(color: KColors.sageDark, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r * 0.7),
        ),
        textStyle: TextStyle(
          fontFamily: family,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: KColors.sageDark),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.card,
      selectedColor: accent,
      labelStyle: TextStyle(
        fontFamily: family,
        fontWeight: FontWeight.w700,
        color: p.ink,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: family,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
      side: BorderSide(color: p.line, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r)),
      checkmarkColor: Colors.white,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r * 0.7),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r * 0.7),
        borderSide: BorderSide(color: p.line, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r * 0.7),
        borderSide: BorderSide(color: KColors.sageDark, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Color.alphaBlend(
        accent.withValues(alpha: p.dark ? 0.45 : 0.16),
        p.card,
      ),
      labelTextStyle: WidgetStateProperty.all(
        TextStyle(
          fontFamily: family,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: p.ink,
        ),
      ),
      iconTheme: WidgetStateProperty.all(IconThemeData(color: p.ink)),
    ),
    listTileTheme: ListTileThemeData(textColor: p.ink, iconColor: p.muted),
    textTheme: base.textTheme
        .apply(bodyColor: p.ink, displayColor: p.ink, fontFamily: family)
        .copyWith(
          bodyMedium: TextStyle(color: p.ink, fontSize: 15, fontFamily: family),
          bodyLarge: TextStyle(color: p.ink, fontSize: 16, fontFamily: family),
        ),
  );
}

/// Petit titre de section en capitales.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.4,
      color: color ?? KColors.sageDark,
    ),
  );
}
