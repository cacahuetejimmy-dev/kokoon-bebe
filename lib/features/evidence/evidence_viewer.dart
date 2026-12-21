import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../app/session.dart';
import '../../core/media/playable.dart';
import '../../core/models/evidence.dart';
import 'evidence_service.dart';

/// Visionneuse plein écran : glisser pour passer d'une preuve à l'autre.
class EvidenceViewer extends StatefulWidget {
  const EvidenceViewer({super.key, required this.items, required this.index});
  final List<ClinicalEvidence> items;
  final int index;
  @override
  State<EvidenceViewer> createState() => _EvidenceViewerState();
}

class _EvidenceViewerState extends State<EvidenceViewer> {
  late int _i = widget.index;
  late final _pages = PageController(initialPage: widget.index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final e = widget.items[_i];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${capitalize(frDay(e.capturedAt))} · ${frTime(e.capturedAt)}',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Mettre à la corbeille',
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              s.evidence.softDelete(e);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Mis à la corbeille.'),
                  action: SnackBarAction(
                    label: 'Annuler',
                    onPressed: () => s.evidence.restore(e),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _i = i),
              children: [for (final it in widget.items) _Media(evidence: it)],
            ),
          ),
          Container(
            width: double.infinity,
            color: Colors.black,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Text(
              [
                if (e.context != null) e.context!,
                if (e.byName != null) 'Pris par ${e.byName}',
                if (e.storagePath == null)
                  'Seulement sur le téléphone qui l’a pris',
              ].join(' · '),
              style: const TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}

class _Media extends StatefulWidget {
  const _Media({required this.evidence});
  final ClinicalEvidence evidence;
  @override
  State<_Media> createState() => _MediaState();
}

class _MediaState extends State<_Media> {
  Uint8List? _bytes;
  bool _missing = false;
  VideoPlayerController? _video;
  AudioPlayer? _audio;
  bool _playing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bytes == null && !_missing) _load();
  }

  Future<void> _load() async {
    final s = SessionScope.of(context);
    final e = widget.evidence;
    final b = await evidenceBytes(s, e);
    if (!mounted) return;
    if (b == null) {
      setState(() => _missing = true);
      return;
    }
    setState(() => _bytes = b);
    if (e.type == EvidenceType.video) {
      final src = await playableSource(b, '${e.id}.${evidenceExt(e)}');
      final c = videoFor(src);
      await c.initialize();
      if (!mounted) return c.dispose();
      setState(() => _video = c);
    }
  }

  Future<void> _toggleAudio() async {
    final e = widget.evidence;
    final p = _audio ??= AudioPlayer()
      ..onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playing = false);
      });
    if (_playing) {
      await p.pause();
    } else {
      final src = await playableSource(_bytes!, '${e.id}.${evidenceExt(e)}');
      await p.play(playableIsUrl ? UrlSource(src) : DeviceFileSource(src));
    }
    setState(() => _playing = !_playing);
  }

  @override
  void dispose() {
    _video?.dispose();
    _audio?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.evidence;
    if (_missing) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Ce fichier est sur le téléphone qui l’a pris.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }
    final b = _bytes;
    if (b == null) return const Center(child: CircularProgressIndicator());
    switch (e.type) {
      case EvidenceType.photo:
      case EvidenceType.document:
        return InteractiveViewer(child: Center(child: Image.memory(b)));
      case EvidenceType.video:
        final v = _video;
        if (v == null) return const Center(child: CircularProgressIndicator());
        return GestureDetector(
          onTap: () => setState(() => v.value.isPlaying ? v.pause() : v.play()),
          child: Center(
            child: AspectRatio(
              aspectRatio: v.value.aspectRatio,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  VideoPlayer(v),
                  if (!v.value.isPlaying)
                    const Icon(
                      Icons.play_circle,
                      size: 72,
                      color: Colors.white70,
                    ),
                ],
              ),
            ),
          ),
        );
      case EvidenceType.audio:
        final secs = e.durationSeconds?.round();
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton.filled(
                iconSize: 56,
                tooltip: _playing ? 'Pause' : 'Écouter',
                onPressed: _toggleAudio,
                icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
              ),
              if (secs != null)
                Text(
                  '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(color: Colors.white70, fontSize: 18),
                ),
            ],
          ),
        );
    }
  }
}
