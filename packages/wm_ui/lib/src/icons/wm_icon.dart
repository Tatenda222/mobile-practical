import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens/theme.dart';
import '../tokens/tokens.dart';

/// Outlined icons drawn on a 24 x 24 grid with a 1.5 px stroke, as the
/// design language asks. Material Icons use a ~2 px stroke, so we draw our
/// own small set instead of approximating with a font.
enum WmIcons {
  home,
  card,
  activity,
  profile,
  eye,
  eyeOff,
  snowflake,
  sliders,
  lock,
  check,
  close,
  back,
  forward,
  camera,
  upload,
  shield,
  bell,
  sun,
  moon,
  alert,
  info,
  refresh,
  face,
  document,
  grid,
  wallet,
  arrowUp,
  arrowDown,
  phone,
  wrench,
}

class WmIcon extends StatelessWidget {
  const WmIcon(this.icon, {super.key, this.size = WmSize.icon, this.color, this.semanticLabel});

  final WmIcons icon;
  final double size;
  final Color? color;

  /// Leave null for decorative icons so screen readers skip them.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final paint = CustomPaint(size: Size.square(size), painter: _IconPainter(icon, color ?? context.wm.textPrimary));
    if (semanticLabel == null) return ExcludeSemantics(child: paint);
    return Semantics(label: semanticLabel, image: true, child: paint);
  }
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.icon, this.color);

  final WmIcons icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.scale(s);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      // Keep 1.5 px on screen regardless of icon size.
      ..strokeWidth = WmSize.iconStroke / s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void line(double x1, double y1, double x2, double y2) => canvas.drawLine(Offset(x1, y1), Offset(x2, y2), p);
    void poly(List<double> pts) {
      final path = Path()..moveTo(pts[0], pts[1]);
      for (var i = 2; i < pts.length; i += 2) {
        path.lineTo(pts[i], pts[i + 1]);
      }
      canvas.drawPath(path, p);
    }

    void rrect(double l, double t, double w, double h, double r) =>
        canvas.drawRRect(RRect.fromLTRBR(l, t, l + w, t + h, Radius.circular(r)), p);
    void circle(double x, double y, double r) => canvas.drawCircle(Offset(x, y), r, p);

    switch (icon) {
      case WmIcons.home:
        poly([3.5, 10.5, 12, 3.5, 20.5, 10.5, 20.5, 20, 14.5, 20, 14.5, 14, 9.5, 14, 9.5, 20, 3.5, 20, 3.5, 10.5]);
      case WmIcons.card:
        rrect(2.75, 5.5, 18.5, 13, 2);
        line(2.75, 9.75, 21.25, 9.75);
        line(6, 15, 10, 15);
      case WmIcons.activity:
        poly([3, 12, 7, 12, 10, 5, 14, 19, 17, 12, 21, 12]);
      case WmIcons.profile:
        circle(12, 8, 3.75);
        canvas.drawPath(
          Path()
            ..moveTo(4.75, 20)
            ..cubicTo(4.75, 16, 8, 14, 12, 14)
            ..cubicTo(16, 14, 19.25, 16, 19.25, 20),
          p,
        );
      case WmIcons.eye:
        _eye(canvas, p);
      case WmIcons.eyeOff:
        _eye(canvas, p);
        line(4, 4, 20, 20);
      case WmIcons.snowflake:
        line(12, 3, 12, 21);
        line(4.2, 7.5, 19.8, 16.5);
        line(4.2, 16.5, 19.8, 7.5);
        poly([9.5, 4.5, 12, 6.5, 14.5, 4.5]);
        poly([9.5, 19.5, 12, 17.5, 14.5, 19.5]);
      case WmIcons.sliders:
        line(4, 7, 7, 7);
        line(11, 7, 20, 7);
        circle(9, 7, 2);
        line(4, 17, 13, 17);
        line(17, 17, 20, 17);
        circle(15, 17, 2);
      case WmIcons.lock:
        rrect(5, 10.5, 14, 10, 2);
        canvas.drawPath(
          Path()
            ..moveTo(8, 10.5)
            ..lineTo(8, 7.5)
            ..arcToPoint(const Offset(16, 7.5), radius: const Radius.circular(4))
            ..lineTo(16, 10.5),
          p,
        );
        line(12, 14.5, 12, 16.5);
      case WmIcons.check:
        poly([5, 12.5, 9.75, 17, 19, 7.5]);
      case WmIcons.close:
        line(6, 6, 18, 18);
        line(18, 6, 6, 18);
      case WmIcons.back:
        poly([15, 5, 8, 12, 15, 19]);
      case WmIcons.forward:
        poly([9, 5, 16, 12, 9, 19]);
      case WmIcons.camera:
        canvas.drawPath(
          Path()
            ..moveTo(3, 9)
            ..arcToPoint(const Offset(5, 7), radius: const Radius.circular(2))
            ..lineTo(7.5, 7)
            ..lineTo(9, 4.75)
            ..lineTo(15, 4.75)
            ..lineTo(16.5, 7)
            ..lineTo(19, 7)
            ..arcToPoint(const Offset(21, 9), radius: const Radius.circular(2))
            ..lineTo(21, 18)
            ..arcToPoint(const Offset(19, 20), radius: const Radius.circular(2))
            ..lineTo(5, 20)
            ..arcToPoint(const Offset(3, 18), radius: const Radius.circular(2))
            ..close(),
          p,
        );
        circle(12, 13.25, 3.5);
      case WmIcons.upload:
        line(12, 15, 12, 4);
        poly([7.5, 8.5, 12, 4, 16.5, 8.5]);
        poly([4, 14.5, 4, 19, 20, 19, 20, 14.5]);
      case WmIcons.shield:
        _shield(canvas, p);
        poly([8.75, 12, 11, 14.25, 15.25, 10]);
      case WmIcons.bell:
        canvas.drawPath(
          Path()
            ..moveTo(6, 16.5)
            ..lineTo(6, 10.5)
            ..arcToPoint(const Offset(18, 10.5), radius: const Radius.circular(6))
            ..lineTo(18, 16.5)
            ..lineTo(19.5, 18)
            ..lineTo(4.5, 18)
            ..close(),
          p,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10, 20.5)
            ..arcToPoint(const Offset(14, 20.5), radius: const Radius.circular(2.2), clockwise: false),
          p,
        );
      case WmIcons.sun:
        circle(12, 12, 4);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          line(12 + 6.5 * math.cos(a), 12 + 6.5 * math.sin(a), 12 + 8.5 * math.cos(a), 12 + 8.5 * math.sin(a));
        }
      case WmIcons.moon:
        canvas.drawPath(
          Path()
            ..moveTo(19.5, 14.5)
            ..arcToPoint(const Offset(9.5, 4.5), radius: const Radius.circular(8), largeArc: true)
            ..arcToPoint(const Offset(19.5, 14.5), radius: const Radius.circular(7.2), clockwise: false),
          p,
        );
      case WmIcons.alert:
        poly([12, 3.75, 21, 19.5, 3, 19.5, 12, 3.75]);
        line(12, 9.5, 12, 13.5);
        line(12, 16.5, 12, 16.6);
      case WmIcons.info:
        circle(12, 12, 9);
        line(12, 11, 12, 16.5);
        line(12, 7.75, 12, 7.85);
      case WmIcons.refresh:
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(12, 12), radius: 7.5),
          -math.pi / 2.6,
          math.pi * 1.65,
          false,
          p,
        );
        poly([15.5, 3.5, 17.6, 6.3, 14.6, 7.9]);
      case WmIcons.face:
        circle(12, 12, 9);
        line(9, 10, 9, 10.1);
        line(15, 10, 15, 10.1);
        canvas.drawPath(
          Path()
            ..moveTo(8.75, 14.25)
            ..quadraticBezierTo(12, 17.5, 15.25, 14.25),
          p,
        );
      case WmIcons.document:
        poly([14, 3, 6, 3, 6, 21, 18, 21, 18, 7, 14, 3, 14, 7, 18, 7]);
        line(9, 12, 15, 12);
        line(9, 16, 13, 16);
      case WmIcons.grid:
        rrect(4, 4, 6.5, 6.5, 1.5);
        rrect(13.5, 4, 6.5, 6.5, 1.5);
        rrect(4, 13.5, 6.5, 6.5, 1.5);
        rrect(13.5, 13.5, 6.5, 6.5, 1.5);
      case WmIcons.wallet:
        rrect(3, 6, 18, 14, 2.5);
        poly([3, 9, 16, 4, 17, 6]);
        rrect(14.5, 11, 6.5, 4, 2);
      case WmIcons.arrowUp:
        line(7, 17, 17, 7);
        poly([9, 7, 17, 7, 17, 15]);
      case WmIcons.arrowDown:
        line(17, 7, 7, 17);
        poly([7, 9, 7, 17, 15, 17]);
      case WmIcons.phone:
        rrect(7, 2.75, 10, 18.5, 2.5);
        line(11, 18, 13, 18);
      case WmIcons.wrench:
        canvas.drawPath(
          Path()
            ..moveTo(14.5, 4)
            ..arcToPoint(const Offset(19.9, 9.5), radius: const Radius.circular(5.5))
            ..lineTo(17, 9.5)
            ..lineTo(14.5, 7)
            ..close(),
          p,
        );
        poly([14.8, 9.2, 5, 19, 5, 19]);
        circle(5.75, 18.25, 1.2);
    }
  }

  void _eye(Canvas canvas, Paint p) {
    canvas.drawPath(
      Path()
        ..moveTo(2.5, 12)
        ..cubicTo(5, 7, 8.5, 5.25, 12, 5.25)
        ..cubicTo(15.5, 5.25, 19, 7, 21.5, 12)
        ..cubicTo(19, 17, 15.5, 18.75, 12, 18.75)
        ..cubicTo(8.5, 18.75, 5, 17, 2.5, 12)
        ..close(),
      p,
    );
    canvas.drawCircle(const Offset(12, 12), 3, p);
  }

  void _shield(Canvas canvas, Paint p) {
    canvas.drawPath(
      Path()
        ..moveTo(12, 3)
        ..lineTo(19.5, 6)
        ..lineTo(19.5, 11.5)
        ..cubicTo(19.5, 16, 16.3, 19.6, 12, 21)
        ..cubicTo(7.7, 19.6, 4.5, 16, 4.5, 11.5)
        ..lineTo(4.5, 6)
        ..close(),
      p,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.icon != icon || old.color != color;
}
