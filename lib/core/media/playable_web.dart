import 'dart:js_interop';
import 'dart:typed_data';

import 'package:video_player/video_player.dart';

import 'package:web/web.dart' as web;

final _urls = <String, String>{};

/// Rend des octets lisibles par un lecteur : une adresse blob: du navigateur.
Future<String> playableSource(Uint8List bytes, String name) async {
  final hit = _urls[name];
  if (hit != null) return hit;
  final mime = switch (name.split('.').last) {
    'mp4' => 'video/mp4',
    'mov' => 'video/quicktime',
    'webm' => 'audio/webm',
    'm4a' => 'audio/mp4',
    'jpg' || 'jpeg' => 'image/jpeg',
    _ => 'application/octet-stream',
  };
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
  return _urls[name] = web.URL.createObjectURL(blob);
}

const bool playableIsUrl = true;

/// Sur le web, rien n'est gardé hors de Firestore.
Future<String?> keepLocal(Uint8List bytes, String name) async => null;

Future<Uint8List?> readLocal(String path) async => null;

/// Sur le web, l'enregistreur ignore le chemin.
Future<String> recordingPath(String name) async => name;

VideoPlayerController videoFor(String src) =>
    VideoPlayerController.networkUrl(Uri.parse(src));
