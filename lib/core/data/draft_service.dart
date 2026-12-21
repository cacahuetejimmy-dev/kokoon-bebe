import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Brouillons des saisies en cours (question au pédiatre, compte-rendu,
/// transmission…), gardés sur le téléphone à chaque frappe.
///
/// Si l'app est fermée, l'appel coupe ou la batterie lâche au milieu d'une
/// saisie, rien n'est perdu : le brouillon est proposé à la réouverture.
class DraftService {
  DraftService(
    this._prefs, {
    this.debounce = const Duration(milliseconds: 400),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SharedPreferences _prefs;
  SharedPreferences get prefs => _prefs;
  final Duration debounce;
  final DateTime Function() _clock;
  final _timers = <String, Timer>{};

  static const _prefix = 'draft:';

  /// Garde [fields] pour la clé (ex. `question:new`, `report:rdv1`), après un court délai.
  void save(String key, Map<String, Object?> fields) {
    _timers[key]?.cancel();
    _timers[key] = Timer(debounce, () => saveNow(key, fields));
  }

  Future<void> saveNow(String key, Map<String, Object?> fields) async {
    _timers.remove(key)?.cancel();
    final empty = fields.values.every(
      (v) =>
          v == null ||
          (v is String && v.trim().isEmpty) ||
          (v is Iterable && v.isEmpty),
    );
    if (empty) {
      await _prefs.remove('$_prefix$key');
      return;
    }
    await _prefs.setString(
      '$_prefix$key',
      jsonEncode({'at': _clock().toIso8601String(), 'fields': fields}),
    );
  }

  /// Brouillon à reproposer, ou null.
  Draft? read(String key) {
    final raw = _prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return Draft(
        key,
        DateTime.parse(m['at'] as String),
        (m['fields'] as Map).cast<String, Object?>(),
      );
    } catch (_) {
      return null;
    }
  }

  /// À appeler quand la saisie est enregistrée ou volontairement abandonnée.
  Future<void> discard(String key) async {
    _timers.remove(key)?.cancel();
    await _prefs.remove('$_prefix$key');
  }

  List<String> keys() =>
      _prefs
          .getKeys()
          .where((k) => k.startsWith(_prefix))
          .map((k) => k.substring(_prefix.length))
          .toList()
        ..sort();

  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
  }
}

class Draft {
  const Draft(this.key, this.savedAt, this.fields);
  final String key;
  final DateTime savedAt;
  final Map<String, Object?> fields;
}
