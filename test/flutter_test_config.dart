import 'dart:async';

import 'package:kokoon_bebe/features/koko/koko_avatar.dart';

/// Les animations en boucle de Koko sont coupées pendant les tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  disableKokoAnimations();
  await testMain();
}
