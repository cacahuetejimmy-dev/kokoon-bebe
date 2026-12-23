import 'dart:async';

import '../coach/coach.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/media/sound_recorder.dart';
import '../../core/models/child.dart';
import '../../core/models/evidence.dart';
import '../../core/models/pediatric.dart';
import 'evidence_service.dart';
import 'evidence_viewer.dart';
import 'video_review.dart';
import '../../app/koko_snack.dart';
import '../agenda/pediatric_builder.dart';

/// Preuves d'un enfant : photos, vidéos, sons. Ce qui est pris ici ne va
/// jamais dans la galerie du téléphone.
class EvidenceTab extends StatefulWidget {
  const EvidenceTab({super.key, required this.child});
  final Child child;
  @override
  State<EvidenceTab> createState() => _EvidenceTabState();
}

class _EvidenceTabState extends State<EvidenceTab> {
  EvidenceType? _filter;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<ClinicalEvidence>>(
      stream: s.evidence.watchItems(),
      builder: (context, snap) {
        final all =
            (snap.data ?? const <ClinicalEvidence>[])
                .where(
                  (e) =>
                      e.childId == widget.child.id &&
                      e.type != EvidenceType.document,
                )
                .toList()
              ..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
        final items = _filter == null
            ? all
            : all.where((e) => e.type == _filter).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: CoachTarget(
                    id: 'ev-photo',
                    child: Row(
                      children: [
                        _AddButton(
                          Icons.photo_camera_outlined,
                          'Photo',
                          () => _capture(context, video: false),
                        ),
                      ],
                    ),
                  ),
                ),
                _AddButton(
                  Icons.videocam_outlined,
                  'Vidéo',
                  () => _capture(context, video: true),
                ),
                _AddButton(Icons.mic_none, 'Son', () => _sound(context)),
                _AddButton(
                  Icons.photo_library_outlined,
                  'Importer',
                  () => _import(context),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Pris ici, rien ne va dans votre galerie. Partagé avec l’autre parent, jamais avec la nounou.',
              style: TextStyle(color: KColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final (t, l) in <(EvidenceType?, String)>[
                  (null, 'Tout (${all.length})'),
                  (EvidenceType.photo, 'Photos'),
                  (EvidenceType.video, 'Vidéos'),
                  (EvidenceType.audio, 'Sons'),
                ])
                  ChoiceChip(
                    label: Text(l),
                    selected: _filter == t,
                    onSelected: (_) => setState(() => _filter = t),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Une éruption, une toux, une selle inhabituelle ? '
                  'Prenez-la ici pour la montrer au pédiatre.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: KColors.muted),
                ),
              )
            else
              // Rangées par RDV : chaque preuve dit pour quel RDV elle est.
              PediatricBuilder(
                builder: (context, o, _) {
                  final groups = <String?, List<ClinicalEvidence>>{};
                  for (final e in items) {
                    final id = o.byId(e.appointmentId) == null
                        ? null
                        : e.appointmentId;
                    groups.putIfAbsent(id, () => []).add(e);
                  }
                  final keys = groups.keys.toList()
                    ..sort((a, b) {
                      if (a == null) return 1;
                      if (b == null) return -1;
                      return o
                          .byId(b)!
                          .scheduledAt
                          .compareTo(o.byId(a)!.scheduledAt);
                    });
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final k in keys) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 6),
                          child: Row(
                            children: [
                              Icon(
                                k == null
                                    ? Icons.event_busy_outlined
                                    : Icons.event_available,
                                size: 18,
                                color: KColors.accent,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  k == null
                                      ? 'Sans RDV (${groups[k]!.length})'
                                      : '${evidenceRdvLabel(o.byId(k)!, o.whoOf(o.byId(k)!))} (${groups[k]!.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                          children: [
                            for (final e in groups[k]!)
                              _Thumb(evidence: e, all: items),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Future<String?> _nextAppointment(AppSession s) async {
    final appts = await s.appointments.watchItems().first;
    final now = s.clock();
    final next =
        appts
            .where(
              (a) =>
                  a.childId == widget.child.id &&
                  a.scheduledAt.isAfter(now) &&
                  a.status != AppointmentStatus.cancelled,
            )
            .toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return next.firstOrNull?.id;
  }

  Future<void> _store(
    BuildContext context, {
    required EvidenceType type,
    required Uint8List bytes,
    required String ext,
    required String mime,
    EvidenceSource source = EvidenceSource.inApp,
    double? seconds,
  }) async {
    final s = SessionScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _NoteDialog(),
    );
    if (note == null) return; // annulé
    try {
      final e = await saveEvidence(
        s,
        childId: widget.child.id,
        type: type,
        bytes: bytes,
        ext: ext,
        mime: mime,
        source: source,
        context: note.isEmpty ? null : note,
        appointmentId: await _nextAppointment(s),
        durationSeconds: seconds,
      );
      if (e != null && e.storagePath != null && context.mounted) {
        final what = switch (type) {
          EvidenceType.video => 'Vidéo enregistrée',
          EvidenceType.audio => 'Son enregistré',
          _ => 'Photo enregistrée',
        };
        await showSavedBadge(
          context,
          '$what\ndans les preuves de ${widget.child.firstName}',
        );
        return;
      }
      messenger.showSnackBar(
        KokoSnackBar(
          content: Text(
            e == null
                ? 'Fichier trop lourd pour être gardé ici.'
                : 'Enregistré sur ce téléphone (trop lourd pour être partagé).',
          ),
        ),
      );
    } catch (err) {
      messenger.showSnackBar(KokoSnackBar(content: Text('$err')));
    }
  }

  Future<void> _capture(BuildContext context, {required bool video}) async {
    var r = await pickMedia(context, video: video, camera: true);
    // Vidéo : on la revoit et on la valide avant de l'enregistrer.
    while (video && r != null) {
      if (!context.mounted) return;
      final choice = await reviewVideo(context, r.$1, r.$2);
      if (choice == null) return;
      if (choice == VideoReview.keep) break;
      if (!context.mounted) return;
      r = await pickMedia(context, video: true, camera: true);
    }
    if (r == null || !context.mounted) return;
    await _store(
      context,
      type: video ? EvidenceType.video : EvidenceType.photo,
      bytes: r.$1,
      ext: r.$2,
      mime: r.$3,
    );
  }

  Future<void> _import(BuildContext context) async {
    final video = await showModalBottomSheet<bool>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_outlined),
              title: const Text('Une photo'),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.movie_outlined),
              title: const Text('Une vidéo'),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (video == null || !context.mounted) return;
    final r = await pickMedia(context, video: video, camera: false);
    if (r == null || !context.mounted) return;
    if (video) {
      final ok = await reviewVideo(context, r.$1, r.$2, canRetake: false);
      if (ok != VideoReview.keep || !context.mounted) return;
    }
    await _store(
      context,
      type: video ? EvidenceType.video : EvidenceType.photo,
      bytes: r.$1,
      ext: r.$2,
      mime: r.$3,
      source: EvidenceSource.imported,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        KokoSnackBar(
          duration: Duration(seconds: 6),
          content: Text(
            'Copie rangée dans Kokoon. Vous pouvez supprimer l’original de votre galerie.',
          ),
        ),
      );
    }
  }

