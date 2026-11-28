import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/constants.dart';

/// Chaves ficam no Keychain (iOS) / Keystore (Android). Arquivos de prova são
/// criptografados com AES-256-GCM; o IV aleatório vai no início do arquivo.
class CryptoService {
  CryptoService._();
  static final instance = CryptoService._();

  final _secure = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  static String _randomString(int bytes) {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(bytes, (_) => r.nextInt(256)));
  }

  Future<String> _getOrCreate(String key) async {
    var v = await _secure.read(key: key);
    if (v == null) {
      v = _randomString(32);
      await _secure.write(key: key, value: v);
    }
    return v;
  }

  Future<String> databasePassword() => _getOrCreate(Keys.dbKey);

  Future<Uint8List> _fileKeyBytes() async {
    final raw = await _getOrCreate(Keys.fileKey);
    return Uint8List.fromList(sha256.convert(utf8.encode(raw)).bytes);
  }

  /// AES-256-GCM em outro isolate: fotos grandes não travam a interface.
  Future<void> encryptToFile(Uint8List bytes, String path) async {
    final key = await _fileKeyBytes();
    final out = await Isolate.run(() {
      final iv = enc.IV.fromSecureRandom(12);
      final encrypter = enc.Encrypter(enc.AES(enc.Key(key), mode: enc.AESMode.gcm));
      final c = encrypter.encryptBytes(bytes, iv: iv).bytes;
      return Uint8List.fromList([...iv.bytes, ...c]);
    });
    await File(path).writeAsBytes(out, flush: true);
  }

  Future<Uint8List> decryptFile(String path) async {
    final key = await _fileKeyBytes();
    final all = await File(path).readAsBytes();
    return Isolate.run(() {
      final iv = enc.IV(Uint8List.fromList(all.sublist(0, 12)));
      final encrypter = enc.Encrypter(enc.AES(enc.Key(key), mode: enc.AESMode.gcm));
      return Uint8List.fromList(
          encrypter.decryptBytes(enc.Encrypted(Uint8List.fromList(all.sublist(12))), iv: iv));
    });
  }

  // ---- Hash de senha / PIN (SHA-256 com salt; suficiente para uso local) ----
  String newSalt() => _randomString(16);
  String hash(String value, String salt) => sha256.convert(utf8.encode('$salt:$value')).toString();

  Future<void> writeSecret(String key, String value) => _secure.write(key: key, value: value);
  Future<String?> readSecret(String key) => _secure.read(key: key);
  Future<void> deleteSecret(String key) => _secure.delete(key: key);
  Future<void> wipeAll() => _secure.deleteAll();
}
