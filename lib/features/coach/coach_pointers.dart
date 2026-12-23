import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Pointeurs des leçons, au choix dans l'Aide (choisis par Elodie).
/// Chaque dessin a sa pointe en (0, 0) : c'est ce point qui appuie.
enum CoachPointer {
  bebe,
  koko,
  moufle,
  tetine,
  biberon,
  canard,
  papillon,
  abeille,
}

extension CoachPointerInfo on CoachPointer {
  String get label => switch (this) {
    CoachPointer.bebe => 'Main de bébé',
    CoachPointer.koko => 'Koko',
    CoachPointer.moufle => 'Moufle',
    CoachPointer.tetine => 'Tétine',
    CoachPointer.biberon => 'Biberon',
    CoachPointer.canard => 'Petit canard',
    CoachPointer.papillon => 'Papillon',
    CoachPointer.abeille => 'Abeille',
  };

  String get _body => switch (this) {
    CoachPointer.bebe =>
      '<g stroke="#a8654a" stroke-width="2" stroke-linejoin="round">'
          '<rect x="-13" y="40" width="32" height="20" rx="7" fill="#8fd0c4"/>'
          '<path d="M-7 7a7 7 0 0 1 14 0V18a6 6 0 0 1 9 3a6 6 0 0 1 8 6V32c0 9-7 14-15 14h-6c-8 0-13-4-15-10l-4-7c-2-6 5-9 9-4Z" fill="#f8cdb4"/>'
          '</g>',
    CoachPointer.koko =>
      '<path d="M34 50C20 46 8 28 0 6" fill="none" stroke="#4A6638" stroke-width="12" stroke-linecap="round"/>'
          '<path d="M34 50C20 46 8 28 0 6" fill="none" stroke="#EDF3E3" stroke-width="8" stroke-linecap="round"/>'
          '<g transform="translate(-9,-3) scale(.2)">'
          '<path d="M254 134C250 104 268 76 316 74C318 108 294 132 254 134Z" fill="#E0985F"/>'
          '<path d="M256 128C318 128 372 190 372 272C372 350 322 398 256 398C190 398 140 350 140 272C140 190 194 128 256 128Z" fill="#EDF3E3" stroke="#4A6638" stroke-width="10"/>'
          '<path d="M150 218C205 184 307 184 362 218" fill="none" stroke="#87A96B" stroke-width="17"/>'
          '<ellipse cx="211" cy="280" rx="16" ry="20" fill="#2F3A2A"/>'
          '<ellipse cx="301" cy="280" rx="16" ry="20" fill="#2F3A2A"/>'
          '<circle cx="178" cy="318" r="17" fill="#F2B8A0"/>'
          '<circle cx="334" cy="318" r="17" fill="#F2B8A0"/>'
          '<path d="M224 326C240 346 272 346 288 326" fill="none" stroke="#2F3A2A" stroke-width="13" stroke-linecap="round"/>'
          '</g>',
    CoachPointer.moufle =>
      '<path d="M-9 10a9 9 0 0 1 18 0V22c4-6 14-4 12 4c-2 8-8 12-9 20H-9Z" fill="#e2725b" stroke="#93402f" stroke-width="2"/>'
          '<rect x="-12" y="44" width="26" height="10" rx="5" fill="#ffffff" stroke="#93402f" stroke-width="2"/>',
    CoachPointer.tetine =>
      '<g transform="scale(1.1)">$_teat'
          '<circle cy="36" r="10" fill="none" stroke="#e9a23b" stroke-width="4"/>'
          '<ellipse cy="21" rx="20" ry="7" fill="#5bb8a8" stroke="#2c7d70" stroke-width="2"/>'
          '</g>',
    CoachPointer.biberon =>
      '$_teat'
          '<rect x="-13" y="23" width="26" height="38" rx="6" fill="#ffffff" stroke="#5b7f95" stroke-width="2"/>'
          '<path d="M-12 36H12V54a6 6 0 0 1-6 6H-6a6 6 0 0 1-6-6Z" fill="#f7e7c8"/>'
          '<path d="M4 40H12M4 47H12M4 54H12" stroke="#5b7f95" stroke-width="1.5"/>'
          '<rect x="-11" y="16" width="22" height="8" rx="3" fill="#5bb8a8" stroke="#2c7d70" stroke-width="1.5"/>',
    CoachPointer.canard =>
      '<ellipse cx="34" cy="30" rx="21" ry="14" fill="#f7cf4d" stroke="#a87f12" stroke-width="2"/>'
          '<circle cx="20" cy="11" r="12" fill="#f7cf4d" stroke="#a87f12" stroke-width="2"/>'
          '<path d="M0 5L11 6V15Z" fill="#e9803b" stroke="#a04f17" stroke-width="1.5" stroke-linejoin="round"/>'
          '<circle cx="17" cy="8" r="2" fill="#26343a"/>'
          '<path d="M30 28C36 38 46 34 48 26" fill="none" stroke="#a87f12" stroke-width="2"/>',
    CoachPointer.papillon =>
      '<g stroke="#6b4a94" stroke-width="2"><g fill="#b79be0">'
          '<ellipse cx="-14" cy="12" rx="13" ry="9" transform="rotate(25 -14 12)"/>'
          '<ellipse cx="14" cy="12" rx="13" ry="9" transform="rotate(-25 14 12)"/>'
          '</g><g fill="#f4a5c0">'
          '<ellipse cx="-10" cy="27" rx="9" ry="7"/><ellipse cx="10" cy="27" rx="9" ry="7"/>'
          '</g></g>'
          '<path d="M0 6V34" stroke="#3b2a52" stroke-width="5" stroke-linecap="round"/>'
          '<path d="M0 6L-5-2M0 6L5-2" stroke="#3b2a52" stroke-width="1.8" stroke-linecap="round"/>',
    CoachPointer.abeille =>
      '<g fill="#dff1f8" stroke="#5b7f95" stroke-width="1.5">'
          '<ellipse cx="-15" cy="26" rx="11" ry="7"/><ellipse cx="15" cy="26" rx="11" ry="7"/>'
          '</g>'
          '<path d="M0 0L-4 11H4Z" fill="#26343a"/>'
          '<circle cy="40" r="8" fill="#26343a"/>'
          '<ellipse cy="23" rx="11" ry="15" fill="#f7cf4d" stroke="#26343a" stroke-width="2"/>'
          '<path d="M-10 18H10M-10 27H10" stroke="#26343a" stroke-width="4"/>',
  };

  static const _teat =
      '<path d="M-6 6a6 6 0 0 1 12 0L8 18H-8Z" fill="#f0c48a" stroke="#a8743a" stroke-width="1.5"/>';

  /// Zone dessinée autour de la pointe (0, 0).
  static const _minX = -36.0, _minY = -8.0, _w = 112.0, _h = 92.0;

  String get svg =>
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$_minX $_minY $_w $_h">$_body</svg>';
}

/// Dessin du pointeur, placé pour que sa pointe soit en [tip].
class PointerGraphic extends StatelessWidget {
  const PointerGraphic({super.key, required this.pointer, this.scale = 1});
  final CoachPointer pointer;
  final double scale;

  /// Décalage entre le coin du dessin et la pointe.
  static Offset tipOffset(double scale) =>
      Offset(-CoachPointerInfo._minX * scale, -CoachPointerInfo._minY * scale);

  static Size sizeFor(double scale) =>
      Size(CoachPointerInfo._w * scale, CoachPointerInfo._h * scale);

  @override
  Widget build(BuildContext context) {
    final s = sizeFor(scale);
    return SvgPicture.string(pointer.svg, width: s.width, height: s.height);
  }
}
