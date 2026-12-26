import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../../core/models/family.dart';
import '../../app/koko_snack.dart';

Future<void> openFamilyScreen(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const FamilyScreen()));

/// Membres de la famille, invitations (autre parent, nounou, mamie) et
/// déconnexion.
class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return KScaffold(
      appBar: AppBar(title: const Text('Famille')),
      body: StreamBuilder<List<Member>>(
        stream: s.family.watchMembers(s.familyId),
        builder: (context, snap) {
          final members = snap.data ?? const <Member>[];
          final parents = members.where((m) => m.isParent).toList();
          final guests = members.where((m) => !m.isParent).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              const SectionLabel('Parents'),
              for (final m in parents) _MemberTile(member: m, me: s.me.uid),
              if (s.me.isParent && parents.length < 2)
                _InviteButton(
                  label: 'Inviter l’autre parent',
                  icon: Icons.person_add_alt_1,
                  kind: MemberKind.parent,
                ),
              const SizedBox(height: 16),
              const SectionLabel('Nounou, mamie, crèche'),
              if (guests.isEmpty)
                Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Elles voient seulement les enfants confiés, leurs prises de traitement et les RDV que vous leur confiez. Jamais le dossier médical.',
                    style: TextStyle(color: KColors.muted, height: 1.4),
                  ),
                ),
              for (final m in guests) _MemberTile(member: m, me: s.me.uid),
              if (s.me.isParent)
                _InviteButton(
                  label: 'Inviter une nounou, une mamie…',
                  icon: Icons.volunteer_activism_outlined,
                  kind: MemberKind.guest,
                ),
              if (s.signOut != null) ...[
                const SizedBox(height: 28),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    await s.signOut!();
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Se déconnecter'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member, required this.me});
  final Member member;
  final String me;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: Color(member.colorValue),
        child: Text(
          member.label.characters.first.toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      title: Text(
        member.uid == me ? '${member.label} (vous)' : member.label,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(member.isParent ? member.role.label : 'Accès limité'),
    ),
  );
}

class _InviteButton extends StatelessWidget {
  const _InviteButton({
    required this.label,
    required this.icon,
    required this.kind,
  });
  final String label;
  final IconData icon;
  final MemberKind kind;

  Future<void> _invite(BuildContext context) async {
    final s = SessionScope.of(context);
    var guestLabel = '';
    var guestRole = 'nounou';
    if (kind == MemberKind.guest) {
      final r = await showDialog<(String, String)>(
        context: context,
        builder: (_) => const _GuestNameDialog(),
      );
      if (r == null || r.$1.trim().isEmpty) return;
      guestLabel = r.$1.trim();
      guestRole = r.$2;
    }
    final kids = await s.children.watchItems().first;
    final invite = s.family
        .createInvite(
          familyId: s.familyId,
          kind: kind,
          label: guestLabel,
          scope: kind == MemberKind.guest
              ? GuestScope(
                  childIds: [for (final Child k in kids) k.id],
                  role: guestRole,
                )
              : null,
        )
        .value;
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: KColors.cream,
      builder: (_) => _InviteCodeSheet(invite: invite),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: FilledButton.tonalIcon(
      onPressed: () => _invite(context),
      icon: Icon(icon),
      label: Text(label),
    ),
  );
}

class _GuestNameDialog extends StatefulWidget {
  const _GuestNameDialog();
  @override
  State<_GuestNameDialog> createState() => _GuestNameDialogState();
}

class _GuestNameDialogState extends State<_GuestNameDialog> {
  final _c = TextEditingController();
  String _role = 'nounou';
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Qui invitez-vous ?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final (k, l) in [
              ('nounou', 'Nounou'),
              ('mamie', 'Mamie / famille'),
              ('creche', 'Crèche'),
            ])
              ChoiceChip(
                label: Text(l),
                selected: _role == k,
                onSelected: (_) => setState(() => _role = k),
              ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Ex. Mamie Josette, Nounou Sarah',
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, (_c.text, _role)),
        child: const Text('Créer le code'),
      ),
    ],
  );
}

class _InviteCodeSheet extends StatelessWidget {
  const _InviteCodeSheet({required this.invite});
  final Invite invite;

  @override
  Widget build(BuildContext context) {
    final code = invite.code;
    final pretty = '${code.substring(0, 3)} ${code.substring(3)}';
    final who = invite.kind == MemberKind.parent
        ? 'l’autre parent'
        : invite.label;
    final message =
        'Rejoins la famille sur Kokoon Bébé : crée ton compte, puis « Rejoindre avec un code » et tape $pretty (valable 7 jours).';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Code pour $who',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: KColors.card,
              borderRadius: BorderRadius.circular(KColors.radius),
              border: Border.all(color: KColors.sage, width: 2),
            ),
            child: Text(
              pretty,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 36,
                letterSpacing: 4,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Sur l’autre téléphone : créer un compte, puis « Rejoindre avec un code ». Le code sert une seule fois et expire dans 7 jours.',
            style: TextStyle(color: KColors.muted, height: 1.4),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: message));
              ScaffoldMessenger.of(context).showSnackBar(
                KokoSnackBar(
                  content: Text('Message copié, à coller dans un SMS.'),
                ),
              );
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copier le message à envoyer'),
          ),
        ],
      ),
    );
  }
}
