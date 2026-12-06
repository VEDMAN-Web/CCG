import 'package:flutter/material.dart';

/// Dimmed surround with a portrait card placement frame + corner brackets.
class CardGuideOverlayPainter extends CustomPainter {
  final Color levelColor;

  const CardGuideOverlayPainter({required this.levelColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final cardH = size.height * 0.56;
    final cardW = cardH * 0.72;
    final cardRect = Rect.fromCenter(
      center: center,
      width: cardW,
      height: cardH,
    );

    final activeColor = levelColor;

    final dimPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(cardRect, const Radius.circular(10)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(dimPath, Paint()..color = Colors.transparent);

    canvas.drawRRect(
      RRect.fromRectAndRadius(cardRect, const Radius.circular(10)),
      Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    _drawCornerBrackets(canvas, cardRect, activeColor);
  }

  void _drawCornerBrackets(Canvas canvas, Rect rect, Color color) {
    const len = 20.0;
    final p = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(len, 0), p);
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, len), p);
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(-len, 0), p);
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(0, len), p);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(len, 0), p);
    canvas.drawLine(
      rect.bottomLeft,
      rect.bottomLeft + const Offset(0, -len),
      p,
    );
    canvas.drawLine(
      rect.bottomRight,
      rect.bottomRight + const Offset(-len, 0),
      p,
    );
    canvas.drawLine(
      rect.bottomRight,
      rect.bottomRight + const Offset(0, -len),
      p,
    );
  }

  @override
  bool shouldRepaint(CardGuideOverlayPainter old) =>
      old.levelColor != levelColor;
}