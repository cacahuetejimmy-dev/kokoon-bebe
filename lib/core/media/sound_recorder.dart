import 'dart:async';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:record/record.dart';

import 'playable.dart';

/// Enregistrement du micro, sur Android comme dans Safari (iPhone).
/// Le son est d'abord enregistré sur l'appareil : il fonctionne hors ligne.
class SoundRecorder {
  final _rec = AudioRecorder();
  String _mime = 'audio/mp4';
  String _ext = 'm4a';
  String get mime => _mime;
  String get ext => _ext;

  /// false si le micro est refusé.
  Future<bool> start({int bitRate = 32000}) async {
    if (!await _rec.hasPermission()) return false;
    var encoder = AudioEncoder.aacLc;
    if (!await _rec.isEncoderSupported(encoder)) {
      encoder = AudioEncoder.opus;
      _mime = 'audio/webm';
      _ext = 'webm';
    }
    final path = await recordingPath(
      'kokoon_${DateTime.now().millisecondsSinceEpoch}.$_ext',
    );
    await _rec.start(
      RecordConfig(
        encoder: encoder,
        bitRate: bitRate,
        sampleRate: 22050,
        numChannels: 1,
      ),
      path: path,
    );
    return true;
  }

  Future<void> pause() => _rec.pause();
  Future<void> resume() => _rec.resume();

  Stream<double> levels() => _rec
      .onAmplitudeChanged(const Duration(milliseconds: 200))
      .map((a) => ((a.current + 50) / 50).clamp(0, 1).toDouble());

  /// Arrête et renvoie le son.
  Future<Uint8List?> stop() async {
    final path = await _rec.stop();
    if (path == null) return null;
    return XFile(path).readAsBytes();
  }

  Future<void> cancel() => _rec.cancel();
  Future<void> dispose() => _rec.dispose();
}
