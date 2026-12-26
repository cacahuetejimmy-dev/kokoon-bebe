import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../core/models/transmission.dart';
import 'theme.dart';

/// Style « Cocon », choisi par Elodie le 26/12/2026 : ciel qui suit l'heure,
/// cartes blanches en relief, pastilles douces et pictogrammes deux tons.
TextStyle kTitle(double size, {Color? color}) => TextStyle(
  fontFamily: KColors.display,
  fontSize: size,
  height: 1.1,
  letterSpacing: size * -0.014,
  wordSpacing: size * 0.06,
  fontWeight: FontWeight.w800,
  color: color ?? KColors.ink,
);

enum KGlyph { bottle, bowl, moon, sun, diaper, thermo, pill, note, smile, chat }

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
      KGlyph.bowl =>
        '<path $f d="M9 27h32c-1 9-7 14-16 14S10 36 9 27z"/>'
            '<path d="M6 24h36c0 10-7 17-18 17S6 34 6 24z"/>'
            '<path d="M27 24L38 8M18 17c-2-2 2-4 0-7M25 17c-2-2 2-4 0-7"/>',
      KGlyph.pill =>
        '<path $f d="M25 25l9-9a7 7 0 0 1 8 8l-9 9z"/>'
            '<path d="M10 24L24 10a9.900 9.900 0 0 1 14 14L24 38a9.900 9.900 0 0 1-14-14z"/>'
            '<path d="M17 17l14 14"/>',
      KGlyph.note =>
        '<path $f d="M14 10h24v32H14z"/>'
            '<path d="M11 7h26v34H11zM17 16h14M17 23h14M17 30h8"/>',
      KGlyph.smile =>
        '<circle $f cx="26" cy="26" r="16"/><circle cx="24" cy="24" r="17"/>'
            '<path d="M16 28c3 6 13 6 16 0M18 19v1M30 19v1"/>',
      KGlyph.chat =>
        '<path $f d="M12 14h30v20H12z"/>'
            '<path d="M10 9h28a4 4 0 0 1 4 4v18a4 4 0 0 1-4 4H22l-9 7v-7h-3a4 4 0 0 1-4-4V13a4 4 0 0 1 4-4z"/>'
            '<path d="M15 18h18M15 26h11"/>',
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

/// Pictogramme dans sa pastille de couleur (journal, transmissions, titres).
class KBadge extends StatelessWidget {
  const KBadge(this.glyph, {super.key, this.size = 44});
  final KGlyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tint = KColors.tint(switch (glyph) {
      KGlyph.bottle || KGlyph.bowl => 0,
      KGlyph.moon || KGlyph.sun || KGlyph.chat => 1,
      KGlyph.diaper || KGlyph.smile => 2,
      KGlyph.thermo || KGlyph.pill => 3,
      KGlyph.note => 4,
    });
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: tint),
      child: KIcon(
        glyph,
        size: size * 0.6,
        line: KColors.ink,
        fill: KColors.dark ? tint : Colors.white,
      ),
    );
  }
}

extension TransmissionGlyph on TransmissionKind {
  KGlyph get glyph => switch (this) {
    TransmissionKind.repas => KGlyph.bottle,
    TransmissionKind.sieste => KGlyph.moon,
    TransmissionKind.change => KGlyph.diaper,
    TransmissionKind.humeur => KGlyph.smile,
    TransmissionKind.sante => KGlyph.thermo,
    TransmissionKind.message => KGlyph.chat,
  };
}
