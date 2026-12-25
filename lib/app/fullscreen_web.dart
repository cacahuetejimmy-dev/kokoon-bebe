import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Plein écran dans le navigateur : seulement après un toucher (règle des
/// navigateurs). Sur iPhone, l'appli ajoutée à l'écran d'accueil n'a déjà
/// plus de barre d'adresse et le bouton est masqué.
class Fullscreen {
  static final active = _watch();
  static bool get supported => web.document.fullscreenEnabled;
  static const automatic = false;

  static ValueNotifier<bool> _watch() {
    final n = ValueNotifier<bool>(web.document.fullscreenElement != null);
    web.document.addEventListener(
      'fullscreenchange',
      ((web.Event _) => n.value = web.document.fullscreenElement != null).toJS,
    );
    return n;
  }

  static void set(bool on) {
    if (on == active.value) return;
    if (on) {
      web.document.documentElement?.requestFullscreen().toDart.ignore();
    } else {
      web.document.exitFullscreen().toDart.ignore();
    }
  }
}
