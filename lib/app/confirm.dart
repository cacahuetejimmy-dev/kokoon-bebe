import 'package:material_ui/material_ui.dart';

import 'haptics.dart';
import 'theme.dart';

/// Demande confirmation avant toute suppression (pas de « Annuler » après
/// coup en bas de l'écran).
Future<bool> confirmDelete(
  BuildContext context,
  String title, {
  String? message,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: Icon(Icons.delete_outline, color: KColors.alert, size: 32),
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Non, garder'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: KColors.alert),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Oui, supprimer'),
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) Haptics.warn(context);
  return ok == true;
}
