import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../models/card_overlay_snapshot.dart';
import '../models/card_scan_result.dart';
import '../card_scanning_quality.dart';
import 'card_corner_detector.dart';

/// One-shot helper that performs the same first-crop + guide-rect setup the
/// (now-bypassed) confirmation page used to do, so the scanner page can hand
/// a fully prepared [CardScanResult] straight to the grading flow.
///
/// Pipeline:
///   1. Re-project the ML Kit rect from camera-stream coords to photo pixels.
///   2. Build a tight crop rect around the card with [paddingFactor] slack on
///      each side and write the cropped JPEG to a temp file.
///   3. Compute the outer (purple) and inner (green) guide rects in the
///      *cropped* image's pixel coordinate space, matching the layout that
///      the confirmation page used to expose to the user.
///   4. Optionally run an OpenCV corner-refinement pass on the cropped image
///      and snap the outer guide to the detected card edges. Failures are
///      swallowed so the ML Kit fallback still ships a usable result.
class CardAutoCrop {
  static const double _defaultPaddingFactor = 0.15;
  static const double _defaultOuterInset = -15.0;

  /// Produce a [CardScanResult] from a freshly captured photo + ML Kit rect.
  ///
  /// [imagePath] is the original photo. [detectedStreamRect] is the rect in
  /// camera-stream coordinates; [streamSize] is that stream's logical size.
  /// When [refineWithOpenCv] is true an OpenCV pass is run on the cropped
  /// image and the outer guide is snapped to the detected corners.
  static Future<CardScanResult?> fromCapture({
    required String imagePath,
     Rect? detectedStreamRect,
     Size? streamSize,
    double paddingFactor = _defaultPaddingFactor,
    double? paddingPx,
    double outerInset = _defaultOuterInset,
    bool refineWithOpenCv = true,
  }) async {
    try {
      final photoSize = await _decodeImageSize(File(imagePath));
      if (photoSize == null) return null;

      // Uniform scale + letterbox offset so stream coords map to photo pixels
      // without vertical drift when aspect ratios differ.
      final streamAspect = streamSize!.width / streamSize.height;
      final photoAspect = photoSize.width / photoSize.height;
      late final double scale;
      late final double offsetX;
      late final double offsetY;
      if (photoAspect > streamAspect) {
        scale = photoSize.width / streamSize.width;
        offsetX = 0.0;
        offsetY = (photoSize.height - streamSize.height * scale) / 2;
      } else {
        scale = photoSize.height / streamSize.height;
        offsetX = (photoSize.width - streamSize.width * scale) / 2;
        offsetY = 0.0;
      }
      final detectedInPhoto = Rect.fromLTRB(
        (detectedStreamRect!.left * scale + offsetX).clamp(0.0, photoSize.width),
        (detectedStreamRect!.top * scale + offsetY).clamp(0.0, photoSize.height),
        (detectedStreamRect.right * scale + offsetX).clamp(0.0, photoSize.width),
        (detectedStreamRect.bottom * scale + offsetY)
            .clamp(0.0, photoSize.height),
      );

      final padX = paddingPx ?? (detectedInPhoto.width * paddingFactor);
      final padY = paddingPx ?? (detectedInPhoto.height * paddingFactor);
      final firstCropRect = Rect.fromLTRB(
        math.max(0, detectedInPhoto.left - padX),
        math.max(0, detectedInPhoto.top - padY),
        math.min(photoSize.width, detectedInPhoto.right + padX),
        math.min(photoSize.height, detectedInPhoto.bottom + padY),
      );

      final cropped = await _cropToFile(
        sourcePath: imagePath,
        cropRect: firstCropRect,
        coordinateSpace: photoSize,
      );
      if (cropped == null) return null;

      var outerRect = _outerGuideAroundCard(
        detectedRect: detectedInPhoto,
        firstCropRect: firstCropRect,
        croppedSize: cropped.croppedSize,
        outerInset: outerInset,
      );

      // Best-effort OpenCV refinement of the outer guide. We deliberately
      // ignore failures so the ML Kit fallback is always good enough to ship.
      if (refineWithOpenCv) {
        try {
          final refined = await CardCornerDetector.detectFromFile(
            cropped.file,
            outerPadding: 0,
            profile: CardDetectionProfile.tightCrop,
          );
          if (refined.success && refined.corners.isNotEmpty) {
            final bounds = _boundsFromCorners(refined.corners);
            outerRect = Rect.fromLTRB(
              bounds.left.clamp(0.0, cropped.croppedSize.width),
              bounds.top.clamp(0.0, cropped.croppedSize.height),
              bounds.right.clamp(0.0, cropped.croppedSize.width),
              bounds.bottom.clamp(0.0, cropped.croppedSize.height),
            );
          }
        } catch (_) {
          // ignore — outerRect already has a sensible value
        }
      }

      final innerRect = CardOverlaySnapshot.innerRectFromOuter(
        outerRect,
        cropped.croppedSize,
      );

      return CardScanResult(
        imagePath: cropped.file.path,
        cardInnerRect: innerRect,
        cardOuterRect: outerRect,
        imageSize: cropped.croppedSize,
      );
    } catch (e) {
      debugPrint('CardAutoCrop.fromCapture error: $e');
      return null;
    }
  }

