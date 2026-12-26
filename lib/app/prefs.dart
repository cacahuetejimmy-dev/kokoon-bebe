import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

enum KokoTone { doux, pro, bref }

extension KokoToneLabel on KokoTone {
  String get label => switch (this) {
    KokoTone.doux => 'Doux',
    KokoTone.pro => 'Professionnel',
    KokoTone.bref => 'Bref',
  };
}

/// Présence de l'assistant flottant sur les pages.
enum KokoLevel { off, discret, normal, fort }

extension KokoLevelLabel on KokoLevel {
  String get label => switch (this) {
    KokoLevel.off => 'Masqué',
    KokoLevel.discret => 'Discret',
    KokoLevel.normal => 'Normal',
    KokoLevel.fort => 'Très présent',
  };
  String get help => switch (this) {
    KokoLevel.off => 'Koko n’apparaît plus sur les pages.',
    KokoLevel.discret =>
      'Koko reste dans un coin : touchez-le pour un conseil.',
    KokoLevel.normal => 'Un conseil à chaque page, puis il se fait discret.',
    KokoLevel.fort =>
      'Koko parle à chaque page et revient régulièrement avec une idée.',
  };
}

/// Couleurs principales proposées (null = celle de l'ambiance).
const accentChoices = <(String, Color)>[
  ('Bleu nuit', Color(0xFF12355B)),
  ('Vert d’eau', Color(0xFF0E6E6B)),
  ('Sauge', Color(0xFF5E7C46)),
  ('Lavande', Color(0xFF6B5B95)),
  ('Corail', Color(0xFFB4533C)),
  ('Océan', Color(0xFF2F6E8E)),
  ('Miel', Color(0xFF9A6B12)),
  ('Rose', Color(0xFFA8456B)),
];

/// Réglages de chaque personne, gardés sur son téléphone.
class AppPrefs extends ChangeNotifier {
  AppPrefs(this._p, this._uid);
  final SharedPreferences _p;
  final String _uid;

  String _k(String key) => 'prefs:$_uid:$key';

  /// Couleur principale : -1 = celle de l'ambiance.
  int get accent => _p.getInt(_k('accent2')) ?? -1;
  set accent(int v) => _set('accent2', v);
  Color? get accentOverride => accent < 0
      ? null
      : accentChoices[accent.clamp(0, accentChoices.length - 1)].$2;

  /// Ambiance : cocon (par défaut), pro, douce, lin, sombre, ou auto (suit le téléphone).
  String get palette => _p.getString(_k('palette')) ?? 'cocon';
  set palette(String v) {
    _p.setString(_k('palette'), v);
    notifyListeners();
  }

  /// Police : -1 = celle de l'ambiance.
  int get font => _p.getInt(_k('font')) ?? -1;
  set font(int v) => _set('font', v);

  bool get sharpCorners => _p.getBool(_k('sharp')) ?? false;
  set sharpCorners(bool v) => _setBool('sharp', v);

  bool get remindLeave => _p.getBool(_k('remindLeave')) ?? true;
  set remindLeave(bool v) => _setBool('remindLeave', v);
  bool get remindDoses => _p.getBool(_k('remindDoses')) ?? true;
  set remindDoses(bool v) => _setBool('remindDoses', v);
  bool get remindRdv => _p.getBool(_k('remindRdv')) ?? true;
  set remindRdv(bool v) => _setBool('remindRdv', v);

  /// Vibrations de confirmation : 0 = aucune, 1 = légères, 2 = marquées.
  int get haptics => _p.getInt(_k('haptics')) ?? 1;
  set haptics(int v) {
    _p.setInt(_k('haptics'), v);
    notifyListeners();
  }

  bool get animations => _p.getBool(_k('animations')) ?? true;
  set animations(bool v) => _setBool('animations', v);

  /// Apparence complète ; [systemDark] sert à l'ambiance « auto ».
  KLook look({bool systemDark = false}) => KLook(
    palette: palette == 'auto' ? (systemDark ? 'sombre' : 'cocon') : palette,
    accent: accentOverride,
    font: font < 0
        ? null
        : KFont.values[font.clamp(0, KFont.values.length - 1)],
    sharp: sharpCorners,
    textScale: textScale,
    animations: animations,
    depth: depth,
  );

  bool get depth => _p.getBool(_k('depth')) ?? true;
  set depth(bool v) => _setBool('depth', v);

  /// Remet l'apparence par défaut.
  void resetLook() {
    for (final k in [
      'accent2',
      'palette',
      'font',
      'sharp',
      'textScale',
      'depth',
    ]) {
      _p.remove(_k(k));
    }
    notifyListeners();
  }

  /// 1.0, 1.15 ou 1.3.
  double get textScale => _p.getDouble(_k('textScale')) ?? 1.0;
  set textScale(double v) {
    _p.setDouble(_k('textScale'), v);
    notifyListeners();
  }

  bool get showQuestions => _p.getBool(_k('tabQuestions')) ?? true;
  set showQuestions(bool v) => _setBool('tabQuestions', v);
  bool get showAgenda => _p.getBool(_k('tabAgenda')) ?? true;
  set showAgenda(bool v) => _setBool('tabAgenda', v);
  bool get showDossier => _p.getBool(_k('tabDossier')) ?? true;
  set showDossier(bool v) => _setBool('tabDossier', v);

  String get kokoName => _p.getString(_k('kokoName')) ?? 'Koko';
  set kokoName(String v) {
    _p.setString(_k('kokoName'), v.trim().isEmpty ? 'Koko' : v.trim());
    notifyListeners();
  }

  KokoTone get kokoTone =>
      KokoTone.values[(_p.getInt(_k('kokoTone')) ?? 0).clamp(0, 2)];
  set kokoTone(KokoTone v) => _set('kokoTone', v.index);

  /// Koko accompagne aussi les autres pages (bulle flottante).
  bool get kokoFollow => kokoLevel != KokoLevel.off;

  /// Présence de Koko sur les pages (Masqué → Très présent).
  KokoLevel get kokoLevel {
    final v = _p.getInt(_k('kokoLevel'));
    if (v != null) return KokoLevel.values[v.clamp(0, 3)];
    // Ancien réglage on/off.
    return (_p.getBool(_k('kokoFollow')) ?? true)
        ? KokoLevel.normal
        : KokoLevel.off;
  }

  set kokoLevel(KokoLevel v) => _set('kokoLevel', v.index);

  /// Pointeur des leçons (index de CoachPointer, 0 = main de bébé).
  int get coachPointer => _p.getInt(_k('coachPointer')) ?? 0;
  set coachPointer(int v) => _set('coachPointer', v);

  bool get kokoOnHome => _p.getBool(_k('kokoOnHome')) ?? true;
  set kokoOnHome(bool v) => _setBool('kokoOnHome', v);

  /// Conseils écartés par la personne (« plus tard »), par identifiant.
  Set<String> get dismissed =>
      (_p.getStringList(_k('dismissed')) ?? const []).toSet();
  void dismiss(String id) {
    _p.setStringList(_k('dismissed'), [...dismissed, id]);
    notifyListeners();
  }

  void _set(String key, int v) {
    _p.setInt(_k(key), v);
    notifyListeners();
  }

  void _setBool(String key, bool v) {
    _p.setBool(_k(key), v);
    notifyListeners();
  }
}
