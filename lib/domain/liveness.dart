import 'dart:math';

/// The liveness check as a pure state machine: no Flutter, no timers, no
/// camera. The screen calls [LivenessEngine.tick] with elapsed time and a
/// [PoseSource] says what the "camera" sees. That makes the whole
/// sequence (pass, timeout, fail) unit testable without waiting in real
/// time (test/domain/liveness_engine_test.dart).

enum LivenessCheck { lookStraight, blink, turnLeft, turnRight, smile }

enum LivenessPhase { ready, running, passed, failed }

enum LivenessFailure {
  /// The pose wasn't seen before the check's time ran out.
  timeout,

  /// The detector saw something that contradicts the prompt (for example
  /// a photo held up to the camera can't blink).
  checkFailed,
}

/// What the (simulated) detector reports for the current check.
enum PoseReading {
  /// Face not yet in the requested pose.
  notDetected,

  /// Face is in the requested pose this frame.
  holding,

  /// Detector is confident the pose can't be completed.
  mismatch,
}

class LivenessConfig {
  const LivenessConfig({
    this.holdDuration = const Duration(milliseconds: 1200),
    this.checkTimeout = const Duration(seconds: 10),
    this.extraChecks = 3,
  });

  /// How long the customer must hold each pose.
  final Duration holdDuration;

  /// Time allowed per check before failing with [LivenessFailure.timeout].
  final Duration checkTimeout;

  /// How many random checks follow "look straight".
  final int extraChecks;
}

/// Source of pose readings. In the app this is [SimulatedPoseSource]; a
/// real build would wrap an on-device face detector here (adapter).
abstract interface class PoseSource {
  PoseReading read(LivenessCheck check, int checkIndex, Duration elapsedInCheck);
}

/// Debug options for the mock, set from the in-app Developer screen.
enum LivenessDebugMode { pass, failCheck, timeout }

/// Simulates a customer who gets into each pose after [reactionTime] and
/// holds it. [mode] lets the debug screen force a failure on check
/// [failAtIndex].
class SimulatedPoseSource implements PoseSource {
  const SimulatedPoseSource({
    this.reactionTime = const Duration(milliseconds: 900),
    this.mode = LivenessDebugMode.pass,
    this.failAtIndex = 1,
  });

  final Duration reactionTime;
  final LivenessDebugMode mode;
  final int failAtIndex;

  @override
  PoseReading read(LivenessCheck check, int checkIndex, Duration elapsedInCheck) {
    if (checkIndex == failAtIndex) {
      switch (mode) {
        case LivenessDebugMode.timeout:
          return PoseReading.notDetected;
        case LivenessDebugMode.failCheck:
          if (elapsedInCheck >= reactionTime) return PoseReading.mismatch;
          return PoseReading.notDetected;
        case LivenessDebugMode.pass:
          break;
      }
    }
    return elapsedInCheck >= reactionTime ? PoseReading.holding : PoseReading.notDetected;
  }
}

/// Immutable snapshot the UI renders.
class LivenessState {
  const LivenessState({
    required this.phase,
    required this.sequence,
    required this.index,
    required this.holdProgress,
    required this.elapsedInCheck,
    this.failure,
  });

  final LivenessPhase phase;
  final List<LivenessCheck> sequence;

  /// Index of the current check (== sequence.length once passed).
  final int index;

  /// 0..1 progress of holding the current pose.
  final double holdProgress;
  final Duration elapsedInCheck;
  final LivenessFailure? failure;

  LivenessCheck? get current => index < sequence.length ? sequence[index] : null;

  bool isDone(int i) => i < index;

  /// Overall progress for the face ring: finished checks plus the part of
  /// the current hold.
  double get overallProgress {
    if (phase == LivenessPhase.passed) return 1;
    return (index + holdProgress) / sequence.length;
  }
}

