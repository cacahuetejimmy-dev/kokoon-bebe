import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/ai/demo_ai.dart';
import '../../core/ai/kokoon_ai.dart';
import '../../core/models/evidence.dart';
import '../../core/models/pediatric.dart';
import '../agenda/agenda_logic.dart';
import '../evidence/evidence_service.dart';
import 'ai_progress.dart';
import '../../app/koko_snack.dart';

/// Écoute l'enregistrement avec l'IA et propose réponses, mesures, conclusion
/// et consignes. Rien n'est enregistré sans validation des parents.
Future<void> summarizeWithAi(
  BuildContext context, {
  required ClinicalEvidence recording,
  required Appointment appointment,
  required PediatricOverview overview,
  required ConsultationReport report,
}) async {
  final s = SessionScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ai = s.ai;
  if (ai == null) {
    messenger.showSnackBar(
      KokoSnackBar(content: Text('L’IA n’est pas activée.')),
    );
    return;
  }
  final questions = overview.questions
      .where(
        (q) =>
            q.appointmentId == appointment.id ||
            q.status == QuestionStatus.pending,
      )
      .toList();
  final host = Navigator.of(context, rootNavigator: true).context;
  AiConsultation? result;
  Object? error;
  try {
    result = await withAiProgress(
      context,
      message: 'L’IA écoute la consultation…',
      work: () async {
        var audio = await evidenceBytes(
          s,
          recording,
        ).timeout(const Duration(seconds: 20), onTimeout: () => null);
        if (audio == null && ai is DemoAi) audio = Uint8List(0);
        if (audio == null) {
          throw StateError('Enregistrement introuvable sur ce téléphone.');
        }
        return ai.summarizeConsultation(
          audio: audio,
          mime: recording.mime ?? 'audio/mp4',
          questions: {for (final q in questions) q.id: q.text},
        );
      },
    );
  } catch (e) {
    error = e;
  }
  if (!context.mounted) context = host;
  if (!context.mounted) return;
  if (result == null) {
    messenger.showSnackBar(KokoSnackBar(content: Text(aiErrorText(error))));
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: KColors.cream,
    builder: (_) =>
        _Proposal(result: result!, questions: questions, report: report),
  );
}

String aiErrorText(Object? e) {
  if (e is TimeoutException) {
    return 'L’IA met trop de temps à répondre. Vérifiez la connexion et réessayez.';
  }
  final t = '$e';
  if (t.contains('API') &&
      (t.contains('not been used') ||
          t.contains('disabled') ||
          t.contains('enable'))) {
    return 'L’IA n’est pas encore activée dans Firebase (AI Logic).';
  }
  if (t.contains('App Check') ||
      t.contains('app-check') ||
      t.contains('AppCheck')) {
    return 'L’IA est bloquée par App Check. Dans Firebase > App Check > '
        'onglet API > Firebase AI Logic, laissez « Non appliqué ».';
  }
  if (t.contains('quota') || t.contains('429')) {
    return 'Quota gratuit de l’IA atteint pour aujourd’hui. Réessayez plus tard.';
  }
  return 'L’IA n’a pas pu répondre : $t';
}

class _Proposal extends StatefulWidget {
  const _Proposal({
    required this.result,
    required this.questions,
    required this.report,
  });
  final AiConsultation result;
  final List<PediatricQuestion> questions;
  final ConsultationReport report;
  @override
  State<_Proposal> createState() => _ProposalState();
}

class _ProposalState extends State<_Proposal> {
  late final _keep = <String>{
    for (final a in widget.result.answers) 'q:${a.questionId}',
    if (widget.result.weightKg != null) 'weightKg',
    if (widget.result.heightCm != null) 'heightCm',
    if (widget.result.headCm != null) 'headCm',
    if (widget.result.conclusion != null) 'conclusion',
    if (widget.result.instructions != null) 'instructions',
  };

  void _apply() {
    final s = SessionScope.of(context);
    final r = widget.result;
    for (final a in r.answers) {
      if (!_keep.contains('q:${a.questionId}')) continue;
      final q = widget.questions.where((q) => q.id == a.questionId).firstOrNull;
      if (q == null) continue;
      s.questions.update(q, {
        'status': QuestionStatus.asked.name,
        'answer': a.answer,
        'appointmentId': widget.report.appointmentId,
      });
    }
    final changes = <String, Object?>{
      if (_keep.contains('weightKg')) 'weightKg': r.weightKg,
      if (_keep.contains('heightCm')) 'heightCm': r.heightCm,
      if (_keep.contains('headCm')) 'headCm': r.headCm,
      if (_keep.contains('conclusion')) 'conclusion': r.conclusion,
      if (_keep.contains('instructions')) 'instructions': r.instructions,
    };
    if (changes.isNotEmpty) s.consultations.update(widget.report, changes);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      KokoSnackBar(content: Text('C’est ajouté au compte-rendu ✅')),
    );
  }

  Widget _tile(String key, String title, String value, {String? quote}) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: _keep.contains(key),
        onChanged: (v) =>
            setState(() => v! ? _keep.add(key) : _keep.remove(key)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(quote == null ? value : '$value\n$quote'),
      );

  String _n(double v, String unit) =>
      '${v.toString().replaceAll('.', ',')} $unit';

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Proposé par l’IA',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              'À vérifier : décochez ce qui est faux. L’audio original reste dans le dossier.',
              style: TextStyle(color: KColors.muted),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (r.summary != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        r.summary!,
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ),
                  for (final a in r.answers)
                    _tile(
                      'q:${a.questionId}',
                      widget.questions
                              .where((q) => q.id == a.questionId)
                              .firstOrNull
                              ?.text ??
                          'Question',
                      a.answer,
                      quote: a.quote,
                    ),
                  if (r.weightKg != null)
                    _tile('weightKg', 'Poids', _n(r.weightKg!, 'kg')),
                  if (r.heightCm != null)
                    _tile('heightCm', 'Taille', _n(r.heightCm!, 'cm')),
                  if (r.headCm != null)
                    _tile('headCm', 'Périmètre crânien', _n(r.headCm!, 'cm')),
                  if (r.conclusion != null)
                    _tile('conclusion', 'Conclusion', r.conclusion!),
                  if (r.instructions != null)
                    _tile('instructions', 'Consignes', r.instructions!),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _keep.isEmpty ? null : _apply,
                child: Text('Ajouter au compte-rendu (${_keep.length})'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
