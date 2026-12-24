import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/ai/kokoon_ai.dart';
import '../../core/models/evidence.dart';
import '../../core/models/treatment.dart';
import '../evidence/evidence_service.dart';
import '../treatments/treatments_screen.dart';
import 'ai_progress.dart';
import 'consultation_ai.dart';
import '../../app/koko_snack.dart';

/// Lit une ordonnance photographiée et propose les traitements, à valider.
Future<void> readPrescriptionWithAi(
  BuildContext context,
  ClinicalEvidence doc,
) async {
  final s = SessionScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ai = s.ai;
  if (ai == null) {
    messenger.showSnackBar(
      KokoSnackBar(content: Text('L’IA n’est pas activée.')),
    );
    return;
  }
  final host = Navigator.of(context, rootNavigator: true).context;
  List<AiMedication>? meds;
  Object? error;
  try {
    meds = await withAiProgress(
      context,
      message: 'L’IA lit l’ordonnance…',
      work: () async {
        final bytes = await evidenceBytes(s, doc);
        if (bytes == null) throw StateError('Photo introuvable.');
        return ai.readPrescription(bytes, doc.mime ?? 'image/jpeg');
      },
    );
  } catch (e) {
    error = e;
  }
  if (!context.mounted) context = host;
  if (!context.mounted) return;
  if (meds == null || meds.isEmpty) {
    messenger.showSnackBar(
      KokoSnackBar(
        content: Text(
          meds == null ? aiErrorText(error) : 'Aucun médicament lu.',
        ),
      ),
    );
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: KColors.cream,
    builder: (_) => _MedsSheet(meds: meds!, doc: doc),
  );
}

class _MedsSheet extends StatefulWidget {
  const _MedsSheet({required this.meds, required this.doc});
  final List<AiMedication> meds;
  final ClinicalEvidence doc;
  @override
  State<_MedsSheet> createState() => _MedsSheetState();
}

class _MedsSheetState extends State<_MedsSheet> {
  late final _keep = {
    for (var i = 0; i < widget.meds.length; i++)
      // Sans dose lue, le parent doit cocher lui-même après vérification.
      if (widget.meds[i].slots.isNotEmpty && widget.meds[i].dose.isNotEmpty) i,
  };

  void _create() {
    final s = SessionScope.of(context);
    final today = s.clock();
    final start = DateTime(today.year, today.month, today.day);
    for (final i in _keep) {
      final m = widget.meds[i];
      final slots = [
        for (final name in m.slots)
          ?DoseSlot.values.where((d) => d.name == name).firstOrNull,
      ];
      s.treatments.create(
        Treatment(
          s.treatments.newMeta(),
          childId: widget.doc.childId,
          medication: m.name,
          dose: m.dose,
          plans: [
            for (final d in slots)
              DosePlan(
                slot: d,
                minutes: d.defaultMinutes,
                giver: d.daytime ? Giver.selonGarde : Giver.parents,
              ),
          ],
          startDate: start,
          endDate: m.days == null
              ? null
              : start.add(Duration(days: m.days! - 1)),
          notes: [
            ?m.notes,
            'Lu sur l’ordonnance par l’IA, vérifié par ${s.me.label}.',
          ].join(' '),
          appointmentId: widget.doc.appointmentId,
        ),
      );
    }
    Navigator.pop(context);
    openTreatments(context);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Lu sur l’ordonnance',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              'Comparez avec le papier. Les mots en orange sont incertains. '
              'Vous pourrez changer qui donne chaque prise ensuite.',
              style: TextStyle(color: KColors.muted),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final (i, m) in widget.meds.indexed)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _keep.contains(i),
                      onChanged: (v) =>
                          setState(() => v! ? _keep.add(i) : _keep.remove(i)),
                      title: Text(
                        m.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: [
                                m.dose.isEmpty
                                    ? 'dose non lue, voir l’ordonnance'
                                    : m.dose,
                                if (m.slots.isNotEmpty) m.slots.join(', '),
                                m.days == null
                                    ? 'durée non lue'
                                    : '${m.days} jours',
                                if (m.notes != null) m.notes!,
                              ].join(' · '),
                            ),
                            if (m.uncertain.isNotEmpty)
                              TextSpan(
                                text:
                                    '\nÀ vérifier : ${m.uncertain.join(', ')}',
                                style: TextStyle(
                                  color: KColors.important,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _keep.isEmpty ? null : _create,
                child: Text(
                  'Créer ${_keep.length} traitement${_keep.length > 1 ? 's' : ''}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
