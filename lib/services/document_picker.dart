import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../core/validators.dart';

sealed class PickResult {
  const PickResult();
}

class PickCancelled extends PickResult {
  const PickCancelled();
}

class PickRejected extends PickResult {
  const PickRejected(this.message);

  final String message;
}

class PickedDocument extends PickResult {
  const PickedDocument({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  bool get isPdf => Validators.isPdf(name);
}

abstract interface class DocumentPicker {
  Future<PickResult> pick();
}

/// Upload a file: JPG, PNG or PDF up to 5 MB. Size is checked before the
/// bytes are read.
class FilePickerDocumentPicker implements DocumentPicker {
  @override
  Future<PickResult> pick() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: Validators.allowedUploadExtensions.toList(),
    );
    if (files.isEmpty) return const PickCancelled();
    final f = files.first;
    final size = f.lengthSync() ?? await f.length();
    final error = Validators.upload(fileName: f.name, sizeBytes: size);
    if (error != null) return PickRejected(error);
    return PickedDocument(name: f.name, bytes: await f.readAsBytes());
  }
}
