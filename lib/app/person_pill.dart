import 'package:material_ui/material_ui.dart';

import '../demo/demo_session.dart';
import '../features/family/family_screen.dart';
import 'session.dart';
import 'theme.dart';

/// Donné par la démo : change la personne qui tient le téléphone.
class PersonSwitch extends InheritedWidget {
  const PersonSwitch({super.key, required this.onSwitch, required super.child});
  final ValueChanged<String> onSwitch;

  static PersonSwitch? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PersonSwitch>();

  @override
  bool updateShouldNotify(PersonSwitch old) => old.onSwitch != onSwitch;
}

/// La pastille « ● Maman ▾ » en haut de l'accueil, comme sur la maquette.
/// Dans la démo, elle fait passer de Maman à Papa ou à la nounou ; dans la
/// vraie app, elle montre qui est connecté et ouvre la famille.
class PersonPill extends StatelessWidget {
  const PersonPill({super.key});

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final me = s.me;
    final sw = PersonSwitch.maybeOf(context);
    final name = sw != null ? demoPersonLabel(me.uid) : me.label;
    return Tooltip(
      message: sw == null ? 'Famille et invitations' : 'Changer de personne',
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(
          side: BorderSide(color: KColors.line, width: 1.5),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () =>
              sw == null ? openFamilyScreen(context) : _pick(context, sw),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Color(me.colorValue),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const Icon(Icons.expand_more, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context, PersonSwitch sw) async {
    final me = SessionScope.of(context).me.uid;
    final who = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: KColors.cream,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Voir l’application comme…',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            for (final uid in demoPeople)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: demoPersonColor(uid),
                  child: Text(
                    demoPersonLabel(uid).characters.first,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  demoPersonLabel(uid),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(switch (uid) {
                  'papa' => 'L’autre parent : il voit tout, en direct',
                  'sarah' => 'Accès limité : transmissions, prises, RDV confié',
                  _ => 'Parent',
                }),
                trailing: uid == me ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, uid),
              ),
          ],
        ),
      ),
    );
    if (who != null && who != me) sw.onSwitch(who);
  }
}
