import 'package:material_ui/material_ui.dart';

import '../../app/landscape.dart';
import '../../app/person_pill.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/entity.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/treatment.dart';
import '../agenda/care_tab.dart';
import '../consultation/answer_sheet.dart';
import '../family_data/family_data.dart';
import '../sos/sos_screen.dart';
import '../transmissions/transmission_sheet.dart';
import '../transmissions/transmissions_feed.dart';
import '../treatments/dose_tile.dart';

/// Accueil de la nounou, de mamie ou de la crèche : enfants confiés, garde du
/// jour, prises à donner, transmissions, RDV confiés. Jamais le dossier.
class GuestHome extends StatefulWidget {
  const GuestHome({super.key});
  @override
  State<GuestHome> createState() => _GuestHomeState();
}

class _GuestHomeState extends State<GuestHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return KScaffold(
      side: [
        SideTabs(
          const ['Aujourd’hui', 'SOS'],
          index: _tab,
          select: (i) => setState(() => _tab = i),
        ),
      ],
      body: IndexedStack(
        index: _tab,
        children: const [_GuestToday(), SosScreen()],
      ),
      bottomNavigationBar: Land.of(context)
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  label: 'Aujourd’hui',
                ),
                NavigationDestination(
                  icon: Icon(Icons.sos_outlined),
                  label: 'SOS',
                ),
              ],
            ),
    );
  }
}

Giver guestGiver(String role) =>
    Giver.values.where((g) => g.name == role).firstOrNull ?? Giver.nounou;

class _GuestToday extends StatelessWidget {
  const _GuestToday();

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final me = s.me;
    final giver = guestGiver(me.scope?.role ?? 'nounou');
    return SafeArea(
      child: FamilyDataBuilder(
        builder: (context, data) {
          final kids = data.children;
          final now = data.now;
          final myDoses = [
            for (final k in kids)
              ...data.dosesOn(k.id, now).where((d) => d.giver == giver),
          ]..sort((a, b) => a.due.compareTo(b.due));
          final access = me.scope?.appointmentAccess ?? const {};
          final entrusted = access.entries
              .where((e) => now.isBefore(e.value))
              .map((e) => e.key)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Bonjour ${me.label}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (PersonSwitch.maybeOf(context) != null) const PersonPill(),
                  if (s.signOut != null)
                    IconButton(
                      tooltip: 'Se déconnecter',
                      icon: const Icon(Icons.logout),
                      onPressed: s.signOut,
                    ),
                ],
              ),
              Text(
                kids.isEmpty
                    ? 'Aucun enfant ne vous est confié pour l’instant.'
                    : 'Vous gardez ${kids.map((k) => '${k.firstName} (${k.ageLabel(now)})').join(', ')}',
                style: TextStyle(color: KColors.muted),
              ),
              const SizedBox(height: 14),
              for (final k in kids)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      Icons.child_friendly_outlined,
                      color: KColors.sageDark,
                    ),
                    title: Text(
                      '${k.firstName} aujourd’hui',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      [
                        careSummary(
                          data.careDay(k.id, now),
                          data.planOf(k.id)?.leaveReminderMinutes ?? 40,
                        ),
                        if (k.allergies.isNotEmpty)
                          'Allergies : ${k.allergies.join(', ')}',
                      ].join('\n'),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: kids.isEmpty
                      ? null
                      : () => showTransmissionSheet(context, children: kids),
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Transmettre aux parents'),
                ),
              ),
              const SizedBox(height: 14),
              if (myDoses.isNotEmpty) ...[
                SectionLabel(
                  'Vos prises à donner (${myDoses.where((d) => d.done).length}/${myDoses.length})',
                ),
                for (final d in myDoses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DoseTile(
                      dose: d,
                      showChild: kids.length > 1
                          ? data.child(d.treatment.childId)?.firstName
                          : null,
                    ),
                  ),
                const SizedBox(height: 6),
              ],
              const TransmissionsFeed(title: 'Vos transmissions'),
              for (final id in entrusted) _EntrustedAppointment(id: id),
            ],
          );
        },
      ),
    );
  }
}

/// RDV confié par les parents : l'invité voit les questions à poser et note
/// les réponses.
class _EntrustedAppointment extends StatelessWidget {
  const _EntrustedAppointment({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder(
      stream: s.appointments.ref.doc(id).snapshots(),
      builder: (context, snap) {
        final raw = snap.data?.data();
        if (raw == null) return const SizedBox.shrink();
        final a = Appointment.fromMap(
          EntityMeta.fromMap(id, raw.cast<String, Object?>()),
          raw.cast<String, Object?>(),
        );
        return Card(
          color: KColors.warm,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vous accompagnez ce RDV',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                Text(
                  '${capitalize(frDay(a.scheduledAt))} · ${frTime(a.scheduledAt)}${a.reasonDetail == null ? '' : ' · ${a.reasonDetail}'}',
                ),
                const SizedBox(height: 8),
                StreamBuilder(
                  stream: s.questions.watch(
                    query: (q) => q.where('appointmentId', isEqualTo: id),
                  ),
                  builder: (context, qs) {
                    final list = qs.data?.items ?? const <PediatricQuestion>[];
                    if (list.isEmpty) {
                      return Text(
                        'Pas de question des parents pour ce RDV.',
                        style: TextStyle(color: KColors.muted),
                      );
                    }
                    return Column(
                      children: [
                        for (final q in list)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              q.status == QuestionStatus.asked
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: q.status == QuestionStatus.asked
                                  ? KColors.sageDark
                                  : KColors.muted,
                            ),
                            title: Text(q.text),
                            subtitle: q.answer == null ? null : Text(q.answer!),
                            onTap: () => showAnswerSheet(context, q, a),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
