import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/core/data/family_cipher.dart';
import 'package:kokoon_bebe/core/data/media_store.dart';

class FakeUploader implements BlobUploader {
  final stored = <String, List<int>>{};
  bool online = true;
  @override
  Future<void> upload(List<int> bytes, String storagePath) async {
    if (!online) throw const SocketException('hors connexion');
    stored[storagePath] = bytes;
  }
}

void main() {
  test(
    'chiffrement : aller-retour, clé de secours, contenu altéré refusé',
    () async {
      final c = await FamilyCipher.generate();
      final enc = await c.encrypt('rougeur sur la joue'.codeUnits);
      expect(String.fromCharCodes(enc), isNot(contains('rougeur')));
      expect(String.fromCharCodes(await c.decrypt(enc)), 'rougeur sur la joue');

      final text = await c.recoveryText();
      final restored = FamilyCipher.fromRecoveryText(text.toLowerCase());
      expect(await restored.decryptText(await c.encryptText('Lou')), 'Lou');

      final tampered = [...enc]..[20] ^= 1;
      await expectLater(c.decrypt(tampered), throwsA(anything));
      final other = await FamilyCipher.generate();
      await expectLater(other.decrypt(enc), throwsA(anything));
    },
  );

  test('médias : copie privée, file d’attente hors connexion, envoi chiffré au retour du réseau', () async {
    final dir = await Directory.systemTemp.createTemp('kokoon');
    final src = File('${dir.path}/IMG_0001.JPG')
      ..writeAsBytesSync(List.generate(1000, (i) => i % 256));
    final cipher = await FamilyCipher.generate();
    final up = FakeUploader()..online = false;
    final store = MediaStore(
      root: Directory('${dir.path}/media'),
      familyId: 'f1',
      cipher: cipher,
      uploader: up,
    );

    final m = await store.add(src);
    expect(store.fileFor(m.localPath).existsSync(), isTrue);
    expect(m.storagePath, 'families/f1/media/${m.mediaId}.enc');

    expect(await store.processQueue(), 0);
    final waiting = await store.pending();
    expect(waiting.single.attempts, 1);

    // Nouvelle instance (app relancée) : la file est toujours là.
    up.online = true;
    final again = MediaStore(
      root: Directory('${dir.path}/media'),
      familyId: 'f1',
      cipher: cipher,
      uploader: up,
    );
    final done = <String>[];
    expect(
      await again.processQueue(onUploaded: (j) async => done.add(j.mediaId)),
      1,
    );
    expect(done, [m.mediaId]);
    expect(await again.pending(), isEmpty);
    expect(
      await cipher.decrypt(up.stored[m.storagePath]!),
      src.readAsBytesSync(),
    );

    await again.evictLocal(m.localPath);
    expect(again.fileFor(m.localPath).existsSync(), isFalse);
    await dir.delete(recursive: true);
  });
}
