import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Simulations de graphisme : `?style=cocon|carnet|mosaique` dans l'adresse.
enum KStyle {
  actuel,
  cocon,
  carnet,
  mosaique;

  static final KStyle current =
      KStyle.values.asNameMap()[Uri.base.queryParameters['style']] ?? actuel;

  bool get isNew => this != actuel;

  /// Police des grands titres (null = celle du texte).
  String? get display => switch (this) {
    actuel => null,
    cocon => 'Jakarta',
    carnet => 'Newsreader',
    mosaique => 'Bricolage',
  };

  double get radius => switch (this) {
    actuel => 20,
    cocon => 26,
    carnet => 6,
    mosaique => 24,
  };

  /// Couleurs de départ ; la couleur principale reste réglable.
  KPalette? get palette => switch (this) {
    actuel => null,
    cocon => const KPalette(
      label: 'Pro',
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
    carnet => const KPalette(
      label: 'Pro',
      dark: false,
      bg: Color(0xFFFCFDFB),
      card: Color(0xFFFFFFFF),
      ink: Color(0xFF1F2B1A),
      muted: Color(0xFF5A6554),
      line: Color(0xFFD3DBCD),
      soft: Color(0xFFE6EEDF),
      warm: Color(0xFFF7EBE6),
      sand: Color(0xFFF1F5EE),
      frame: Color(0xFFE8EDE4),
      hero: Color(0xFF34491F),
      alertSoft: Color(0xFFF9E4DE),
      defaultAccent: Color(0xFF4A6638),
      defaultFont: KFont.inter,
    ),
    mosaique => const KPalette(
      label: 'Pro',
      dark: false,
      bg: Color(0xFFFFFFFF),
      card: Color(0xFFF1F4F8),
      ink: Color(0xFF0F2540),
      muted: Color(0xFF47596F),
      line: Color(0xFFD9E1EA),
      soft: Color(0xFFCBEBDC),
      warm: Color(0xFFFFE58A),
      sand: Color(0xFFD3E6FF),
      frame: Color(0xFFE2E9F0),
      hero: Color(0xFF0F2540),
      alertSoft: Color(0xFFFFD0C2),
      defaultAccent: Color(0xFF12355B),
      defaultFont: KFont.inter,
    ),
  };

  CardThemeData? cards(KPalette p, Color accent, double r) => switch (this) {
    actuel => null,
    cocon => CardThemeData(
      color: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shadowColor: (p.dark ? Colors.black : accent).withValues(alpha: 0.22),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r)),
    ),
    // Des lignes de registre plutôt que des boîtes.
    carnet => CardThemeData(
      color: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: Border(bottom: BorderSide(color: p.line)),
    ),
    mosaique => CardThemeData(
      color: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r)),
    ),
  };

  /// Teinte d'une fonction : 0 repas, 1 dodo, 2 change, 3 température.
  Color tint(int i) {
    const soft = [
      Color(0xFFFFE3CC),
      Color(0xFFDEE0FB),
      Color(0xFFD2F0E6),
      Color(0xFFFFDAE0),
    ];
    const vivid = [
      Color(0xFFFFE58A),
      Color(0xFFD3E6FF),
      Color(0xFFCBEBDC),
      Color(0xFFFFD0C2),
    ];
    final c = switch (this) {
      cocon => soft[i],
      mosaique => vivid[i],
      _ => KColors.soft,
    };
    return KColors.dark ? Color.lerp(KColors.card, c, 0.22)! : c;
  }

  TextStyle title(double size, {Color? color}) => TextStyle(
    fontFamily: display,
    fontSize: size,
    height: 1.1,
    letterSpacing: size * -0.014,
    wordSpacing: size * 0.06,
    fontWeight: this == carnet ? FontWeight.w500 : FontWeight.w800,
    color: color ?? KColors.ink,
  );
}

enum KGlyph { bottle, moon, sun, diaper, thermo }

/// Pictogrammes deux tons dessinés pour Kokoon (remplacent les emojis).
class KIcon extends StatelessWidget {
  const KIcon(
    this.glyph, {
    super.key,
    this.size = 32,
    required this.line,
    required this.fill,
  });
  final KGlyph glyph;
  final double size;
  final Color line, fill;

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final f = 'fill="${_hex(fill)}" stroke="none"';
    final art = switch (glyph) {
      KGlyph.bottle =>
        '<path $f d="M15 28h18v11a4 4 0 0 1-4 4H19a4 4 0 0 1-4-4z"/>'
            '<path d="M20 12c0-3 1-7 4-7s4 4 4 7"/>'
            '<path d="M17 12h14v6H17z"/>'
            '<path d="M18.500 18c-2.500 3-3.500 5-3.500 8v13a4 4 0 0 0 4 4h10a4 4 0 0 0 4-4V26c0-3-1-5-3.500-8"/>'
            '<path d="M28 26h5M28 32h5"/>',
      KGlyph.moon =>
        '<path $f d="M36 31A16 16 0 0 1 17 12a16 16 0 1 0 19 19z"/>'
            '<path d="M38 28.500A16 16 0 1 1 19.500 9 12.500 12.500 0 0 0 38 28.500z"/>'
            '<path d="M31 8h7l-7 8h7"/>',
      KGlyph.sun =>
        '<circle $f cx="25" cy="25" r="9"/><circle cx="24" cy="24" r="9"/>'
            '<path d="M24 6v4M24 38v4M6 24h4M38 24h4M11 11l3 3M34 34l3 3M37 11l-3 3M14 34l-3 3"/>',
      KGlyph.diaper =>
        '<path $f d="M12 21c7 2 9 7 9 15h9c0-8 3-14 11-15v-4H12z"/>'
            '<path d="M6 13h36v8c-7 1-12 7-12 16H18C18 28 13 22 6 21z"/>'
            '<path d="M6 17h6M36 17h6M20 19h8"/>',
      KGlyph.thermo =>
        '<circle $f cx="24" cy="34" r="8"/>'
            '<path d="M19 27V11a5 5 0 0 1 10 0v16a9 9 0 1 1-10 0z"/>'
            '<path d="M24 18v14M34 11h4M34 17h4M34 23h4"/>'
            '<circle cx="24" cy="34" r="3" fill="${_hex(line)}"/>',
    };
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">'
      '<g fill="none" stroke="${_hex(line)}" stroke-width="2.600" '
      'stroke-linecap="round" stroke-linejoin="round">$art</g></svg>',
      width: size,
      height: size,
    );
  }
}
