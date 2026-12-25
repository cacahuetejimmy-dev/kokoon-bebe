import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Plein écran sur téléphone : les barres du système se cachent et
/// reviennent d'un glissement depuis le bord.
class Fullscreen {
  static final active = ValueNotifier<bool>(false);
  static bool get supported => true;

  /// Le plein écran peut démarrer tout seul quand on tourne le téléphone.
  static const automatic = true;

  static void set(bool on) {
    if (active.value == on) return;
    active.value = on;
    SystemChrome.setEnabledSystemUIMode(
      on ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    ).ignore();
  }
}
