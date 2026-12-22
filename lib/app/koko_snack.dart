import 'package:material_ui/material_ui.dart';

import '../features/koko/koko_avatar.dart';
import 'theme.dart';

/// Toutes les infos passent par l'assistant : chaque message éphémère
/// s'affiche dans une bulle de Koko, jamais en simple ligne en bas.
class KokoSnackBar extends SnackBar {
  KokoSnackBar({super.key, required Widget content, super.duration})
    : super(
        content: _KokoBubble(child: content),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 92),
      );
}

class _KokoBubble extends StatelessWidget {
  const _KokoBubble({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: KColors.card,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.all(3),
        child: const KokoAvatar(size: 40, happy: true, animate: false),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: KColors.warm,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomRight: Radius.circular(18),
              bottomLeft: Radius.circular(4),
            ),
            border: Border.all(color: KColors.accent.withValues(alpha: 0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: KColors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            child: child,
          ),
        ),
      ),
    ],
  );
}
