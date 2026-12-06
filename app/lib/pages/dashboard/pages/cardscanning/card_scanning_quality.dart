import 'package:camera/camera.dart';

/// Shared capture / export quality for every card-scanning path
/// (live scanner, auto-crop, perspective warp, manual grading).
abstract final class CardScanningQuality {
  /// Camera capture — `veryHigh` first (sharp, stable); not `max` (slow / flaky).
  static const List<ResolutionPreset> captureResolutionFallback = [
    ResolutionPreset.veryHigh,
    ResolutionPreset.high,
  ];

  /// JPEG quality for cropped / warped card exports (0–100).
  static const int jpegQuality = 95;

  /// Fixed pixel padding around the ML Kit card box before the first crop.
  /// Zooms the card in the frame so OpenCV corner detection has a tighter ROI.
  static const double mlKitCropPaddingPx = 50.0;

  /// Portrait height (px) for perspective-corrected output — high, not max.
  static const double minPerspectiveOutputHeightPx = 1920;

  /// Source-image margin (px) pushed outward from each detected corner before warp.
  static const double perspectiveCardPaddingPx = 30.0;

  /// After OpenCV corner detection, nudge the quad upward in image pixels so
  /// handles sit on the card edge (detection often sits slightly low).
  static const double perspectiveDetectionVerticalNudgePx = 6.0;

  /// Border padding (px) on the warped output at [minPerspectiveOutputHeightPx] scale.
  static const double perspectiveOutputPaddingPx = 10.0;

  /// Inner (green) guide inset from outer (purple) ML Kit / OpenCV border.
  static const double manualGradingInnerInsetPx = 15.0;

  /// Extra image-space px the outer (purple) border extends past detection.
  /// Increase [manualGradingOuterExpandRightPx] when the right outer edge sits
  /// too far inside the card — larger value pushes that edge outward.
  static const double manualGradingOuterExpandLeftPx = 0.0;
  static const double manualGradingOuterExpandRightPx = 0.0;
  static const double manualGradingOuterExpandTopPx = 4.0;
  static const double manualGradingOuterExpandBottomPx = 10.0;
}
