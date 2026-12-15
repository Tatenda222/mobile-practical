import 'dart:typed_data';

import 'blob_storage_factory_stub.dart' if (dart.library.io) 'blob_storage_factory_io.dart' as platform;

/// Byte storage for encrypted images. Files in the app's private support
/// directory on Android/iOS; memory only in the browser preview (so
/// nothing lands in IndexedDB) and in tests.
abstract interface class BlobStorage {
  Future<void> write(String id, Uint8List bytes);
  Future<Uint8List> read(String id);
  Future<void> delete(String id);
  Future<void> deleteAll();
}

class MemoryBlobStorage implements BlobStorage {
  final Map<String, Uint8List> _m = {};

  int get count => _m.length;

  @override
  Future<void> write(String id, Uint8List bytes) async => _m[id] = bytes;

  @override
  Future<Uint8List> read(String id) async {
    final v = _m[id];
    if (v == null) throw StateError('No image $id');
    return v;
  }

  @override
  Future<void> delete(String id) async => _m.remove(id);

  @override
  Future<void> deleteAll() async => _m.clear();
}

BlobStorage createDefaultBlobStorage() => platform.createBlobStorage();
