import 'dart:io';

import 'package:flutter/material.dart';

import '../card_scanning_quality.dart';
import 'card_auto_crop.dart';
import 'card_corner_detector.dart';
import 'perspective_correction_handler.dart';

/// Result of automatic OpenCV corner detection + perspective warp on a capture.
class PerspectiveCaptureResult {
  final File warpedFile;
  final File sourceImage;
  final List<Offset> sourceCorners;
  final bool openCvDetected;

  const PerspectiveCaptureResult({
    required this.warpedFile,
    required this.sourceImage,
    required this.sourceCorners,
    required this.openCvDetected,
  });
}

/// Shared detect + warp logic used by [PerspectiveCorrectionPage] and the
/// scan → manual grading fast path.
class PerspectiveCapturePipeline {
  PerspectiveCapturePipeline._();

  static Future<({
    List<Offset> corners,
    Size imageSize,
    bool openCvDetected,
  })?> detectCornersOnCapture({
    required File imageFile,
    Rect? cardOuterRect,
    Size? hintImageSize,
    Rect? detectedStreamRect,
    Size? streamSize,
    List<Offset>? initialCorners,
  }) async {
    final oriented = await CardCornerDetector.loadOrientedImageForDisplay(
      imageFile,
    );
    if (oriented == null) return null;

    final imageSize = oriented.size;
    final w = imageSize.width;
    final h = imageSize.height;

    Rect? hintOuter = cardOuterRect;
    Size? hintSize = hintImageSize;

    if (hintOuter == null &&
        detectedStreamRect != null &&
        streamSize != null) {
      final mapped = await CardAutoCrop.detectCardOnOriginalPhoto(
        imagePath: imageFile.path,
        detectedStreamRect: detectedStreamRect,
        streamSize: streamSize,
      );
      if (mapped != null) {
        hintOuter = mapped.cardRect;
        hintSize = mapped.photoSize;
      }
    }

    Rect? mappedHint;
    if (hintOuter != null) {
      mappedHint = hintSize == null
          ? hintOuter
          : CardCornerDetector.mapRectBetweenSizes(
              hintOuter,
              hintSize,
              imageSize,
            );
      final nudge = CardScanningQuality.perspectiveDetectionVerticalNudgePx;
      if (nudge != 0) {
        mappedHint = CardCornerDetector.nudgeRectVertically(
          mappedHint,
          nudge,
          w,
          h,
        );
      }
    }

    final guideRect = mappedHint ?? CardCornerDetector.guideRectForImage(w, h);

    final result = await CardCornerDetector.detectForPerspective(
      imageFile,
      hintRect: mappedHint ?? guideRect,
    );

    final hasUsableCorners = result.corners.length == 4 &&
        !CardCornerDetector.isFullImageQuad(result.corners, w, h);

    final openCvDetected = result.success && hasUsableCorners;

    late final List<Offset> corners;
    if (openCvDetected) {
      corners = List<Offset>.from(result.corners);
    } else if (initialCorners != null && initialCorners.length == 4) {
      corners = List<Offset>.from(initialCorners);
    } else if (mappedHint != null) {
      corners = CardCornerDetector.cornersFromRect(mappedHint);
    } else {
      corners = CardCornerDetector.cornersFromRect(guideRect);
    }

    return (
      corners: corners,
      imageSize: imageSize,
      openCvDetected: openCvDetected,
    );
  }

  /// Detect corners and warp when OpenCV finds a valid card quad.
  static Future<PerspectiveCaptureResult?> autoWarpIfDetected({
    required File imageFile,
    Rect? cardOuterRect,
    Size? hintImageSize,
    Rect? detectedStreamRect,
    Size? streamSize,
  }) async {
    final detection = await detectCornersOnCapture(
      imageFile: imageFile,
      cardOuterRect: cardOuterRect,
      hintImageSize: hintImageSize,
      detectedStreamRect: detectedStreamRect,
      streamSize: streamSize,
    );
    if (detection == null || !detection.openCvDetected) return null;

    final cropCorners = CardCornerDetector.expandCornersOutward(
      detection.corners,
      CardScanningQuality.perspectiveCardPaddingPx,
      imageWidth: detection.imageSize.width,
      imageHeight: detection.imageSize.height,
    );

    final warped = await PerspectiveCorrectionHandler.warpPerspective(
      imageFile,
      cropCorners,
    );
    if (warped == null) return null;

    return PerspectiveCaptureResult(
      warpedFile: warped,
      sourceImage: imageFile,
      sourceCorners: detection.corners,
      openCvDetected: true,
    );
  }

  static Future<File?> warpFromCorners({
    required File imageFile,
    required List<Offset> corners,
    required Size imageSize,
  }) async {
    final cropCorners = CardCornerDetector.expandCornersOutward(
      corners,
      CardScanningQuality.perspectiveCardPaddingPx,
      imageWidth: imageSize.width,
      imageHeight: imageSize.height,
    );
    return PerspectiveCorrectionHandler.warpPerspective(imageFile, cropCorners);
  }
}
