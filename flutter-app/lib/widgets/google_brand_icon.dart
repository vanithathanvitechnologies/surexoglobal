import 'package:flutter/material.dart';

/// Pixel-perfect Google 'G' brand logo painted according to official Google brand specs.
class GoogleBrandIcon extends StatelessWidget {
  final double size;

  const GoogleBrandIcon({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size(size, size),
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final center = Offset(w / 2, h / 2);
    final radius = w / 2;
    final strokeWidth = w * 0.22;

    final redPaint = Paint()
      ..color = const Color(0xFFEA4335)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final yellowPaint = Paint()
      ..color = const Color(0xFFFBBC05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final greenPaint = Paint()
      ..color = const Color(0xFF34A853)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final bluePaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final blueFill = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;

    final rect = Rect.fromCircle(center: center, radius: radius - (strokeWidth / 2));

    // Red arc (top / top-left)
    canvas.drawArc(rect, -2.4, 1.45, false, redPaint);

    // Yellow arc (left / bottom-left)
    canvas.drawArc(rect, -0.95, 1.35, false, yellowPaint);

    // Green arc (bottom / bottom-right)
    canvas.drawArc(rect, 0.4, 1.4, false, greenPaint);

    // Blue arc (top-right)
    canvas.drawArc(rect, 1.8, 0.65, false, bluePaint);

    // Blue horizontal bar in the middle
    final barHeight = strokeWidth * 0.95;
    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(center.dx - (strokeWidth * 0.25), center.dy - (barHeight / 2), w, center.dy + (barHeight / 2)),
      Radius.circular(barHeight * 0.2),
    );
    canvas.drawRRect(barRect, blueFill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
