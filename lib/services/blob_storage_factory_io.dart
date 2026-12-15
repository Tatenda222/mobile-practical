import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'blob_storage.dart';

BlobStorage createBlobStorage() => FileBlobStorage();

/// Encrypted blobs in `<app support dir>/identity_capture`. The support
/// directory is private to the app and excluded from the user-visible
/// file system on both platforms.
class FileBlobStorage implements BlobStorage {
  Directory? _dir;

  Future<Directory> _folder() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}${Platform.pathSeparator}identity_capture');
    if (!await d.exists()) await d.create(recursive: true);
    return _dir = d;
  }

  Future<File> _file(String id) async => File('${(await _folder()).path}${Platform.pathSeparator}$id.bin');

  @override
  Future<void> write(String id, Uint8List bytes) async => (await _file(id)).writeAsBytes(bytes, flush: true);

  @override
  Future<Uint8List> read(String id) async => (await _file(id)).readAsBytes();

  @override
  Future<void> delete(String id) async {
    final f = await _file(id);
    if (await f.exists()) await f.delete();
  }

  @override
  Future<void> deleteAll() async {
    final d = await _folder();
    if (await d.exists()) {
      await d.delete(recursive: true);
      _dir = null;
    }
  }
}
