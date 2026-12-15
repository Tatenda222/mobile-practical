import 'dart:io';

Future<void> deleteTempFile(String path) async {
  try {
    final f = File(path);
    if (await f.exists()) await f.delete();
  } on FileSystemException {
    // Best effort: the OS clears the cache directory eventually.
  }
}
