import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';

/// Draws the live ML Kit card bounding box + 4-corner accents over the camera
/// preview. Box tint is driven by the spirit-level score so the user can tell
/// at a glance whether they're aligned.
class ObjectDetectorPainter extends CustomPainter {
  final List<DetectedObject> objects;
  final Size imageSize;
  final InputImageRotation rotation;
  final CameraLensDirection lensDirection;
  final Color levelColor;

  ObjectDetectorPainter(
    this.objects,
    this.imageSize,
    this.rotation,
    this.lensDirection, {
    this.levelColor = Colors.greenAccent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final boxColor = levelColor;
    final paintCorners = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..color = boxColor
      ..strokeCap = StrokeCap.round;
    final paintFill = Paint()
      ..style = PaintingStyle.fill
      ..color = boxColor.withAlpha(70);

    for (final object in objects) {
      final rect = _translateRect(object.boundingBox, imageSize, size);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        paintFill,
      );

      const cs = 25.0;
      canvas.drawPath(
        Path()
          ..moveTo(rect.left, rect.top + cs)
          ..lineTo(rect.left, rect.top)
          ..lineTo(rect.left + cs, rect.top)
          ..moveTo(rect.right - cs, rect.top)
          ..lineTo(rect.right, rect.top)
          ..lineTo(rect.right, rect.top + cs)
          ..moveTo(rect.right, rect.bottom - cs)
          ..lineTo(rect.right, rect.bottom)
          ..lineTo(rect.right - cs, rect.bottom)
          ..moveTo(rect.left + cs, rect.bottom)
          ..lineTo(rect.left, rect.bottom)
          ..lineTo(rect.left, rect.bottom - cs),
        paintCorners,
      );

      final dot = Paint()..color = boxColor;
      canvas.drawCircle(rect.topLeft, 6, dot);
      canvas.drawCircle(rect.topRight, 6, dot);
      canvas.drawCircle(rect.bottomLeft, 6, dot);
      canvas.drawCircle(rect.bottomRight, 6, dot);
    }
  }

  Rect _translateRect(Rect rect, Size imageSize, Size widgetSize) {
    final sx = widgetSize.width / imageSize.width;
    final sy = widgetSize.height / imageSize.height;
    double left = rect.left * sx;
    double top = rect.top * sy;
    double right = rect.right * sx;
    double bottom = rect.bottom * sy;
    if (lensDirection == CameraLensDirection.front) {
      final tmp = left;
      left = widgetSize.width - right;
      right = widgetSize.width - tmp;
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  @override
  bool shouldRepaint(ObjectDetectorPainter old) =>
      old.objects != objects ||
      old.imageSize != imageSize ||
      old.levelColor != levelColor;
}