  /// Map stream-detected coordinates to original photo pixels.
  static Future<({Rect cardRect, Size photoSize})?> detectCardOnOriginalPhoto({
    required String imagePath,
    required Rect detectedStreamRect,
    required Size streamSize,
  }) async {
    try {
      final photoSize = await _decodeImageSize(File(imagePath));
      if (photoSize == null) return null;

      final streamAspect = streamSize.width / streamSize.height;
      final photoAspect = photoSize.width / photoSize.height;
      late final double scale;
      late final double offsetX;
      late final double offsetY;
      if (photoAspect > streamAspect) {
        scale = photoSize.width / streamSize.width;
        offsetX = 0.0;
        offsetY = (photoSize.height - streamSize.height * scale) / 2;
      } else {
        scale = photoSize.height / streamSize.height;
        offsetX = (photoSize.width - streamSize.width * scale) / 2;
        offsetY = 0.0;
      }
      final cardRect = Rect.fromLTRB(
        (detectedStreamRect.left * scale + offsetX).clamp(0.0, photoSize.width),
        (detectedStreamRect.top * scale + offsetY).clamp(0.0, photoSize.height),
        (detectedStreamRect.right * scale + offsetX).clamp(0.0, photoSize.width),
        (detectedStreamRect.bottom * scale + offsetY)
            .clamp(0.0, photoSize.height),
      );
      return (cardRect: cardRect, photoSize: photoSize);
    } catch (e) {
      debugPrint('CardAutoCrop.detectCardOnOriginalPhoto error: $e');
      return null;
    }
  }

  /// Detect the card corners on an already cropped image and return the
  /// outer/inner guide rects in that image's pixel-coordinate space. Used by
  /// the "OpenCV Auto Scan" action on the grading page.
  static Future<({Rect outerRect, Rect innerRect, Size imageSize})?>
      detectGuidesOnImage(File imageFile) async {
    try {
      final size = await _decodeImageSize(imageFile);
      if (size == null) return null;

      final result = await CardCornerDetector.detectFromFile(
        imageFile,
        outerPadding: 0,
        profile: CardDetectionProfile.tightCrop,
      );
      if (!result.success || result.corners.length != 4) {
        debugPrint(
          'OpenCV guide detect failed: ${result.errorMessage ?? "no corners"}',
        );
        return null;
      }
      if (CardCornerDetector.isFullImageQuad(
        result.corners,
        size.width,
        size.height,
      )) {
        debugPrint('OpenCV guide detect rejected full-image border');
        return null;
      }

      final outer = result.outerBoundingBox != Rect.zero
          ? result.outerBoundingBox
          : _boundsFromCorners(result.corners);
      final outerClamped = Rect.fromLTRB(
        outer.left.clamp(0.0, size.width),
        outer.top.clamp(0.0, size.height),
        outer.right.clamp(0.0, size.width),
        outer.bottom.clamp(0.0, size.height),
      );
      final inset = (math.min(outerClamped.width, outerClamped.height) * 0.025)
          .clamp(12.0, 48.0);
      final inner = CardOverlaySnapshot.innerRectFromOuter(
        outerClamped,
        size,
        inset: inset,
      );

      return (outerRect: outerClamped, innerRect: inner, imageSize: size);
    } catch (e) {
      debugPrint('CardAutoCrop.detectGuidesOnImage error: $e');
      return null;
    }
  }

