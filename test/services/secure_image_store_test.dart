import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit_app/services/blob_storage.dart';
import 'package:wiremit_app/services/secure_image_store.dart';

void main() {
  late MemoryBlobStorage storage;
  late SecureImageStore store;
  final photo = Uint8List.fromList(List.generate(2048, (i) => i % 251));

  setUp(() {
    storage = MemoryBlobStorage();
    store = SecureImageStore(keys: FixedKeyProvider(List.filled(32, 9)), storage: storage);
  });

  test('round-trips an image', () async {
    final ref = await store.put(photo, isPdf: false);
    expect(await store.read(ref), photo);
  });

  test('what is stored is not the plain image, and is nonce + data + tag', () async {
    final ref = await store.put(photo, isPdf: false);
    final raw = await store.readEncryptedForTest(ref);
    expect(raw.length, photo.length + 12 + 16);
    expect(raw.sublist(12, 12 + 64), isNot(photo.sublist(0, 64)));
  });

  test('two encryptions of the same image differ (fresh nonce each time)', () async {
    final a = await store.readEncryptedForTest(await store.put(photo, isPdf: false));
    final b = await store.readEncryptedForTest(await store.put(photo, isPdf: false));
    expect(a, isNot(b));
  });

  test('tampering is detected', () async {
    final ref = await store.put(photo, isPdf: false);
    final raw = await storage.read(ref.id);
    raw[40] ^= 0xFF;
    expect(store.read(ref), throwsA(anything));
  });

  test('a different key cannot read it', () async {
    final ref = await store.put(photo, isPdf: false);
    final other = SecureImageStore(keys: FixedKeyProvider(List.filled(32, 8)), storage: storage);
    expect(other.read(ref), throwsA(anything));
  });

  test('deleteAll removes everything', () async {
    await store.put(photo, isPdf: false);
    await store.put(photo, isPdf: true);
    expect(storage.count, 2);
    await store.deleteAll();
    expect(storage.count, 0);
  });
}
