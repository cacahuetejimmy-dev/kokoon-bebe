import 'dart:async';

import 'package:kokoon_bebe/features/koko/koko_avatar.dart';
import 'package:kokoon_bebe/features/koko/koko_buddy.dart';

/// Les animations en boucle de Koko sont coupées pendant les tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  disableKokoAnimations();
  KokoBuddy.enabled = false;
  await testMain();
}