  Future<void> _sound(BuildContext context) async {
    final r = await showModalBottomSheet<(Uint8List, String, String, double)>(
      context: context,
      isDismissible: false,
      showDragHandle: true,
      backgroundColor: KColors.cream,
      builder: (_) => const SoundSheet(
        title: 'Enregistrer un son',
        hint: 'Toux, respiration, pleurs…',
      ),
    );
    if (r == null || !context.mounted) return;
    await _store(
      context,
      type: EvidenceType.audio,
      bytes: r.$1,
      ext: r.$2,
      mime: r.$3,
      seconds: r.$4,
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 10),
        ),
        child: Column(
          children: [
            Icon(icon),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    ),
  );
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog();
  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Une précision ?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _c,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Ex. après le repas, au coucher',
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final q in [
              'après le repas',
              'au coucher',
              'au réveil',
              'depuis ce matin',
            ])
              ActionChip(label: Text(q), onPressed: () => _c.text = q),
          ],
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _c.text.trim()),
        child: const Text('Ranger'),
      ),
    ],
  );
}

/// « RDV du 9 janv. · Dr Martin » (ou « RDV imprévu … »).
String evidenceRdvLabel(Appointment a, String who) =>
    'RDV du ${frDayShort(a.scheduledAt)} · $who';

class _Thumb extends StatelessWidget {
  const _Thumb({required this.evidence, required this.all});
  final ClinicalEvidence evidence;
  final List<ClinicalEvidence> all;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final e = evidence;
    Widget icon(IconData i) => Container(
      color: KColors.soft,
      child: Icon(i, size: 36, color: KColors.sageDark),
    );
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => EvidenceViewer(items: all, index: all.indexOf(e)),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (e.type == EvidenceType.photo || e.type == EvidenceType.document)
              FutureBuilder<Uint8List?>(
                future: evidenceBytes(s, e),
                builder: (context, b) => b.data == null
                    ? icon(Icons.image_outlined)
                    : Image.memory(b.data!, fit: BoxFit.cover, cacheWidth: 300),
              )
            else
              icon(
                e.type == EvidenceType.video
                    ? Icons.play_circle_outline
                    : Icons.graphic_eq,
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: Colors.black45,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  '${frDayShort(e.capturedAt)} · ${frTime(e.capturedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Feuille d'enregistrement d'un son : démarrer, pause, terminer.
class SoundSheet extends StatefulWidget {
  const SoundSheet({super.key, required this.title, this.hint});
  final String title;
  final String? hint;
  @override
  State<SoundSheet> createState() => _SoundSheetState();
}

class _SoundSheetState extends State<SoundSheet> {
  final _rec = SoundRecorder();
  bool _on = false;
  bool _denied = false;
  final _watch = Stopwatch();
  Timer? _tick;
  double _level = 0;
  StreamSubscription<double>? _levels;

  @override
  void dispose() {
    _tick?.cancel();
    _levels?.cancel();
    _rec.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final ok = await _rec.start();
    if (!ok) {
      setState(() => _denied = true);
      return;
    }
    _watch.start();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    _levels = _rec.levels().listen((l) => setState(() => _level = l));
    setState(() => _on = true);
  }

  Future<void> _stop() async {
    _watch.stop();
    final bytes = await _rec.stop();
    if (!mounted) return;
    Navigator.pop(
      context,
      bytes == null
          ? null
          : (bytes, _rec.ext, _rec.mime, _watch.elapsed.inMilliseconds / 1000),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _watch.elapsed;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          if (widget.hint != null)
            Text(widget.hint!, style: TextStyle(color: KColors.muted)),
          const SizedBox(height: 16),
          Text(
            '${t.inMinutes}:${(t.inSeconds % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: _on ? _level : 0, minHeight: 6),
          const SizedBox(height: 16),
          if (_denied)
            Text(
              'Le micro est refusé. Autorisez-le dans les réglages du téléphone.',
              style: TextStyle(color: KColors.alert),
            ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await _rec.cancel();
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Annuler'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: KColors.alert),
                  onPressed: _on ? _stop : _start,
                  icon: Icon(_on ? Icons.stop : Icons.mic),
                  label: Text(_on ? 'Terminer' : 'Enregistrer'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
