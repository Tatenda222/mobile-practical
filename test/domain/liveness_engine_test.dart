import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit_app/domain/liveness.dart';

const _tick = Duration(milliseconds: 50);

/// Ticks until the engine leaves "running" or [limit] passes.
LivenessState runUntilDone(LivenessEngine e, {Duration limit = const Duration(minutes: 2)}) {
  var elapsed = Duration.zero;
  while (e.state.phase == LivenessPhase.running && elapsed < limit) {
    e.tick(_tick);
    elapsed += _tick;
  }
  return e.state;
}

/// Scripted pose source: returns [readings] per check index.
class ScriptedPoseSource implements PoseSource {
  ScriptedPoseSource(this.reading);

  final PoseReading Function(int index, Duration elapsed) reading;

  @override
  PoseReading read(LivenessCheck check, int checkIndex, Duration elapsedInCheck) => reading(checkIndex, elapsedInCheck);
}

void main() {
  const config = LivenessConfig(
    holdDuration: Duration(milliseconds: 1000),
    checkTimeout: Duration(seconds: 5),
    extraChecks: 3,
  );

  group('sequence', () {
    test('starts with look straight, then 3 distinct random checks', () {
      final e = LivenessEngine.randomised(random: Random(42), poseSource: const SimulatedPoseSource(), config: config);
      expect(e.sequence.length, 4);
      expect(e.sequence.first, LivenessCheck.lookStraight);
      expect(e.sequence.toSet().length, 4, reason: 'no repeats');
    });

    test('order changes with the seed, and is repeatable for the same seed', () {
      List<LivenessCheck> seq(int seed) =>
          LivenessEngine.randomised(random: Random(seed), poseSource: const SimulatedPoseSource()).sequence;
      expect(seq(7), seq(7));
      final distinct = {for (var s = 0; s < 20; s++) seq(s).join(',')};
      expect(distinct.length, greaterThan(1));
    });

    test('does nothing until started', () {
      final e = LivenessEngine(sequence: const [LivenessCheck.lookStraight], poseSource: const SimulatedPoseSource());
      expect(e.tick(const Duration(seconds: 30)).phase, LivenessPhase.ready);
    });
  });

  group('pass', () {
    test('passes every check when the pose is held', () {
      final e = LivenessEngine.randomised(
        random: Random(1),
        poseSource: const SimulatedPoseSource(reactionTime: Duration(milliseconds: 500)),
        config: config,
      )..start();
      final s = runUntilDone(e);
      expect(s.phase, LivenessPhase.passed);
      expect(s.index, 4);
      expect(s.overallProgress, 1);
      expect(s.failure, isNull);
    });

    test('progress rises while holding and the check advances at 100%', () {
      final e = LivenessEngine(
        sequence: const [LivenessCheck.lookStraight, LivenessCheck.blink],
        poseSource: ScriptedPoseSource((_, _) => PoseReading.holding),
        config: config,
      )..start();
      e.tick(const Duration(milliseconds: 500));
      expect(e.state.index, 0);
      expect(e.state.holdProgress, closeTo(0.5, 0.001));
      expect(e.state.overallProgress, closeTo(0.25, 0.001));
      e.tick(const Duration(milliseconds: 500));
      expect(e.state.index, 1);
      expect(e.state.holdProgress, 0);
    });

    test('losing the pose restarts the hold', () {
      var holding = true;
      final e = LivenessEngine(
        sequence: const [LivenessCheck.smile],
        poseSource: ScriptedPoseSource((_, _) => holding ? PoseReading.holding : PoseReading.notDetected),
        config: config,
      )..start();
      e.tick(const Duration(milliseconds: 800));
      expect(e.state.holdProgress, closeTo(0.8, 0.001));
      holding = false;
      e.tick(_tick);
      expect(e.state.holdProgress, 0);
      holding = true;
      e.tick(const Duration(milliseconds: 800));
      expect(e.state.phase, LivenessPhase.running, reason: 'needs a full second hold again');
    });
  });

  group('timeout', () {
    test('fails with timeout when the pose is never seen', () {
      final e = LivenessEngine.randomised(
        random: Random(3),
        poseSource: const SimulatedPoseSource(mode: LivenessDebugMode.timeout, failAtIndex: 1),
        config: config,
      )..start();
      final s = runUntilDone(e);
      expect(s.phase, LivenessPhase.failed);
      expect(s.failure, LivenessFailure.timeout);
      expect(s.index, 1, reason: 'first check passed, second timed out');
      expect(s.elapsedInCheck, greaterThanOrEqualTo(config.checkTimeout));
    });

    test('a slow but successful hold inside the timeout still passes', () {
      final e = LivenessEngine(
        sequence: const [LivenessCheck.turnLeft],
        poseSource: ScriptedPoseSource(
          (_, t) => t >= const Duration(milliseconds: 3900) ? PoseReading.holding : PoseReading.notDetected,
        ),
        config: config,
      )..start();
      expect(runUntilDone(e).phase, LivenessPhase.passed);
    });
  });

  group('fail', () {
    test('fails with checkFailed when the detector reports a mismatch', () {
      final e = LivenessEngine.randomised(
        random: Random(5),
        poseSource: const SimulatedPoseSource(mode: LivenessDebugMode.failCheck, failAtIndex: 1),
        config: config,
      )..start();
      final s = runUntilDone(e);
      expect(s.phase, LivenessPhase.failed);
      expect(s.failure, LivenessFailure.checkFailed);
      expect(s.current, e.sequence[1]);
    });

    test('a failed engine stays failed', () {
      final e = LivenessEngine(
        sequence: const [LivenessCheck.blink],
        poseSource: ScriptedPoseSource((_, _) => PoseReading.mismatch),
        config: config,
      )..start();
      e.tick(_tick);
      expect(e.state.phase, LivenessPhase.failed);
      expect(e.tick(const Duration(seconds: 10)).phase, LivenessPhase.failed);
    });
  });

  test('every check has a prompt and a chip label', () {
    for (final c in LivenessCheck.values) {
      expect(c.prompt, isNotEmpty);
      expect(c.chipLabel, isNotEmpty);
    }
  });
}