  static Rect _outerGuideAroundCard({
    required Rect detectedRect,
    required Rect firstCropRect,
    required Size croppedSize,
    required double outerInset,
  }) {
    // Translate detected rect into cropped-image coords.
    final local = Rect.fromLTRB(
      detectedRect.left - firstCropRect.left,
      detectedRect.top - firstCropRect.top,
      detectedRect.right - firstCropRect.left,
      detectedRect.bottom - firstCropRect.top,
    );
    final sx = firstCropRect.width <= 0
        ? 1.0
        : croppedSize.width / firstCropRect.width;
    final sy = firstCropRect.height <= 0
        ? 1.0
        : croppedSize.height / firstCropRect.height;
    final cardInCrop = Rect.fromLTRB(
      local.left * sx,
      local.top * sy,
      local.right * sx,
      local.bottom * sy,
    );

    final pad = outerInset;
    final outerLeft = (cardInCrop.left - pad).clamp(0.0, croppedSize.width);
    final outerTop = (cardInCrop.top - pad).clamp(0.0, croppedSize.height);
    final outerRight = (cardInCrop.right + pad).clamp(0.0, croppedSize.width);
    final outerBottom =
        (cardInCrop.bottom + pad).clamp(0.0, croppedSize.height);

    const minGap = 12.0;
    return Rect.fromLTRB(
      outerLeft,
      outerTop,
      math.max(outerLeft + minGap, outerRight),
      math.max(outerTop + minGap, outerBottom),
    );
  }

  static Rect _boundsFromCorners(List<Offset> corners) {
    if (corners.isEmpty) return Rect.zero;
    double minX = corners.first.dx;
    double maxX = corners.first.dx;
    double minY = corners.first.dy;
    double maxY = corners.first.dy;
    for (final c in corners) {
      if (c.dx < minX) minX = c.dx;
      if (c.dx > maxX) maxX = c.dx;
      if (c.dy < minY) minY = c.dy;
      if (c.dy > maxY) maxY = c.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  static Future<Size?> _decodeImageSize(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final baked = img.bakeOrientation(decoded);
      return Size(baked.width.toDouble(), baked.height.toDouble());
    } catch (e) {
      debugPrint('CardAutoCrop._decodeImageSize error: $e');
      return null;
    }
  }

  static Future<_CropResult?> _cropToFile({
    required String sourcePath,
    required Rect cropRect,
    required Size coordinateSpace,
  }) async {
    try {
      final bytes = await File(sourcePath).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final original = img.bakeOrientation(decoded);

      final scaleX = original.width / coordinateSpace.width;
      final scaleY = original.height / coordinateSpace.height;

      final cropX =
          (cropRect.left * scaleX).round().clamp(0, original.width - 1);
      final cropY =
          (cropRect.top * scaleY).round().clamp(0, original.height - 1);
      final cropRight =
          (cropRect.right * scaleX).round().clamp(cropX + 1, original.width);
      final cropBottom =
          (cropRect.bottom * scaleY).round().clamp(cropY + 1, original.height);
      final cropW = math.max(1, cropRight - cropX);
      final cropH = math.max(1, cropBottom - cropY);

      final cropped = img.copyCrop(
        original,
        x: cropX,
        y: cropY,
        width: cropW,
        height: cropH,
      );
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/crop_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final croppedFile = File(path);
      await croppedFile.writeAsBytes(
        img.encodeJpg(cropped, quality: CardScanningQuality.jpegQuality),
      );

      return _CropResult(
        file: croppedFile,
        croppedSize: Size(cropW.toDouble(), cropH.toDouble()),
      );
    } catch (e) {
      debugPrint('CardAutoCrop._cropToFile error: $e');
      return null;
    }
  }
}

class _CropResult {
  final File file;
  final Size croppedSize;

  const _CropResult({required this.file, required this.croppedSize});
}
