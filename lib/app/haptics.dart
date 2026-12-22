import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'session.dart';

/// Vibrations qui font « sentir » une action : validé, enregistré, attention.
/// Réglable par chaque personne (Réglages > Apparence > Vibrations).
abstract final class Haptics {
  static int _level(BuildContext context) {
    try {
      return SessionScope.of(context).prefs.haptics;
    } catch (_) {
      return 1;
    }
  }

  /// Petit retour au toucher (choix, sein gauche/droit…).
  static void tap(BuildContext context) {
    if (_level(context) == 0) return;
    HapticFeedback.selectionClick();
  }

  /// Action validée ou enregistrée : un « tac » franc.
  static void success(BuildContext context) {
    switch (_level(context)) {
      case 0:
        return;
      case 1:
        HapticFeedback.lightImpact();
      default:
        HapticFeedback.mediumImpact();
        Future<void>.delayed(
          const Duration(milliseconds: 90),
          HapticFeedback.lightImpact,
        );
    }
  }

  /// Fin d'une étape importante (RDV terminé, compte-rendu validé).
  static void done(BuildContext context) {
    final l = _level(context);
    if (l == 0) return;
    HapticFeedback.mediumImpact();
    Future<void>.delayed(
      const Duration(milliseconds: 120),
      l == 2 ? HapticFeedback.heavyImpact : HapticFeedback.mediumImpact,
    );
  }

  /// Attention : suppression, alerte.
  static void warn(BuildContext context) {
    if (_level(context) == 0) return;
    HapticFeedback.heavyImpact();
  }
}
