import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../app/dependencies.dart';
import '../../services/camera.dart';
import '../../services/permissions.dart';

/// Lets the parent take a photo from whatever [CameraHost] is showing.
class CameraHostController {
  _CameraHostState? _state;

  bool get isReady => _state?._session != null;
  bool get isPlaceholder => _state?._session?.isPlaceholder ?? false;

  Future<Uint8List?> capture() async => _state?._session?.capture();
}

enum _Gate { checking, explain, denied, permanentlyDenied, opening, ready }

/// Owns camera permission and the camera session for one step.
///
/// Permission is asked just in time: nothing happens until this widget is
/// on screen, then we explain why before the system prompt appears.
/// Denied: explain and offer to ask again. Permanently denied: offer to
/// open Settings (and re-check when the customer comes back).
///
/// The camera is released when the app goes to the background and when
/// the step is left, so the green "camera in use" dot never lingers.
class CameraHost extends StatefulWidget {
  const CameraHost({
    super.key,
    required this.lens,
    required this.controller,
    required this.frameBuilder,
    required this.purpose,
    this.onUploadInstead,
    this.onReadyChanged,
  });

  /// Called when the camera becomes ready or is released.
  final VoidCallback? onReadyChanged;
  final CameraLens lens;
  final CameraHostController controller;

  /// Wraps the preview (or placeholder) in the right frame.
  final Widget Function(BuildContext context, Widget preview) frameBuilder;

  /// One sentence for the explainer: why we need the camera.
  final String purpose;

  /// Offered as the alternative when the camera is refused.
  final VoidCallback? onUploadInstead;

  @override
  State<CameraHost> createState() => _CameraHostState();
}

class _CameraHostState extends State<CameraHost> {
  _Gate _gate = _Gate.checking;
  CameraSession? _session;
  late final AppLifecycleListener _lifecycle;
  bool _opening = false;

  /// True once opening has taken a few seconds: usually the browser's or
  /// phone's own permission prompt is waiting for an answer.
  bool _slow = false;
  Timer? _slowTimer;

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
    _lifecycle = AppLifecycleListener(onHide: _release, onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _slowTimer?.cancel();
    if (widget.controller._state == this) widget.controller._state = null;
    _release();
    super.dispose();
  }

  PermissionService get _perms => AppScope.of(context).permissions;

  Future<void> _check() async {
    if (_session != null || _opening) return;
    final status = await _perms.cameraStatus();
    if (!mounted) return;
    switch (status) {
      case CameraPermission.granted:
        await _open();
      case CameraPermission.denied:
        setState(() => _gate = _gate == _Gate.denied ? _Gate.denied : _Gate.explain);
      case CameraPermission.permanentlyDenied:
        setState(() => _gate = _Gate.permanentlyDenied);
    }
  }

  Future<void> _request() async {
    final status = await _perms.requestCamera();
    if (!mounted) return;
    switch (status) {
      case CameraPermission.granted:
        await _open();
      case CameraPermission.denied:
        setState(() => _gate = _Gate.denied);
      case CameraPermission.permanentlyDenied:
        setState(() => _gate = _Gate.permanentlyDenied);
    }
  }

  Future<void> _open() async {
    _opening = true;
    setState(() => _gate = _Gate.opening);
    final pending = AppScope.of(context).camera.open(widget.lens);
    _slowTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _gate == _Gate.opening) setState(() => _slow = true);
    });
    try {
      final s = await pending.timeout(const Duration(seconds: 20));
      if (!mounted) {
        await s.dispose();
        return;
      }
      setState(() {
        _session = s;
        _gate = _Gate.ready;
      });
      widget.onReadyChanged?.call();
    } on CameraAccessDenied {
      if (mounted) setState(() => _gate = kIsWeb ? _Gate.denied : _Gate.permanentlyDenied);
    } on TimeoutException {
      // The prompt was never answered (or the camera hung). Don't leave a
      // grey box forever: say so, and close the camera if it opens later.
      pending.then((s) => s.dispose()).ignore();
      if (mounted) setState(() => _gate = _Gate.denied);
    } finally {
      _opening = false;
      _slowTimer?.cancel();
      if (mounted && _slow) setState(() => _slow = false);
    }
  }

  void _release() {
    final s = _session;
    _session = null;
    s?.dispose();
    if (mounted && _gate == _Gate.ready) {
      setState(() => _gate = _Gate.checking);
      widget.onReadyChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_gate) {
      case _Gate.ready:
        return widget.frameBuilder(context, _session!.buildPreview());
      case _Gate.checking:
      case _Gate.opening:
        final c = context.wm;
        return widget.frameBuilder(
          context,
          Stack(
            fit: StackFit.expand,
            children: [
              const SkeletonScope(
                label: 'Starting camera',
                child: Skeleton(height: double.infinity, radius: 0),
              ),
              if (_slow)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(WmSpace.x24),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        kIsWeb
                            ? 'Waiting for camera access. Choose “Allow” in your browser’s prompt near the address bar.'
                            : 'Waiting for camera access…',
                        textAlign: TextAlign.center,
                        style: WmType.body.copyWith(color: c.textPrimary),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      case _Gate.explain:
        return _PermissionCard(
          icon: WmIcons.camera,
          title: 'Allow camera access',
          message: '${widget.purpose} Photos stay encrypted on this phone until you submit.',
          primaryLabel: 'Continue',
          onPrimary: _request,
          onUploadInstead: widget.onUploadInstead,
        );
      case _Gate.denied:
        return _PermissionCard(
          icon: WmIcons.camera,
          title: 'Camera access is off',
          message: kIsWeb
              ? 'Your browser blocked the camera. Allow it from the camera icon in the address bar, then try again.'
              : 'We need the camera to take this photo. You can allow it now, or upload a file instead.',
          primaryLabel: 'Allow camera',
          onPrimary: kIsWeb ? _open : _request,
          onUploadInstead: widget.onUploadInstead,
        );
      case _Gate.permanentlyDenied:
        return _PermissionCard(
          icon: WmIcons.lock,
          title: 'Turn on the camera in Settings',
          message: 'Camera access was turned off for Wiremit. Open Settings, allow Camera, then come back here.',
          primaryLabel: 'Open Settings',
          onPrimary: () => _perms.openSettings(),
          onUploadInstead: widget.onUploadInstead,
        );
    }
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.onUploadInstead,
  });

  final WmIcons icon;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback? onUploadInstead;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(WmSpace.x24),
      decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: WmRadius.cardAll),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WmIcon(icon, size: 32, color: c.textPrimary),
          const SizedBox(height: WmSpace.x12),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: WmType.heading.copyWith(color: c.textPrimary),
            ),
          ),
          const SizedBox(height: WmSpace.x8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: WmType.body.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: WmSpace.x16),
          WmButton(label: primaryLabel, onPressed: onPrimary),
          if (onUploadInstead != null) WmButton.text(label: 'Upload a file instead', onPressed: onUploadInstead),
        ],
      ),
    );
  }
}
