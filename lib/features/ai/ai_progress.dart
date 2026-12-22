import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Lance [work] avec une fenêtre d'attente animée. La fenêtre se ferme
/// toujours, même si l'écran d'origine a été reconstruit entre-temps, et
/// l'attente est coupée au bout de [timeout].
Future<T> withAiProgress<T>(
  BuildContext context, {
  required String message,
  required Future<T> Function() work,
  Duration timeout = const Duration(seconds: 90),
}) async {
  final nav = Navigator.of(context, rootNavigator: true);
  var open = true;
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
  nav.push(route).whenComplete(() => open = false);
  try {
    return await work().timeout(
      timeout,
      onTimeout: () => throw TimeoutException('ai'),
    );
  } finally {
    if (open && route.isActive) nav.removeRoute(route);
  }
}
