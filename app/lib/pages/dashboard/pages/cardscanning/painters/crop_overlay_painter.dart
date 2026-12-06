import 'package:flutter/material.dart';

/// Phase 1 — detected card rect drawn over the full photo before first crop.
class CropEditorOverlay extends StatelessWidget {
  final Rect imageBounds;
  final Size coordinateSize;
  final Rect detectedRect;
  final VoidCallback onBackgroundTap;

  const CropEditorOverlay({
    super.key,
    required this.imageBounds,
    required this.coordinateSize,
    required this.detectedRect,
    required this.onBackgroundTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onBackgroundTap,
      child: CustomPaint(
        painter: CropOverlayPainter(
          imageBounds: imageBounds,
          coordinateSize: coordinateSize,
          detectedRect: detectedRect,
        ),
      ),
    );
  }
}

class CropOverlayPainter extends CustomPainter {
  final Rect imageBounds;
  final Size coordinateSize;
  final Rect detectedRect;

  const CropOverlayPainter({
    required this.imageBounds,
    required this.coordinateSize,
    required this.detectedRect,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sx = imageBounds.width / coordinateSize.width;
    final sy = imageBounds.height / coordinateSize.height;
    final displayRect = Rect.fromLTRB(
      imageBounds.left + detectedRect.left * sx,
      imageBounds.top + detectedRect.top * sy,
      imageBounds.left + detectedRect.right * sx,
      imageBounds.top + detectedRect.bottom * sy,
    );
    canvas.drawRect(
      displayRect,
      Paint()
        ..color = Colors.deepPurpleAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(CropOverlayPainter old) =>
      old.detectedRect != detectedRect;
}