class LivenessEngine {
  LivenessEngine({required this.sequence, required this.poseSource, this.config = const LivenessConfig()})
    : _state = LivenessState(
        phase: LivenessPhase.ready,
        sequence: List.unmodifiable(sequence),
        index: 0,
        holdProgress: 0,
        elapsedInCheck: Duration.zero,
      );

  /// "Look straight" first (it gives a neutral baseline and is the easiest
  /// way in), then [LivenessConfig.extraChecks] of the rest in random
  /// order, so a recorded video can't predict the sequence.
  factory LivenessEngine.randomised({
    required Random random,
    required PoseSource poseSource,
    LivenessConfig config = const LivenessConfig(),
  }) {
    final rest = LivenessCheck.values.where((c) => c != LivenessCheck.lookStraight).toList()..shuffle(random);
    return LivenessEngine(
      sequence: [LivenessCheck.lookStraight, ...rest.take(config.extraChecks)],
      poseSource: poseSource,
      config: config,
    );
  }

  final List<LivenessCheck> sequence;
  final PoseSource poseSource;
  final LivenessConfig config;

  LivenessState _state;
  Duration _held = Duration.zero;

  LivenessState get state => _state;

  void start() {
    if (_state.phase != LivenessPhase.ready) return;
    _emit(phase: LivenessPhase.running);
  }

  /// Advance the simulation by [dt]. Returns the new state.
  LivenessState tick(Duration dt) {
    if (_state.phase != LivenessPhase.running) return _state;

    final elapsed = _state.elapsedInCheck + dt;
    final reading = poseSource.read(_state.current!, _state.index, elapsed);

    switch (reading) {
      case PoseReading.mismatch:
        return _emit(phase: LivenessPhase.failed, elapsed: elapsed, failure: LivenessFailure.checkFailed);
      case PoseReading.notDetected:
        // Holding must be continuous: losing the pose restarts the hold.
        _held = Duration.zero;
      case PoseReading.holding:
        _held += dt;
    }

    final progress = (_held.inMicroseconds / config.holdDuration.inMicroseconds).clamp(0.0, 1.0);

    if (progress >= 1) {
      _held = Duration.zero;
      final next = _state.index + 1;
      if (next >= sequence.length) {
        return _emit(phase: LivenessPhase.passed, index: next, progress: 0, elapsed: Duration.zero);
      }
      return _emit(index: next, progress: 0, elapsed: Duration.zero);
    }

    if (elapsed >= config.checkTimeout) {
      return _emit(phase: LivenessPhase.failed, progress: progress, elapsed: elapsed, failure: LivenessFailure.timeout);
    }

    return _emit(progress: progress, elapsed: elapsed);
  }

  LivenessState _emit({
    LivenessPhase? phase,
    int? index,
    double? progress,
    Duration? elapsed,
    LivenessFailure? failure,
  }) {
    return _state = LivenessState(
      phase: phase ?? _state.phase,
      sequence: _state.sequence,
      index: index ?? _state.index,
      holdProgress: progress ?? _state.holdProgress,
      elapsedInCheck: elapsed ?? _state.elapsedInCheck,
      failure: failure ?? _state.failure,
    );
  }
}

/// Copy for each check. Kept with the domain so the prompt and its screen
/// reader announcement can never drift apart.
extension LivenessCheckCopy on LivenessCheck {
  String get prompt => switch (this) {
    LivenessCheck.lookStraight => 'Look straight at the camera',
    LivenessCheck.blink => 'Blink slowly',
    LivenessCheck.turnLeft => 'Turn your head slowly to the left',
    LivenessCheck.turnRight => 'Turn your head slowly to the right',
    LivenessCheck.smile => 'Smile',
  };

  String get chipLabel => switch (this) {
    LivenessCheck.lookStraight => 'Look straight',
    LivenessCheck.blink => 'Blink',
    LivenessCheck.turnLeft => 'Turn left',
    LivenessCheck.turnRight => 'Turn right',
    LivenessCheck.smile => 'Smile',
  };
}
