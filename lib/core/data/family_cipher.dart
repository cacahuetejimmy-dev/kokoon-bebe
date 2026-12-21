import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Chiffrement de bout en bout des fichiers et notes sensibles.
///
/// Une clé AES-256 par famille, créée sur le téléphone du premier parent.
/// Elle ne part jamais sur le serveur : elle passe d'un téléphone à l'autre
/// par le QR code d'invitation, et une copie papier (« clé de secours »)
/// permet de tout récupérer si les téléphones sont perdus.
class FamilyCipher {
  FamilyCipher(this._key);

  final SecretKey _key;
  static final _algo = AesGcm.with256bits();

  /// Format d'un contenu chiffré : version (1 octet) + nonce (12) + texte chiffré + tag (16).
  static const _version = 1;

  static Future<FamilyCipher> generate() async =>
      FamilyCipher(await _algo.newSecretKey());

  static FamilyCipher fromBytes(List<int> bytes) {
    if (bytes.length != 32) throw ArgumentError('Clé de famille invalide');
    return FamilyCipher(SecretKey(bytes));
  }

  Future<List<int>> keyBytes() => _key.extractBytes();

  /// Clé lisible pour la copie papier : groupes de 4 caractères en base32.
  Future<String> recoveryText() async =>
      _base32(await keyBytes())
          .replaceAllMapped(RegExp(r'.{4}'), (m) => '${m[0]} ')
          .trim();

  static FamilyCipher fromRecoveryText(String text) =>
      fromBytes(_unbase32(text.replaceAll(RegExp(r'[\s-]'), '').toUpperCase()));

  Future<Uint8List> encrypt(List<int> clear) async {
    final box = await _algo.encrypt(clear, secretKey: _key);
    return Uint8List.fromList([
      _version,
      ...box.nonce,
      ...box.cipherText,
      ...box.mac.bytes,
    ]);
  }

  /// Lève une exception si le contenu a été modifié ou si la clé est fausse.
  Future<List<int>> decrypt(List<int> data) async {
    if (data.isEmpty || data[0] != _version || data.length < 1 + 12 + 16) {
      throw const FormatException('Contenu chiffré illisible');
    }
    final nonce = data.sublist(1, 13);
    final mac = Mac(data.sublist(data.length - 16));
    final cipherText = data.sublist(13, data.length - 16);
    return _algo.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: mac),
      secretKey: _key,
    );
  }

  Future<String> encryptText(String text) async =>
      base64Encode(await encrypt(utf8.encode(text)));
  Future<String> decryptText(String data) async =>
      utf8.decode(await decrypt(base64Decode(data)));
}

const _b32 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

String _base32(List<int> bytes) {
  final out = StringBuffer();
  var buffer = 0, bits = 0;
  for (final b in bytes) {
    buffer = (buffer << 8) | b;
    bits += 8;
    while (bits >= 5) {
      out.write(_b32[(buffer >> (bits - 5)) & 31]);
      bits -= 5;
    }
  }
  if (bits > 0) out.write(_b32[(buffer << (5 - bits)) & 31]);
  return out.toString();
}

List<int> _unbase32(String text) {
  final out = <int>[];
  var buffer = 0, bits = 0;
  for (final c in text.split('')) {
    final v = _b32.indexOf(c);
    if (v < 0) {
      throw const FormatException('Caractère invalide dans la clé de secours');
    }
    buffer = (buffer << 5) | v;
    bits += 5;
    if (bits >= 8) {
      out.add((buffer >> (bits - 8)) & 255);
      bits -= 8;
    }
  }
  return out;
}
