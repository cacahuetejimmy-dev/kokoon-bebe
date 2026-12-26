import 'package:material_ui/material_ui.dart';

import '../../app/landscape.dart';
import '../../app/haptics.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/ai/kokoon_ai.dart';
import '../../core/models/journal.dart';
import '../../core/models/measurement.dart';
import '../../core/models/pediatric.dart';
import '../ai/ai_progress.dart';
import '../ai/consultation_ai.dart';
import '../agenda/pediatric_builder.dart';
import '../family_data/family_data.dart';
import 'journal_digest.dart';
import '../../app/koko_snack.dart';

Future<void> openPrepSummary(BuildContext context, String appointmentId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrepSummaryScreen(appointmentId: appointmentId),
      ),
    );

/// « Depuis le dernier RDV » : ce que le journal dit, en chiffres, puis la
/// synthèse de l'IA et des questions à ajouter en un geste.
class PrepSummaryScreen extends StatefulWidget {
  const PrepSummaryScreen({super.key, required this.appointmentId});
  final String appointmentId;
  @override
  State<PrepSummaryScreen> createState() => _PrepSummaryScreenState();
}

class _PrepSummaryScreenState extends State<PrepSummaryScreen> {
  AiJournalSummary? _ai;
  final _added = <String>{};

  Future<void> _summarize(String facts) async {
    final s = SessionScope.of(context);
    final ai = s.ai;
    final messenger = ScaffoldMessenger.of(context);
    if (ai == null) {
      messenger.showSnackBar(
        KokoSnackBar(content: Text('L’IA n’est pas activée.')),
      );
      return;
    }
    try {
      final r = await withAiProgress(
        context,
        message: 'L’IA relit le journal…',
        work: () => ai.summarizeJournal(facts),
      );
      if (!mounted) return;
      Haptics.success(context);
      setState(() => _ai = r);
    } catch (e) {
      messenger.showSnackBar(KokoSnackBar(content: Text(aiErrorText(e))));
    }
  }

  void _addQuestion(String text, Appointment a) {
    final s = SessionScope.of(context);
    s.questions.create(
      PediatricQuestion(
        s.questions.newMeta(),
        childId: a.childId,
        text: text,
        appointmentId: a.id,
      ),
    );
    Haptics.success(context);
    setState(() => _added.add(text));
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return KScaffold(
      appBar: AppBar(title: const Text('Depuis le dernier RDV')),
      body: PediatricBuilder(
        builder: (context, o, _) {
          final a = o.byId(widget.appointmentId);
          if (a == null) return const Center(child: Text('RDV introuvable.'));
          return FamilyDataBuilder(
            builder: (context, data) => StreamBuilder<List<JournalEntry>>(
              stream: s.journal.watchItems(),
              builder: (context, js) => StreamBuilder<List<Measurement>>(
                stream: s.measures.watchItems(),
                builder: (context, ms) {
                  final kid = data.child(a.childId);
                  final now = s.clock();
                  final to = a.scheduledAt.isBefore(now) ? a.scheduledAt : now;
                  final last =
                      [...o.past, ...o.upcoming]
                          .where(
                            (x) =>
                                x.childId == a.childId &&
                                x.id != a.id &&
                                x.status == AppointmentStatus.done &&
                                x.scheduledAt.isBefore(to),
                          )
                          .toList()
                        ..sort(
                          (x, y) => y.scheduledAt.compareTo(x.scheduledAt),
                        );
                  final from = last.isNotEmpty
                      ? last.first.scheduledAt
                      : (kid?.birthDate ??
                            to.subtract(const Duration(days: 30)));
                  final d = digestJournal(
                    entries: js.data ?? const [],
                    measures: ms.data ?? const [],
                    childId: a.childId,
                    from: from,
                    to: to,
                  );
                  final childLine = kid == null
                      ? 'Bébé.'
                      : 'Bébé : ${kid.firstName}, ${kid.ageLabel(now)}.';
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    children: [
                      Text(
                        last.isEmpty
                            ? 'Depuis la naissance ou le début du journal (${d.days} jours), pour le RDV du ${frDayShort(a.scheduledAt)}'
                            : 'Depuis le RDV du ${frDayShort(last.first.scheduledAt)} (${d.days} jours), pour le RDV du ${frDayShort(a.scheduledAt)}',
                        style: TextStyle(color: KColors.muted),
                      ),
                      const SizedBox(height: 12),
                      if (d.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Rien n’a été noté dans le journal sur cette période. '
                              'Notez repas, dodos et changes sur l’accueil : la '
                              'synthèse se remplira toute seule.',
                              style: TextStyle(color: KColors.muted),
                            ),
                          ),
                        ),
                      for (final (title, lines) in d.sections)
                        if (lines.isNotEmpty)
                          Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                10,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  for (final l in lines)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 3,
                                      ),
                                      child: Text('• $l'),
                                    ),
                                ],
                              ),
                            ),
                          ),
                      const SizedBox(height: 6),
                      if (_ai == null)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: d.isEmpty
                              ? null
                              : () => _summarize(d.asFacts(childLine)),
                          icon: const Icon(Icons.auto_awesome),
                          label: const Text('Synthèse et questions par l’IA'),
                        )
                      else ...[
                        Card(
                          color: KColors.warm,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.auto_awesome,
                                      color: KColors.accent,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Synthèse de l’IA',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(_ai!.summary),
                                const SizedBox(height: 8),
                                Text(
                                  'Résumé de vos notes, sans avis médical : '
                                  'c’est le pédiatre qui juge.',
                                  style: TextStyle(
                                    color: KColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_ai!.questions.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Questions à poser',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          for (final q in _ai!.questions)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(q),
                              trailing: _added.contains(q)
                                  ? const Icon(
                                      Icons.check_circle,
                                      color: Color(0xFF2E9E5B),
                                    )
                                  : TextButton(
                                      onPressed: () => _addQuestion(q, a),
                                      child: const Text('Ajouter'),
                                    ),
                            ),
                        ],
                      ],
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
