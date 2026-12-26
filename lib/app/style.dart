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

enum KGlyph {
  bottle,
  bowl,
  moon,
  sun,
  diaper,
  thermo,
  pill,
  note,
  smile,
  chat,
  // Tenue et poussette (météo).
  body,
  trousers,
  cardigan,
  coat,
  suit,
  beanie,
  mittens,
  booties,
  sunhat,
  boots,
  rainCover,
  footmuff,
  parasol,
  water,
  light,
  // Temps qu'il fait.
  cloud,
  sunCloud,
  rain,
  snow,
  fog,
  storm,
}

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
      KGlyph.body =>
        '<path $f d="M17 14h20v18l-7 9h-6l-7-9z"/>'
            '<path d="M17 8c2 5 12 5 14 0l9 5-3 8-4-1v12l-7 9h-4l-7-9V20l-4 1-3-8z"/>'
            '<path d="M21 36h6"/>',
      KGlyph.trousers =>
        '<path $f d="M17 14h20l2 27h-9l-3-16-3 16h-5z"/>'
            '<path d="M14 8h20l4 33h-9l-5-19-5 19h-9z"/><path d="M14 14h20"/>',
      KGlyph.cardigan =>
        '<path $f d="M17 14h20v27H17z"/>'
            '<path d="M18 8l-9 6-4 17 6 2 3-9v17h20V24l3 9 6-2-4-17-9-6-6 9z"/>'
            '<path d="M24 17v24M28 25v.100M28 32v.100"/>',
      KGlyph.coat =>
        '<path $f d="M16 17h20v25H16z"/>'
            '<path d="M17 11l-8 5-4 15 6 2 3-8v17h20V25l3 8 6-2-4-15-8-5"/>'
            '<path d="M17 11c0-7 14-7 14 0 0 4-3 7-7 7s-7-3-7-7zM24 18v24M17 33h3M28 33h3"/>',
      KGlyph.suit =>
        '<path $f d="M17 20h18v22h-7l-2-8-2 8h-7z"/>'
            '<circle cx="24" cy="11" r="7"/>'
            '<path d="M18 16L8 22l2 7 5-2v15h8l1-8 1 8h8V27l5 2 2-7-10-6"/>'
            '<path d="M24 19v11M22 11v.100M26 11v.100"/>',
      KGlyph.beanie =>
        '<path $f d="M13 30c0-11 5-16 13-16s14 5 14 16z"/>'
            '<circle cx="24" cy="8.500" r="3.500"/>'
            '<path d="M10 31c0-13 5-19 14-19s14 6 14 19"/>'
            '<path d="M8 31h32v9H8zM16 31v9M24 31v9M32 31v9"/>',
      KGlyph.mittens =>
        '<path $f d="M18 16c0-6 15-6 15 0v18H18z"/>'
            '<path d="M15 34V17c0-11 17-11 17 0v4c2-4 9-3 8 2-1 4-5 6-8 11z"/>'
            '<path d="M14 34h19v8H14z"/>',
      KGlyph.booties =>
        '<path $f d="M12 24h12l12 6c4 2 5 9 1 10H12z"/>'
            '<path d="M10 10h14v13l12 5c6 3 6 12 0 12H14c-3 0-4-2-4-5z"/>'
            '<path d="M10 17h14M24 23l-4 4M29 25l-3 4"/>',
      KGlyph.sunhat =>
        '<path $f d="M16 26c0-10 4-14 10-14s9 4 9 14z"/>'
            '<path d="M14 28c0-12 4-17 10-17s10 5 10 17"/>'
            '<path d="M14 24c6 3 14 3 20 0M14 26C8 27 4 30 4 33c0 6 40 6 40 0 0-3-4-6-10-7"/>',
      KGlyph.boots =>
        '<path $f d="M17 20h12v9l8 4v7H17z"/>'
            '<path d="M15 7h14v20l8 3c3 1 4 4 4 7v4H15z"/>'
            '<path d="M15 14h14M15 36h26"/>',
      KGlyph.rainCover =>
        '<path $f d="M14 30c0-11 7-16 14-16s12 6 12 16z"/>'
            '<path d="M10 30C10 16 17 10 25 10s14 7 14 20z"/>'
            '<path d="M10 30L5 20M25 10v20M14 30l2 6h18l2-6"/>'
            '<circle cx="17" cy="40" r="3"/><circle cx="33" cy="40" r="3"/>'
            '<path d="M9 5l-1 3M20 3l-1 3M33 4l-1 3M42 10l-1 3"/>',
      KGlyph.footmuff =>
        '<path $f d="M15 22h22v13c0 5-4 7-11 7s-11-2-11-7z"/>'
            '<path d="M12 20c0-16 24-16 24 0v14c0 6-4 8-12 8s-12-2-12-8z"/>'
            '<path d="M12 24c8 3 16 3 24 0M24 26v16"/><circle cx="24" cy="16" r="5"/>',
      KGlyph.parasol =>
        '<path $f d="M10 24C12 14 18 10 26 10s13 5 15 14z"/>'
            '<path d="M6 24C7 13 14 7 24 7s17 6 18 17c-4-4-8-4-12 0-4-4-8-4-12 0-4-4-8-4-12 0z"/>'
            '<path d="M24 4v3M24 22v16c0 5 7 5 7 0"/>',
      KGlyph.water =>
        '<path $f d="M17 26h16v15H17z"/>'
            '<path d="M19 6h10v6H19zM17 16c0-3 2-4 4-4h6c2 0 4 1 4 4v23c0 2-1 3-3 3h-8c-2 0-3-1-3-3z"/>'
            '<path d="M17 24h14M36 14c3 4 3 7 0 7s-3-3 0-7z"/>',
      KGlyph.light =>
        '<circle $f cx="25" cy="25" r="9"/>'
            '<path d="M18 17h12v14H18zM20 31v7h8v-7M20 17v-5h8v5"/>'
            '<path d="M36 24h7M35 16l6-4M35 32l6 4M12 24H5M13 16l-6-4M13 32l-6 4"/>',
      KGlyph.cloud =>
        '<path $f d="M16 22h22v14H16z"/>'
            '<path d="M14 38a9 9 0 0 1-1-18 12 12 0 0 1 23-1 10 10 0 0 1-1 19z"/>',
      KGlyph.sunCloud =>
        '<circle $f cx="18" cy="17" r="8"/>'
            '<path d="M11 21a8 8 0 1 1 14-7M17 3v3M5 9l2 2M3 19h3M29 7l-2 2"/>'
            '<path d="M18 40a7 7 0 0 1 0-14 10 10 0 0 1 19-1 8 8 0 0 1-1 15z"/>',
      KGlyph.rain =>
        '<path $f d="M16 16h22v12H16z"/>'
            '<path d="M14 30a8 8 0 0 1-1-16 12 12 0 0 1 23-1 9 9 0 0 1-1 17z"/>'
            '<path d="M16 35l-2 6M25 35l-2 6M34 35l-2 6"/>',
      KGlyph.snow =>
        '<path $f d="M16 16h22v12H16z"/>'
            '<path d="M14 30a8 8 0 0 1-1-16 12 12 0 0 1 23-1 9 9 0 0 1-1 17z"/>'
            '<path d="M15 36v.100M24 36v.100M33 36v.100M19 42v.100M29 42v.100" stroke-width="4.500"/>',
      KGlyph.fog =>
        '<path $f d="M16 14h22v10H16z"/>'
            '<path d="M13 26a8 8 0 0 1 0-15 12 12 0 0 1 23 0 8 8 0 0 1 0 15"/>'
            '<path d="M8 32h22M35 32h6M12 38h6M23 38h18M8 26h32"/>',
      KGlyph.storm =>
        '<path $f d="M16 16h22v12H16z"/>'
            '<path d="M14 30a8 8 0 0 1-1-16 12 12 0 0 1 23-1 9 9 0 0 1-1 17"/>'
            '<path d="M26 24l-6 9h8l-5 10"/>',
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
      KGlyph.sunhat ||
      KGlyph.parasol ||
      KGlyph.light ||
      KGlyph.sunCloud ||
      KGlyph.storm => 4,
      KGlyph.rainCover ||
      KGlyph.water ||
      KGlyph.boots ||
      KGlyph.cloud ||
      KGlyph.rain ||
      KGlyph.snow ||
      KGlyph.fog => 1,
      KGlyph.body || KGlyph.trousers => 2,
      KGlyph.cardigan || KGlyph.coat || KGlyph.suit || KGlyph.footmuff => 0,
      KGlyph.beanie || KGlyph.mittens || KGlyph.booties => 3,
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
