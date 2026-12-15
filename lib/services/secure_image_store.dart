import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'blob_storage.dart';

/// Where the 256-bit image key lives.
abstract interface class KeyProvider {
  Future<List<int>> key();
}

/// Key generated once per install with a CSPRNG and kept in the platform
/// keystore via flutter_secure_storage (Android Keystore-backed
/// EncryptedSharedPreferences replacement / iOS Keychain). It never
/// touches shared preferences or the file system in plain text.
class SecureStorageKeyProvider implements KeyProvider {
  SecureStorageKeyProvider([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _keyName = 'identity_image_key_v1';
  final FlutterSecureStorage _storage;
  List<int>? _cached;

  @override
  Future<List<int>> key() async {
    if (_cached != null) return _cached!;
    final existing = await _storage.read(key: _keyName);
    if (existing != null) return _cached = base64Decode(existing);
    final rng = Random.secure();
    final fresh = List<int>.generate(32, (_) => rng.nextInt(256));
    await _storage.write(key: _keyName, value: base64Encode(fresh));
    return _cached = fresh;
  }
}

/// For tests.
class FixedKeyProvider implements KeyProvider {
  FixedKeyProvider(this._key);

  final List<int> _key;

  @override
  Future<List<int>> key() async => _key;
}

class StoredImage {
  const StoredImage({required this.id, required this.isPdf});

  final String id;
  final bool isPdf;
}

/// Captured identity images, encrypted at rest.
///
/// * AES-256-GCM (authenticated: tampering is detected on decrypt).
/// * A fresh random 96-bit nonce per image, stored in front of the
///   ciphertext: nonce | ciphertext | 128-bit tag.
/// * The image id is passed as associated data, so an encrypted file can't
///   be swapped for another one under a different name.
/// * Plain bytes exist only in memory. [deleteAll] runs on submit, on
///   abandoning the flow, and at app start (in case the app was killed
///   mid-flow).
class SecureImageStore {
  SecureImageStore({required this.keys, required this.storage});

  final KeyProvider keys;
  final BlobStorage storage;
  final AesGcm _aes = AesGcm.with256bits();
  final Random _rng = Random.secure();

  Future<StoredImage> put(Uint8List bytes, {required bool isPdf}) async {
    final id = _newId();
    final box = await _aes.encrypt(
      bytes,
      secretKey: SecretKey(await keys.key()),
      nonce: _aes.newNonce(),
      aad: utf8.encode(id),
    );
    await storage.write(id, Uint8List.fromList(box.concatenation()));
    return StoredImage(id: id, isPdf: isPdf);
  }

  Future<Uint8List> read(StoredImage image) async {
    final raw = await storage.read(image.id);
    final box = SecretBox.fromConcatenation(raw, nonceLength: _aes.nonceLength, macLength: _aes.macAlgorithm.macLength);
    final clear = await _aes.decrypt(box, secretKey: SecretKey(await keys.key()), aad: utf8.encode(image.id));
    return Uint8List.fromList(clear);
  }

  /// The raw stored bytes, for tests that check nothing is in plain text.
  Future<Uint8List> readEncryptedForTest(StoredImage image) => storage.read(image.id);

  Future<void> delete(StoredImage image) => storage.delete(image.id);

  Future<void> deleteAll() => storage.deleteAll();

  String _newId() => List.generate(16, (_) => _rng.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}
