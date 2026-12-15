import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../app/dependencies.dart';
import '../../domain/liveness.dart';
import '../../services/camera.dart';
import '../common/result_layout.dart';
import 'camera_host.dart';
import 'identity_flow_controller.dart';

/// Screen 5. Drives a [LivenessEngine] with a 50 ms ticker and renders its
/// state. Accessibility:
/// * every new prompt is announced to screen readers
/// * a light haptic on each passed check, a stronger one at the end
/// * with reduce motion on, the ring jumps instead of animating, and
///   nothing pulses or slides
class LivenessStep extends StatefulWidget {
  const LivenessStep({super.key, required this.c});

  final IdentityFlowController c;

  @override
  State<LivenessStep> createState() => _LivenessStepState();
}

class _LivenessStepState extends State<LivenessStep> {
  static const _tick = Duration(milliseconds: 50);

  final _camera = CameraHostController();
  late LivenessEngine _engine;
  Timer? _timer;
  int _lastIndex = -1;
  bool _capturing = false;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _engine = _newEngine();
    // Leaving the app mid-check restarts the check: a sequence must be
    // done in one go, in front of the camera.
    _lifecycle = AppLifecycleListener(onHide: _resetIfRunning);
  }

  void _resetIfRunning() {
    if (_engine.state.phase != LivenessPhase.running) return;
    _timer?.cancel();
    setState(() => _engine = _newEngine());
  }

  LivenessEngine _newEngine() {
    final deps = AppScope.of(context);
    return LivenessEngine.randomised(
      random: deps.random,
      poseSource: SimulatedPoseSource(mode: deps.debug.livenessMode),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _engine.start();
    _lastIndex = -1;
    _timer = Timer.periodic(_tick, (_) => _onTick());
    _onTick();
  }

  void _onTick() {
    final s = _engine.tick(_tick);
    if (!mounted) return;

    if (s.index != _lastIndex && s.phase == LivenessPhase.running) {
      if (_lastIndex >= 0) HapticFeedback.lightImpact();
      _lastIndex = s.index;
      _announce(s.current!.prompt);
    }

    switch (s.phase) {
      case LivenessPhase.passed:
        _timer?.cancel();
        HapticFeedback.mediumImpact();
        _announce('All checks passed');
        _finish();
      case LivenessPhase.failed:
        _timer?.cancel();
        HapticFeedback.heavyImpact();
        widget.c.livenessFailed(s.failure!, s.current);
      case LivenessPhase.ready:
      case LivenessPhase.running:
        break;
    }
    setState(() {});
  }

  Future<void> _finish() async {
    if (_capturing) return;
    _capturing = true;
    // Keep a frame from the end of the check as the selfie for review.
    final bytes = await _camera.capture() ?? await PlaceholderCameraSession(lens: CameraLens.front).capture();
    if (!mounted) return;
    await widget.c.saveSelfie(bytes);
  }

  void _announce(String msg) => SemanticsService.sendAnnouncement(View.of(context), msg, TextDirection.ltr);

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final s = _engine.state;
    final ready = s.phase == LivenessPhase.ready;
    final current = s.current;
    final holding = s.holdProgress > 0;
    final slow = s.elapsedInCheck > _engine.config.checkTimeout * 0.5;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: WmSpace.screen),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: CameraHost(
              lens: CameraLens.front,
              controller: _camera,
              purpose: 'We use your front camera to check it’s really you, not a photo.',
              onReadyChanged: () => setState(() {}),
              frameBuilder: (context, preview) => FaceFrame(
                progress: s.overallProgress,
                semanticLabel: 'Face guide. Keep your face inside the oval',
                child: preview,
              ),
            ),
          ),
        ),
        const SizedBox(height: WmSpace.x24),
        Semantics(
          liveRegion: true,
          child: Text(
            ready
                ? 'Get ready for a quick selfie check'
                : s.phase == LivenessPhase.passed
                ? 'All done'
                : current!.prompt,
            textAlign: TextAlign.center,
            style: WmType.title.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(height: WmSpace.x8),
        Text(
          ready
              ? 'Find good light and remove glasses or a hat. We’ll ask for ${s.sequence.length} short moves.'
              : slow && !holding
              ? 'Take your time. Keep your face inside the oval.'
              : holding
              ? 'Hold it there…'
              : 'Good light, no glasses or hat',
          textAlign: TextAlign.center,
          style: WmType.caption.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: WmSpace.x16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: WmSpace.x8,
          runSpacing: WmSpace.x8,
          children: [
            for (var i = 0; i < s.sequence.length; i++)
              StatusChip(
                label: s.sequence[i].chipLabel,
                tone: s.isDone(i) ? StatusTone.success : StatusTone.neutral,
                icon: s.isDone(i) ? WmIcons.check : null,
              ),
          ],
        ),
        const SizedBox(height: WmSpace.x24),
        if (ready) WmButton(label: 'Start', onPressed: _camera.isReady ? _start : null),
        if (ready && !_camera.isReady)
          Padding(
            padding: const EdgeInsets.only(top: WmSpace.x8),
            child: Text(
              'Waiting for the camera…',
              textAlign: TextAlign.center,
              style: WmType.caption.copyWith(color: c.textSecondary),
            ),
          ),
        const SizedBox(height: WmSpace.x24),
      ],
    );
  }
}

/// "Liveness failed": not in the wireframes. Same result layout as Card
/// added. Warning (amber), not error (red): nothing is wrong with the
/// customer, the attempt just didn't work, and red at this moment reads as
/// "rejected". The advice is specific to what failed.
class LivenessFailedView extends StatelessWidget {
  const LivenessFailedView({super.key, required this.c, required this.onLeave});

  final IdentityFlowController c;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final check = c.failedCheck;
    final what = check == null ? 'that move' : '"${check.chipLabel.toLowerCase()}"';
    final message = switch (c.failure) {
      LivenessFailure.timeout => 'We didn’t see $what in time. That’s common, and you can try again straight away.',
      _ => 'We couldn’t confirm $what. This usually means the light or angle made it hard to see your face.',
    };
    return ResultLayout(
      badge: const ResultBadge(icon: WmIcons.face, tone: StatusTone.warning),
      title: 'Let’s try that again',
      message: message,
      details: const [
        _Tip(icon: WmIcons.sun, text: 'Face a window or lamp so your face is evenly lit.'),
        _Tip(icon: WmIcons.eyeOff, text: 'Take off glasses, hats or anything covering your face.'),
        _Tip(icon: WmIcons.phone, text: 'Hold your phone at eye level, about an arm’s length away.'),
        _Tip(icon: WmIcons.refresh, text: 'Move slowly, and hold each move until the ring fills.'),
      ],
      primary: WmButton(label: 'Try again', onPressed: c.retryLiveness),
      secondary: WmButton.text(label: 'Do it later', onPressed: onLeave),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.text});

  final WmIcons icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: WmSpace.x12),
    child: InfoNote(icon: icon, text: text),
  );
}
