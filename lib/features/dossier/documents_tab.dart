import 'dart:typed_data';

import '../coach/coach.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../../core/models/evidence.dart';
import '../ai/prescription_ai.dart';
import '../evidence/evidence_service.dart';
import '../evidence/evidence_viewer.dart';
import '../../app/koko_snack.dart';

const docCategories = <(String, String, IconData)>[
  ('ordonnance', 'Ordonnances', Icons.receipt_long_outlined),
  ('analyse', 'Analyses et examens', Icons.science_outlined),
  ('courrier', 'Courriers et comptes-rendus', Icons.mail_outline),
  ('autre', 'Autres', Icons.description_outlined),
];

/// Ordonnances et papiers médicaux, photographiés et rangés par type, pour
/// les remontrer à un autre médecin.
class DocumentsTab extends StatelessWidget {
  const DocumentsTab({super.key, required this.child});
  final Child child;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<ClinicalEvidence>>(
      stream: s.evidence.watchItems(),
      builder: (context, snap) {
        final docs =
            (snap.data ?? const <ClinicalEvidence>[])
                .where(
                  (e) =>
                      e.childId == child.id && e.type == EvidenceType.document,
                )
                .toList()
              ..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: CoachTarget(
                    id: 'doc-photo',
                    child: FilledButton.icon(
                      onPressed: () => _add(context, camera: true),
                      icon: const Icon(Icons.document_scanner_outlined),
                      label: const Text('Photographier'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _add(context, camera: false),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Importer'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (docs.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Photographiez une ordonnance, une prise de sang ou un courrier : '
                  'il sera rangé ici, à montrer à un autre médecin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: KColors.muted),
                ),
              ),
            for (final (key, label, icon) in docCategories)
              if (docs.where((d) => (d.category ?? 'autre') == key).toList()
                  case final list when list.isNotEmpty) ...[
                SectionLabel('$label (${list.length})'),
                for (final d in list)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: _Thumb(evidence: d, icon: icon),
                      title: Text(d.title ?? label),
                      trailing: key == 'ordonnance' && s.ai != null
                          ? IconButton(
                              tooltip: 'Lire avec l’IA',
                              icon: const Icon(Icons.auto_awesome),
                              onPressed: () =>
                                  readPrescriptionWithAi(context, d),
                            )
                          : null,
                      subtitle: Text(
                        [
                          frDate(d.capturedAt),
                          if (d.context != null) d.context!,
                        ].join(' · '),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EvidenceViewer(
                            items: list,
                            index: list.indexOf(d),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
          ],
        );
      },
    );
  }

  Future<void> _add(BuildContext context, {required bool camera}) async {
    final s = SessionScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final r = await pickMedia(context, video: false, camera: camera);
    if (r == null || !context.mounted) return;
    final info = await showDialog<(String, String, String)>(
      context: context,
      builder: (_) => const _DocDialog(),
    );
    if (info == null) return;
    await saveEvidence(
      s,
      childId: child.id,
      type: EvidenceType.document,
      bytes: r.$1,
      ext: r.$2,
      mime: r.$3,
      source: camera ? EvidenceSource.inApp : EvidenceSource.imported,
      category: info.$1,
      title: info.$2,
      context: info.$3.isEmpty ? null : info.$3,
    );
    messenger.showSnackBar(
      KokoSnackBar(content: Text('Document rangé dans le dossier.')),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.evidence, required this.icon});
  final ClinicalEvidence evidence;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return SizedBox(
      width: 48,
      height: 48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: FutureBuilder<Uint8List?>(
          future: evidenceBytes(s, evidence),
          builder: (context, b) => b.data == null
              ? ColoredBox(
                  color: KColors.soft,
                  child: Icon(icon, color: KColors.sageDark),
                )
              : Image.memory(b.data!, fit: BoxFit.cover, cacheWidth: 120),
        ),
      ),
    );
  }
}

class _DocDialog extends StatefulWidget {
  const _DocDialog();
  @override
  State<_DocDialog> createState() => _DocDialogState();
}

class _DocDialogState extends State<_DocDialog> {
  String _cat = 'ordonnance';
  final _title = TextEditingController();
  final _from = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _from.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ranger le document'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (k, l, _) in docCategories)
                ChoiceChip(
                  label: Text(l.split(' ').first),
                  selected: _cat == k,
                  onSelected: (_) => setState(() => _cat = k),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'Titre (ex. Amoxicilline, bilan sanguin)',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _from,
            decoration: const InputDecoration(
              labelText: 'Médecin ou laboratoire',
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: () {
          final label = docCategories.firstWhere((c) => c.$1 == _cat).$2;
          Navigator.pop(context, (
            _cat,
            _title.text.trim().isEmpty
                ? label.split(' ').first.replaceAll(RegExp(r's$'), '')
                : _title.text.trim(),
            _from.text.trim(),
          ));
        },
        child: const Text('Ranger'),
      ),
    ],
  );
}
