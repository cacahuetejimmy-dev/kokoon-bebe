import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum KokoTone { doux, pro, bref }

extension KokoToneLabel on KokoTone {
  String get label => switch (this) {
    KokoTone.doux => 'Doux',
    KokoTone.pro => 'Professionnel',
    KokoTone.bref => 'Bref',
  };
}

/// Couleurs proposées pour l'app (la charte reste sauge par défaut).
const accentChoices = <(String, Color)>[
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

  int get accent => _p.getInt(_k('accent')) ?? 0;
  Color get accentColor =>
      accentChoices[accent.clamp(0, accentChoices.length - 1)].$2;
  set accent(int v) => _set('accent', v);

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
