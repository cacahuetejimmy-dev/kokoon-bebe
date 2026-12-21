import 'dart:io';
import 'dart:typed_data';

import 'package:video_player/video_player.dart';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Rend des octets lisibles par un lecteur : un fichier temporaire privé.
Future<String> playableSource(Uint8List bytes, String name) async {
  final dir = await getTemporaryDirectory();
  final f = File(p.join(dir.path, 'kokoon_media', name));
  if (!await f.exists() || await f.length() != bytes.length) {
    await f.parent.create(recursive: true);
    await f.writeAsBytes(bytes, flush: true);
  }
  return f.path;
}

const bool playableIsUrl = false;

/// Garde un fichier trop lourd pour être partagé dans le dossier privé de
/// l'app (jamais dans la galerie). Renvoie son chemin.
Future<String?> keepLocal(Uint8List bytes, String name) async {
  final dir = await getApplicationSupportDirectory();
  final f = File(p.join(dir.path, 'media', name));
  await f.parent.create(recursive: true);
  await f.writeAsBytes(bytes, flush: true);
  return f.path;
}

Future<Uint8List?> readLocal(String path) async {
  final f = File(path);
  return await f.exists() ? f.readAsBytes() : null;
}

/// Chemin d'enregistrement temporaire (le son est relu puis rangé).
Future<String> recordingPath(String name) async {
  final dir = await getTemporaryDirectory();
  return p.join(dir.path, name);
}

VideoPlayerController videoFor(String src) =>
    VideoPlayerController.file(File(src));
