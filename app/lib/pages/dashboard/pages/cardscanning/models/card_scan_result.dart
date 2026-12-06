import 'package:flutter/material.dart';

/// Output of the real-time card scanner flow (`CardScannerPage` →
/// `CardAutoCrop.fromCapture`).
///
/// `imagePath` is the only required field — every downstream module (auto
/// grading, manual grading, etc.) at minimum needs the captured file.
///
/// `cardInnerRect` / `cardOuterRect` / `imageSize` are populated whenever the
/// scanner produced a successful auto-crop. The green "inner" guide tracks
/// the card content edge and the purple "outer" guide tracks the outer card
/// border. Manual grading reads them to seed its inner AND outer borders so
/// the user lands on the grading screen already aligned to what the scanner
/// detected (and can fine-tune via the Reset / OpenCV Auto Scan actions in
/// `FullManualGradingPage`).
class CardScanResult {
  /// Filesystem path of the captured card image, with EXIF orientation baked
  /// into pixels.
  final String imagePath;

  /// Inner green guide rect (card content edge) inside the image at
  /// [imagePath], in image-pixel coordinates. `null` when the scanner was
  /// used without applying the second-stage crop.
  final Rect? cardInnerRect;

  /// Outer purple guide rect (card border edge) inside the image at
  /// [imagePath], in image-pixel coordinates. `null` when the scanner was
  /// used without applying the second-stage crop.
  final Rect? cardOuterRect;

  /// Pixel size of the image at [imagePath].
  final Size? imageSize;

  /// ML Kit box in camera-stream coords at tap time (before photo mapping).
  final Rect? detectedStreamRect;
  final Size? streamSize;

  const CardScanResult({
    required this.imagePath,
    this.cardInnerRect,
    this.cardOuterRect,
    this.imageSize,
    this.detectedStreamRect,
    this.streamSize,
  });

  bool get hasDetectedCardRect =>
      cardInnerRect != null && imageSize != null && imageSize!.width > 0;
}
