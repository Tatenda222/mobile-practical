import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart' as cam;
import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../core/debug_settings.dart';
import 'temp_file.dart';

enum CameraLens { front, back }

class CameraAccessDenied implements Exception {
  const CameraAccessDenied();
}

/// A live camera, or a stand-in for one.
abstract interface class CameraSession {
  /// True when there is no real camera and we're showing the fallback.
  bool get isPlaceholder;
  Widget buildPreview();

  /// Takes a photo and returns its bytes. The plugin's own temp file is
  /// deleted straight away so only our encrypted copy is ever on disk.
  Future<Uint8List> capture();
  Future<void> dispose();
}

/// Adapter over the camera plugin so screens never import it. Lets the
/// app fall back to a placeholder (simulators, desktop browsers without a
/// webcam) and lets widget tests run without a platform channel.
abstract interface class CameraAdapter {
  /// Opens a camera, preferring [lens]. Returns a placeholder session when
  /// no camera exists. Throws [CameraAccessDenied] if the OS or browser
  /// refused access.
  Future<CameraSession> open(CameraLens lens);
}

class PluginCameraAdapter implements CameraAdapter {
  PluginCameraAdapter({required this.debug});

  final DebugSettings debug;

  @override
  Future<CameraSession> open(CameraLens lens) async {
    if (debug.forceNoCamera) return PlaceholderCameraSession(lens: lens);
    List<cam.CameraDescription> cameras;
    try {
      cameras = await cam.availableCameras();
    } on cam.CameraException catch (e) {
      if (_isDenied(e)) throw const CameraAccessDenied();
      return PlaceholderCameraSession(lens: lens);
    }
    if (cameras.isEmpty) return PlaceholderCameraSession(lens: lens);

    final wanted = lens == CameraLens.front ? cam.CameraLensDirection.front : cam.CameraLensDirection.back;
    final desc = cameras.firstWhere((c) => c.lensDirection == wanted, orElse: () => cameras.first);

    final controller = cam.CameraController(desc, cam.ResolutionPreset.high, enableAudio: false);
    try {
      await controller.initialize();
    } on cam.CameraException catch (e) {
      await controller.dispose();
      if (_isDenied(e)) throw const CameraAccessDenied();
      return PlaceholderCameraSession(lens: lens);
    }
    return _PluginSession(controller);
  }

  static bool _isDenied(cam.CameraException e) =>
      e.code.contains('AccessDenied') || e.code.contains('NotAllowed') || e.code.contains('Permission');
}

class _PluginSession implements CameraSession {
  _PluginSession(this._c);

  final cam.CameraController _c;

  @override
  bool get isPlaceholder => false;

  @override
  Widget buildPreview() {
    final size = _c.value.previewSize;
    // Preview size is reported in landscape; swap for portrait, then cover
    // the frame without stretching.
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: size?.height ?? 300, height: size?.width ?? 400, child: cam.CameraPreview(_c)),
    );
  }

  @override
  Future<Uint8List> capture() async {
    final shot = await _c.takePicture();
    final bytes = await shot.readAsBytes();
    await deleteTempFile(shot.path);
    return bytes;
  }

  @override
  Future<void> dispose() => _c.dispose();
}

/// Fallback when there's no camera: a calm placeholder preview, and
/// [capture] renders a sample image so the flow can still be completed.
class PlaceholderCameraSession implements CameraSession {
  PlaceholderCameraSession({required this.lens});

  final CameraLens lens;

  @override
  bool get isPlaceholder => true;

  @override
  Widget buildPreview() => _PlaceholderPreview(lens: lens);

  @override
  Future<Uint8List> capture() async {
    const w = 640.0, h = 450.0;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFDCE6E0));
    final pb = ui.ParagraphBuilder(ui.ParagraphStyle(textAlign: TextAlign.center, fontSize: 28))
      ..pushStyle(ui.TextStyle(color: const Color(0xFF10261A)))
      ..addText(lens == CameraLens.front ? 'SAMPLE SELFIE' : 'SAMPLE DOCUMENT\nRUDO MOYO');
    final p = pb.build()..layout(const ui.ParagraphConstraints(width: w));
    canvas.drawParagraph(p, Offset(0, h / 2 - p.height / 2));
    final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return data!.buffer.asUint8List();
  }

  @override
  Future<void> dispose() async {}
}

class _PlaceholderPreview extends StatelessWidget {
  const _PlaceholderPreview({required this.lens});

  final CameraLens lens;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Semantics(
      label: 'No camera found. Showing a sample preview so you can continue.',
      child: Container(
        color: c.surfaceMuted,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(WmSpace.x24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WmIcon(lens == CameraLens.front ? WmIcons.face : WmIcons.camera, size: 40, color: c.textSecondary),
            const SizedBox(height: WmSpace.x8),
            Text(
              'No camera on this device.\nA sample image will be used.',
              textAlign: TextAlign.center,
              style: WmType.caption.copyWith(color: c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
