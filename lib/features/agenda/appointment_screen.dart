import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../questions/add_question_sheet.dart';
import '../questions/questions_screen.dart';
import 'pediatric_builder.dart';

/// Mémo automatique des RDV avec vaccin (expérience d'Elodie).
const vaccinePrep = [
  (
    'patch',
    'Poser les patchs anesthésiants',
    '45 min à 1 h avant le RDV, aux endroits indiqués par le médecin.',
  ),
  (
    'frigo',
    'Sortir les vaccins du frigo',
    'Ceux achetés en pharmacie, à emporter dans un sac isotherme.',
  ),
  (
    'carnet',
    'Prendre le carnet de santé',
    'Le médecin y note le vaccin et le numéro de lot.',
  ),
  (
    'doliprane',
    'Doliprane à la maison',
    'En cas de fièvre après le vaccin, selon la dose indiquée par le médecin.',
  ),
];

class AppointmentScreen extends StatelessWidget {
  const AppointmentScreen({super.key, required this.appointmentId});
  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return PediatricBuilder(
      builder: (context, o, _) {
        final a = o.byId(appointmentId);
        if (a == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Ce RDV n’existe plus.')),
          );
        }
        final qs = o.openFor(a);
        final pro = o.practitionerOf(a);
        return Scaffold(
          appBar: AppBar(title: const Text('Fiche du RDV')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${capitalize(frDay(a.scheduledAt))} · ${frTime(a.scheduledAt)}',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(o.whoOf(a), style: const TextStyle(fontSize: 15)),
                      Text(
                        [
                          if (pro?.address != null) pro!.address!,
                          o.reasonOf(a),
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 13,
                          color: KColors.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        capitalize(relativeDay(a.scheduledAt, s.clock())),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: KColors.sageDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (a.withVaccine) ...[
                const SizedBox(height: 12),
                Material(
                  color: KColors.warm,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Avant de partir (${a.prepDone.length}/${vaccinePrep.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'RDV avec vaccin : ces rappels sont ajoutés tout seuls. Cochés ici, ils le sont pour les deux parents.',
                          style: TextStyle(fontSize: 13, height: 1.4),
                        ),
                        const SizedBox(height: 6),
                        for (final (key, title, sub) in vaccinePrep)
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: a.prepDone.contains(key),
                            title: Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(sub),
                            onChanged: (v) => s.appointments.update(a, {
                              'prepDone': v == true
                                  ? [...a.prepDone, key]
                                  : a.prepDone.where((x) => x != key).toList(),
                            }),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SectionLabel('Questions à poser (${qs.length})'),
                  ),
                  TextButton.icon(
                    onPressed: () => showQuestionSheet(
                      context,
                      overview: o,
                      childId: a.childId,
                      targetAppointmentId: a.id,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text(
                      'Ajouter',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              if (qs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Pas encore de question pour ce RDV.',
                    style: TextStyle(color: KColors.muted),
                  ),
                ),
              for (final q in qs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: QuestionTile(question: q, overview: o),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: o.isToday(a)
                      ? KColors.alert
                      : const Color(0xFF9AA88E),
                ),
                icon: const Icon(Icons.mic),
                label: const Text('Démarrer la consultation'),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      o.isToday(a)
                          ? 'Le mode consultation (accord, enregistrement, questions) arrive à la prochaine étape.'
                          : 'Le mode consultation s’ouvre le jour du RDV.',
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
