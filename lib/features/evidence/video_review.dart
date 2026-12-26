import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import 'package:video_player/video_player.dart';

import '../../core/media/playable.dart';
import '../../app/haptics.dart';

/// Ce que la personne décide après avoir revu sa vidéo.
enum VideoReview { keep, retake }

/// Revoir une vidéo qu'on vient de filmer ou d'importer, puis la valider
/// (« Valider la vidéo ») ou la refaire.
Future<VideoReview?> reviewVideo(
  BuildContext context,
  Uint8List bytes,
  String ext, {
  bool canRetake = true,
}) => Navigator.of(context).push<VideoReview>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) =>
        VideoReviewScreen(bytes: bytes, ext: ext, canRetake: canRetake),
  ),
);

class VideoReviewScreen extends StatefulWidget {
  const VideoReviewScreen({
    super.key,
    required this.bytes,
    required this.ext,
    this.canRetake = true,
  });
  final Uint8List bytes;
  final String ext;
  final bool canRetake;
  @override
  State<VideoReviewScreen> createState() => _VideoReviewScreenState();
}

class _VideoReviewScreenState extends State<VideoReviewScreen> {
  VideoPlayerController? _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final src = await playableSource(
        widget.bytes,
        'revue-${DateTime.now().millisecondsSinceEpoch}.${widget.ext}',
      );
      final c = videoFor(src);
      await c.initialize();
      await c.setLooping(true);
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _c = c);
      await c.play();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final mb = (widget.bytes.length / 1e6).toStringAsFixed(1);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Vérifier la vidéo'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _failed
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Aperçu impossible sur ce téléphone, mais la vidéo a bien été filmée.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    )
                  : c == null
                  ? const Center(child: CircularProgressIndicator())
                  : GestureDetector(
                      onTap: () => setState(
                        () => c.value.isPlaying ? c.pause() : c.play(),
                      ),
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: c.value.aspectRatio,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              VideoPlayer(c),
                              if (!c.value.isPlaying)
                                const Icon(
                                  Icons.play_circle,
                                  size: 72,
                                  color: Colors.white70,
                                ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: VideoProgressIndicator(
                                  c,
                                  allowScrubbing: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
            Container(
              color: const Color(0xFF111A24),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Pas encore enregistrée · $mb Mo · reste dans Kokoon, jamais dans la galerie',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (widget.canRetake) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              minimumSize: const Size(48, 54),
                            ),
                            onPressed: () =>
                                Navigator.pop(context, VideoReview.retake),
                            icon: const Icon(Icons.replay),
                            label: const Text('Refaire'),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF1B8A5A),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(48, 54),
                          ),
                          onPressed: () {
                            Haptics.success(context);
                            Navigator.pop(context, VideoReview.keep);
                          },
                          icon: const Icon(Icons.check_circle),
                          label: const Text('Valider la vidéo'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grande confirmation « Enregistré » qui se ferme seule.
Future<void> showSavedBadge(BuildContext context, String text) async {
  final nav = Navigator.of(context, rootNavigator: true);
  var open = true;
  final done = showDialog<void>(
    context: context,
    barrierColor: Colors.black26,
    builder: (_) => Center(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(KColors.radius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF1B8A5A),
                size: 56,
              ),
              const SizedBox(height: 10),
              Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F2540),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ).whenComplete(() => open = false);
  await Future<void>.delayed(const Duration(milliseconds: 1600));
  if (open && nav.mounted) nav.pop();
  await done;
}
