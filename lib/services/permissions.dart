import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

enum CameraPermission {
  granted,

  /// Not granted yet, or declined once: we may ask again.
  denied,

  /// "Don't ask again" (Android) or declined (iOS): only Settings can fix it.
  permanentlyDenied,
}

/// Port over permission_handler so screens can be tested and the web
/// build (where the browser owns the prompt) can skip it.
abstract interface class PermissionService {
  Future<CameraPermission> cameraStatus();
  Future<CameraPermission> requestCamera();
  Future<bool> openSettings();
}

class PlatformPermissionService implements PermissionService {
  @override
  Future<CameraPermission> cameraStatus() async => _map(await ph.Permission.camera.status);

  @override
  Future<CameraPermission> requestCamera() async => _map(await ph.Permission.camera.request());

  @override
  Future<bool> openSettings() => ph.openAppSettings();

  static CameraPermission _map(ph.PermissionStatus s) {
    if (s.isGranted || s.isLimited) return CameraPermission.granted;
    if (s.isPermanentlyDenied || s.isRestricted) return CameraPermission.permanentlyDenied;
    return CameraPermission.denied;
  }
}

/// In the browser the camera plugin triggers Chrome's own prompt when the
/// camera opens. We still show our explanation first (see
/// CameraPermissionGate), then let the browser ask.
class WebPermissionService implements PermissionService {
  bool _asked = false;

  @override
  Future<CameraPermission> cameraStatus() async => _asked ? CameraPermission.granted : CameraPermission.denied;

  @override
  Future<CameraPermission> requestCamera() async {
    _asked = true;
    return CameraPermission.granted;
  }

  @override
  Future<bool> openSettings() async => false;
}

PermissionService createPermissionService() => kIsWeb ? WebPermissionService() : PlatformPermissionService();
