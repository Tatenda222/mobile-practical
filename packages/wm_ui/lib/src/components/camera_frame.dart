import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/theme.dart';
import '../tokens/tokens.dart';

/// Framing guide for the document camera: rounded viewport with four
/// corner brackets. [child] is the camera preview (or the placeholder when
/// there is no camera). [aspectRatio] follows the document: an ID-1 card
/// (85.6 x 54 mm) is ~1.59, a passport data page is ~1.42.
class DocumentFrame extends StatelessWidget {
  const DocumentFrame({super.key, required this.child, this.aspectRatio = 1.42, this.highlight = false});

  final Widget child;
  final double aspectRatio;

  /// Turn the brackets green when the photo is good to take.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return AspectRatio(
      aspectRatio: 1 / 1.05,
      child: Container(
        decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: WmRadius.cardAll),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            child,
            Padding(
              padding: const EdgeInsets.all(WmSpace.x16),
              child: Center(
                child: AspectRatio(
                  aspectRatio: aspectRatio,
                  child: CustomPaint(
                    painter: _CornersPainter(highlight ? c.primary : c.onCardFace, shadow: Colors.black54),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CornersPainter extends CustomPainter {
  _CornersPainter(this.color, {required this.shadow});

  final Color color;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    const len = 28.0;
    const r = 8.0;
    final path = Path()
      // top left
      ..moveTo(0, len)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(len, 0)
      // top right
      ..moveTo(size.width - len, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, len)
      // bottom right
      ..moveTo(size.width, size.height - len)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(size.width - len, size.height)
      // bottom left
      ..moveTo(len, size.height)
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..lineTo(0, size.height - len);

    // A soft shadow stroke keeps the brackets visible on any background.
    canvas.drawPath(
      path,
      Paint()
        ..color = shadow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CornersPainter old) => old.color != color;
}

/// Face oval for the liveness check: the preview is clipped to an oval and
/// a ring around it fills with [progress] (0 to 1).
class FaceFrame extends StatelessWidget {
  const FaceFrame({super.key, required this.child, required this.progress, this.failed = false, this.semanticLabel});

  final Widget child;
  final double progress;
  final bool failed;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final ringColor = failed ? c.error : c.primary;
    final pct = (progress.clamp(0, 1) * 100).round();
    return Semantics(
      label: semanticLabel ?? 'Face guide',
      value: '$pct percent complete',
      child: AspectRatio(
        aspectRatio: 0.8,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: progress.clamp(0.0, 1.0)),
          duration: WmMotion.of(context),
          curve: WmMotion.curve,
          builder: (context, value, _) => CustomPaint(
            foregroundPainter: _RingPainter(progress: value, color: ringColor, track: c.divider),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: ClipOval(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.track});

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final oval = rect.deflate(3);
    canvas.drawOval(
      oval,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    if (progress <= 0) return;
    canvas.drawArc(
      oval,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress || old.color != color || old.track != track;
}
