import 'dart:async';

import 'package:kokoon_bebe/features/koko/koko_avatar.dart';
import 'package:kokoon_bebe/features/koko/koko_buddy.dart';
import 'package:kokoon_bebe/features/welcome/demo_tour.dart';
import 'package:kokoon_bebe/features/widgets/home_widget_sync.dart';

/// Les animations en boucle de Koko sont coupées pendant les tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  disableKokoAnimations();
  KokoBuddy.enabled = false;
  HomeWidgetSync.disabled = true;
  DemoTour.enabled = false;
  await testMain();
}
