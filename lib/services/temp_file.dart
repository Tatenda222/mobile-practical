// Deletes a file the camera plugin wrote. On web there are no files (the
// plugin returns a blob URL), so the stub does nothing.
export 'temp_file_stub.dart' if (dart.library.io) 'temp_file_io.dart';
