import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/style.dart';
import '../../app/theme.dart';
import 'outfit.dart';
import 'weather_sky.dart';

/// Bébé dans sa poussette, habillé comme le conseil le dit.
class BabyScene extends StatelessWidget {
  const BabyScene(this.o, {super.key});
  final Outfit o;

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  String _svg() {
    final accent = _hex(KColors.accent);
    final hood = _hex(Color.lerp(KColors.accent, Colors.black, 0.22)!);
    final light = _hex(Color.lerp(KColors.accent, Colors.white, 0.35)!);
    const metal = '#7b8894', skin = '#f3c7a5', ink = '#3b2a25';
    final cloth = o.has(KGlyph.suit) || o.has(KGlyph.coat)
        ? '#e8894f'
        : o.has(KGlyph.cardigan)
        ? '#f0b44c'
        : '#ffffff';
    final edge = cloth == '#ffffff' ? '#d5dee0' : '#00000022';
    final hat = o.has(KGlyph.beanie)
        ? '<path d="M56 60c0-20 10-27 24-27s24 7 24 27z" fill="#c9506a"/>'
              '<rect x="53" y="54" width="54" height="11" rx="5.500" fill="#f2dfe3"/>'
              '<circle cx="80" cy="31" r="7" fill="#f2dfe3"/>'
        : o.has(KGlyph.sunhat)
        ? '<path d="M60 56c0-19 8-25 20-25s20 6 20 25z" fill="#fff4d2"/>'
              '<path d="M60 50h40v6H60z" fill="#e8894f"/>'
              '<ellipse cx="80" cy="57" rx="34" ry="7" fill="#fbe7b0"/>'
        : '<path d="M74 47c2-7 12-8 13-2 0 4-6 4-6 1" fill="none" '
              'stroke="#8a5a3c" stroke-width="2.600" stroke-linecap="round"/>';
    final mitten = o.has(KGlyph.mittens) ? '#c9506a' : skin;
    final arms =
        '<path d="M62 92c-10 2-12 6-13 9M98 92c10 2 12 6 13 9" fill="none" '
        'stroke="$cloth" stroke-width="11" stroke-linecap="round"/>'
        '<circle cx="49" cy="102" r="6.500" fill="$mitten"/>'
        '<circle cx="111" cy="102" r="6.500" fill="$mitten"/>';
    final muff = o.has(KGlyph.footmuff)
        ? '<path d="M44 108c20-9 90-9 112 0l-3 14c-6 16-20 20-44 20h-14c-28 0-44-8-51-34z" fill="#f4e3cf"/>'
              '<path d="M44 108c20-9 90-9 112 0l-1 7c-22-8-88-8-109 0z" fill="#fffaf2"/>'
              '<path d="M100 114v27" stroke="#d9bf9f" stroke-width="2.500" stroke-dasharray="3 4"/>'
        : '';
    final parasol = o.has(KGlyph.parasol)
        ? '<path d="M150 104L112 20" stroke="$metal" stroke-width="3.500" stroke-linecap="round"/>'
              '<path d="M44 34C50 8 78-4 108 6c22 7 34 22 36 40-9-6-18-7-26-2-7-8-18-11-27-6-8-8-19-9-26-4-7-5-14-5-21 0z" fill="#f6b73c"/>'
              '<path d="M91 38C88 24 94 12 108 6c-22-4-38 8-43 28 7-5 18-4 26 4z" fill="#fff4d2"/>'
        : '';
    final cover = o.has(KGlyph.rainCover)
        ? '<path d="M36 128C30 60 50 20 104 20c48 0 62 40 60 108-14 12-112 12-128 0z" fill="#cfe9f7" fill-opacity="0.360" stroke="#ffffff" stroke-width="3"/>'
              '<path d="M52 104C48 66 60 42 78 34" fill="none" stroke="#ffffff" stroke-width="5" stroke-linecap="round" stroke-opacity="0.800"/>'
        : '';
    final lamp = o.has(KGlyph.light)
        ? '<circle cx="172" cy="112" r="20" fill="#ffd75e" fill-opacity="0.350"/>'
              '<circle cx="172" cy="112" r="11" fill="#ffd75e" fill-opacity="0.600"/>'
              '<circle cx="172" cy="112" r="6" fill="#fff6cf" stroke="#d99b14" stroke-width="2"/>'
        : '';
    String wheel(int x) =>
        '<circle cx="$x" cy="164" r="13" fill="#ffffff" stroke="#2f3c44" stroke-width="5"/>'
        '<circle cx="$x" cy="164" r="3.500" fill="$metal"/>';
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -4 200 184">'
        '<ellipse cx="100" cy="177" rx="74" ry="4" fill="#000000" fill-opacity="0.100"/>'
        '<path d="M66 162L112 134M136 162L86 134M40 106L20 70H8" fill="none" stroke="$metal" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M100 106C96 60 106 38 128 38c22 0 34 26 30 68z" fill="$hood"/>'
        '<path d="M116 106c-3-40 2-62 13-68M138 106c1-36-2-60-9-68" fill="none" stroke="$light" stroke-opacity="0.500" stroke-width="2"/>'
        '<path d="M56 116c-2-24 8-34 24-34s26 10 24 34z" fill="$cloth" stroke="$edge" stroke-width="1.500"/>'
        '<circle cx="80" cy="64" r="22" fill="$skin"/>'
        '<circle cx="58" cy="67" r="4.500" fill="$skin"/><circle cx="102" cy="67" r="4.500" fill="$skin"/>'
        '<circle cx="66" cy="73" r="4" fill="#ef9f8c" fill-opacity="0.600"/><circle cx="94" cy="73" r="4" fill="#ef9f8c" fill-opacity="0.600"/>'
        '<circle cx="72" cy="66" r="2.400" fill="$ink"/><circle cx="88" cy="66" r="2.400" fill="$ink"/>'
        '<path d="M74 75c3 5 9 5 12 0" fill="none" stroke="$ink" stroke-width="2.200" stroke-linecap="round"/>'
        '$hat$arms'
        '<path d="M38 108h122c0 24-18 32-46 32H90c-32 0-52-8-52-32z" fill="$accent"/>'
        '<path d="M38 108h122v7H38z" fill="$light"/>'
        '$muff${wheel(66)}${wheel(136)}$lamp$cover$parasol'
        '</svg>';
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Tenue conseillée : ${o.clothes.map((c) => c.label).join(', ')}',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(KColors.radius * 0.75),
      child: AspectRatio(
        aspectRatio: 0.82,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(
                  KColors.accent,
                  KColors.dark ? Colors.black : Colors.white,
                  KColors.dark ? 0.45 : 0.62,
                )!,
                KColors.soft,
              ],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              WeatherSky(sky: o.sky, day: true, sun: const Offset(0.80, 0.16)),
              Align(
                alignment: const Alignment(0, 0.9),
                child: SvgPicture.string(_svg(), width: double.infinity),
              ),
              WeatherSky(sky: o.sky, front: true),
            ],
          ),
        ),
      ),
    ),
  );
}
