import 'package:flutter/material.dart';

/// Draws the dual outer/inner guide rectangles + hatched centering band that
/// the user adjusts in the confirmation step.
class GuideBoxesPainter extends CustomPainter {
  final Size coordinateSize;
  final Rect outerGuideRect;
  final Rect innerGuideRect;

  const GuideBoxesPainter({
    required this.coordinateSize,
    required this.outerGuideRect,
    required this.innerGuideRect,
  });

  Rect _scale(Rect r, Size s) {
    final sx = s.width / coordinateSize.width;
    final sy = s.height / coordinateSize.height;
    return Rect.fromLTRB(r.left * sx, r.top * sy, r.right * sx, r.bottom * sy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outer = _scale(outerGuideRect, size);
    final inner = _scale(innerGuideRect, size);

    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRect(outer),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    final band = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(outer)
      ..addRect(inner);
    canvas.save();
    canvas.clipPath(band);
    final hatch = Paint()
      ..color = const Color(0xFF4A80F0).withValues(alpha: 0.55)
      ..strokeWidth = 1.5;
    const spacing = 10.0;
    for (
      double x = outer.left - outer.height;
      x < outer.right + outer.height;
      x += spacing
    ) {
      canvas.drawLine(
        Offset(x, outer.top),
        Offset(x + outer.height, outer.bottom),
        hatch,
      );
    }
    for (double x = outer.left; x < outer.right + outer.height; x += spacing) {
      canvas.drawLine(
        Offset(x, outer.bottom),
        Offset(x - outer.height, outer.top),
        hatch,
      );
    }
    canvas.restore();

    canvas.drawRect(
      outer,
      Paint()
        ..color = const Color(0xFF5B8CFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawRect(
      inner,
      Paint()
        ..color = const Color(0xFF3DDC84)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(GuideBoxesPainter old) =>
      old.outerGuideRect != outerGuideRect ||
      old.innerGuideRect != innerGuideRect;
}
