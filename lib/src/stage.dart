/// Stage canvas: grid, pen drawing, original code-drawn sprite costumes
/// (cat / rocket / star / fish), say bubble and beep badge.
library;

import "dart:math" as math;

import "package:flutter/material.dart";

import "design.dart";
import "engine.dart";

/// What the stage shows at one moment (initial state or a trace step).
class StageView {
  final double x;
  final double y;
  final double heading;
  final bool visible;
  final double sizePercent;
  final int costume;
  final String? sayText;
  final int? beepNote;
  final List<PenSegment> segments;

  const StageView({
    this.x = 0,
    this.y = 0,
    this.heading = 90,
    this.visible = true,
    this.sizePercent = 100,
    this.costume = 0,
    this.sayText,
    this.beepNote,
    this.segments = const [],
  });

  factory StageView.fromStep(TraceStep step, List<PenSegment> segments) =>
      StageView(
        x: step.x,
        y: step.y,
        heading: step.heading,
        visible: step.visible,
        sizePercent: step.sizePercent,
        costume: step.costume,
        sayText: step.sayText,
        beepNote: step.beepNote,
        segments: segments,
      );
}

class Stage extends StatelessWidget {
  final StageView view;
  const Stage({super.key, required this.view});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.tile),
        child: Container(
          decoration: BoxDecoration(
            color: scheme.brightness == Brightness.dark
                ? const Color(0xFF1E293B)
                : const Color(0xFFE0F2FE),
            border: Border.all(color: scheme.outline, width: 1.5),
            borderRadius: BorderRadius.circular(Radii.tile),
          ),
          child: CustomPaint(
            painter: _StagePainter(view, scheme.brightness),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _StagePainter extends CustomPainter {
  final StageView view;
  final Brightness brightness;
  _StagePainter(this.view, this.brightness);

  Offset _toCanvas(double x, double y, Size size) => Offset(
    (x - kStageMinX) / (kStageMaxX - kStageMinX) * size.width,
    (kStageMaxY - y) / (kStageMaxY - kStageMinY) * size.height,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = (brightness == Brightness.dark
              ? Colors.white
              : const Color(0xFF0369A1))
          .withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var gx = -240; gx <= 240; gx += 60) {
      final top = _toCanvas(gx.toDouble(), kStageMaxY, size);
      final bottom = _toCanvas(gx.toDouble(), kStageMinY, size);
      canvas.drawLine(top, bottom, gridPaint);
    }
    for (var gy = -180; gy <= 180; gy += 60) {
      final left = _toCanvas(kStageMinX, gy.toDouble(), size);
      final right = _toCanvas(kStageMaxX, gy.toDouble(), size);
      canvas.drawLine(left, right, gridPaint);
    }
    // Axes a touch stronger.
    final axisPaint = Paint()
      ..color = gridPaint.color.withValues(alpha: 0.3)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      _toCanvas(0, kStageMaxY, size),
      _toCanvas(0, kStageMinY, size),
      axisPaint,
    );
    canvas.drawLine(
      _toCanvas(kStageMinX, 0, size),
      _toCanvas(kStageMaxX, 0, size),
      axisPaint,
    );

    // Pen drawing under the sprite.
    for (final segment in view.segments) {
      final paint = Paint()
        ..color = parseHexColor(segment.colorHex)
        ..strokeWidth = segment.size
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        _toCanvas(segment.x1, segment.y1, size),
        _toCanvas(segment.x2, segment.y2, size),
        paint,
      );
    }

    final center = _toCanvas(view.x, view.y, size);
    final scale = size.width / 480 * (view.sizePercent / 100);

    if (view.visible) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      // Heading 90 = right, 0 = up. Costumes are drawn facing right.
      canvas.rotate((view.heading - 90) * math.pi / 180);
      canvas.scale(scale);
      _drawCostume(canvas, view.costume);
      canvas.restore();
    }

    if (view.sayText != null && view.sayText!.isNotEmpty) {
      _drawSayBubble(canvas, size, center, view.sayText!);
    }
    if (view.beepNote != null) {
      _drawBeepBadge(canvas, center, view.beepNote!);
    }
  }

  void _drawSayBubble(Canvas canvas, Size size, Offset center, String text) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Color(0xFF1E293B),
          fontSize: 15,
          fontWeight: FontWeight.w600,
          fontFamily: "NotoSansMyanmar",
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 3,
    )..layout(maxWidth: size.width * 0.55);
    final bubbleWidth = textPainter.width + 24;
    final bubbleHeight = textPainter.height + 18;
    var left = center.dx + 24;
    var top = center.dy - bubbleHeight - 34;
    left = left.clamp(6, math.max(6, size.width - bubbleWidth - 6)).toDouble();
    top = top.clamp(6, math.max(6, size.height - bubbleHeight - 6)).toDouble();
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, bubbleWidth, bubbleHeight),
      const Radius.circular(14),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.white);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    // Little tail toward the sprite.
    final tail = Path()
      ..moveTo(left + 16, top + bubbleHeight)
      ..lineTo(center.dx + 8, center.dy - 22)
      ..lineTo(left + 34, top + bubbleHeight)
      ..close();
    canvas.drawPath(tail, Paint()..color = Colors.white);
    textPainter.paint(canvas, Offset(left + 12, top + 9));
  }

  void _drawBeepBadge(Canvas canvas, Offset center, int note) {
    final badgeCenter = center + const Offset(34, -40);
    canvas.drawCircle(badgeCenter, 17, Paint()..color = const Color(0xFFF59E0B));
    final textPainter = TextPainter(
      text: TextSpan(
        text: "$note",
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      badgeCenter - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  /// Costumes are drawn facing right in a ~64x64 box centred on origin.
  void _drawCostume(Canvas canvas, int costume) {
    switch (costume % kCostumeCount) {
      case 1:
        _drawRocket(canvas);
      case 2:
        _drawStar(canvas);
      case 3:
        _drawFish(canvas);
      default:
        _drawCat(canvas);
    }
  }

  void _drawCat(Canvas canvas) {
    final body = Paint()..color = const Color(0xFFF97316);
    final dark = Paint()..color = const Color(0xFF9A3412);
    // Tail.
    final tail = Path()
      ..moveTo(-22, 14)
      ..quadraticBezierTo(-42, 6, -38, -14)
      ..quadraticBezierTo(-34, -4, -20, 2)
      ..close();
    canvas.drawPath(tail, body);
    // Body + head.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-6, 8), width: 44, height: 34),
      body,
    );
    // Ears.
    for (final dx in [2.0, 22.0]) {
      final ear = Path()
        ..moveTo(dx - 7, -14)
        ..lineTo(dx, -30)
        ..lineTo(dx + 8, -13)
        ..close();
      canvas.drawPath(ear, body);
    }
    canvas.drawCircle(const Offset(13, -4), 19, body);
    // Stripes.
    for (final dx in [-16.0, -6.0, 4.0]) {
      canvas.drawLine(
        Offset(dx, -4),
        Offset(dx + 3, 8),
        Paint()
          ..color = dark.color
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round,
      );
    }
    // Muzzle, nose, eyes, whiskers.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(24, 4), width: 20, height: 14),
      Paint()..color = const Color(0xFFFFEDD5),
    );
    canvas.drawCircle(const Offset(30, 0), 3.2, Paint()..color = const Color(0xFFDB2777));
    canvas.drawCircle(const Offset(18, -9), 3.4, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(const Offset(27, -9), 3.4, Paint()..color = const Color(0xFF1E293B));
    final whisker = Paint()
      ..color = const Color(0xFF475569)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(28, 5), const Offset(42, 2), whisker);
    canvas.drawLine(const Offset(28, 8), const Offset(41, 10), whisker);
    // Feet.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-14, 24), width: 16, height: 9),
      body,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(8, 24), width: 16, height: 9),
      body,
    );
  }

  void _drawRocket(Canvas canvas) {
    // Flame.
    final flame = Path()
      ..moveTo(-26, -8)
      ..lineTo(-46, 0)
      ..lineTo(-26, 8)
      ..close();
    canvas.drawPath(flame, Paint()..color = const Color(0xFFF59E0B));
    final innerFlame = Path()
      ..moveTo(-26, -4)
      ..lineTo(-38, 0)
      ..lineTo(-26, 4)
      ..close();
    canvas.drawPath(innerFlame, Paint()..color = const Color(0xFFEF4444));
    // Fins.
    for (final sign in [-1.0, 1.0]) {
      final fin = Path()
        ..moveTo(-8, 10 * sign)
        ..lineTo(-26, 26 * sign)
        ..lineTo(-26, 8 * sign)
        ..close();
      canvas.drawPath(fin, Paint()..color = const Color(0xFFEF4444));
    }
    // Body.
    final bodyPath = Path()
      ..moveTo(-26, -11)
      ..quadraticBezierTo(6, -16, 34, 0)
      ..quadraticBezierTo(6, 16, -26, 11)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = const Color(0xFFE2E8F0));
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Window + stripe.
    canvas.drawCircle(const Offset(8, 0), 8, Paint()..color = const Color(0xFF38BDF8));
    canvas.drawCircle(
      const Offset(8, 0),
      8,
      Paint()
        ..color = const Color(0xFF0369A1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawLine(
      const Offset(-16, -12),
      const Offset(-16, 12),
      Paint()
        ..color = const Color(0xFFEF4444)
        ..strokeWidth = 5,
    );
  }

  void _drawStar(Canvas canvas) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? 30.0 : 14.0;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        radius * math.cos(angle),
        radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFACC15));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFCA8A04)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(const Offset(-7, -3), 3.2, Paint()..color = const Color(0xFF713F12));
    canvas.drawCircle(const Offset(7, -3), 3.2, Paint()..color = const Color(0xFF713F12));
    final smile = Path()
      ..moveTo(-7, 5)
      ..quadraticBezierTo(0, 11, 7, 5);
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF713F12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawFish(Canvas canvas) {
    // Tail fin.
    final tail = Path()
      ..moveTo(-16, 0)
      ..lineTo(-36, -16)
      ..lineTo(-32, 0)
      ..lineTo(-36, 16)
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFF0891B2));
    // Body.
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 62, height: 38),
      Paint()..color = const Color(0xFF22D3EE),
    );
    // Belly + stripes.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4, 8), width: 44, height: 20),
      Paint()..color = const Color(0xFFCFFAFE),
    );
    for (final dx in [-8.0, 4.0]) {
      canvas.drawLine(
        Offset(dx, -16),
        Offset(dx, 14),
        Paint()
          ..color = const Color(0xFF0891B2)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
    // Eye + mouth + bubbles.
    canvas.drawCircle(const Offset(18, -6), 5, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(19, -6), 2.8, Paint()..color = const Color(0xFF164E63));
    final mouth = Path()
      ..moveTo(26, 4)
      ..quadraticBezierTo(30, 7, 26, 10);
    canvas.drawPath(
      mouth,
      Paint()
        ..color = const Color(0xFF164E63)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    final bubble = Paint()
      ..color = const Color(0xFF7DD3FC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawCircle(const Offset(34, -14), 4, bubble);
    canvas.drawCircle(const Offset(40, -24), 3, bubble);
  }

  @override
  bool shouldRepaint(_StagePainter oldDelegate) =>
      oldDelegate.view != view || oldDelegate.brightness != brightness;
}
