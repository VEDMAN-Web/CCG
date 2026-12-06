import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:opencv_dart/opencv.dart' as cv;
import 'package:path_provider/path_provider.dart';
import 'card_corner_detector.dart';
import '../card_scanning_quality.dart';

class PerspectiveCorrectionHandler {
  /// Automatically detects corners and warps the perspective of [imageFile].
  /// Ensures the output is in portrait orientation.
  static Future<File?> autoCorrectPerspective(File imageFile) async {
    try {
      final result = await CardCornerDetector.detectFromFile(
        imageFile,
        profile: CardDetectionProfile.tightCrop,
      );
      if (!result.success || result.corners.length != 4) {
        debugPrint('Auto-correction failed: No corners detected');
        return null;
      }
      return await warpPerspective(imageFile, result.corners);
    } catch (e) {
      debugPrint('PerspectiveCorrectionHandler.autoCorrectPerspective error: $e');
      return null;
    }
  }

  static Future<File?> warpPerspective(
      File imageFile,
      List<Offset> corners, {
        Size? targetSize,
      }) async {
    cv.Mat? sourceMat;
    cv.Mat? warpedMat;
    try {
      sourceMat = await _loadOrientedMat(imageFile);
      if (sourceMat.isEmpty) return null;

      final orderedCorners = _ensurePortraitOrder(corners);

      final srcPoints = cv.VecPoint2f.fromList(
        orderedCorners.map((o) => cv.Point2f(o.dx, o.dy)).toList(),
      );

      // Always compute sourceAvgH from actual corner geometry
      final sourceAvgH = ((orderedCorners[3] - orderedCorners[0]).distance +
          (orderedCorners[2] - orderedCorners[1]).distance) /
          2;

      double width;
      double height;

      if (targetSize != null) {
        width = targetSize.width;
        height = targetSize.height;
      } else {
        height = math.max(
          sourceAvgH,
          CardScanningQuality.minPerspectiveOutputHeightPx,
        );
        width = height * 0.714;
      }

      // Upscale factor: how much larger the output card is vs source card height.
      // This keeps the 30px padding visually consistent regardless of output size.
      final upscale = sourceAvgH > 1 ? height / sourceAvgH : 1.0;
      final outputPad = CardScanningQuality.perspectiveOutputPaddingPx * upscale;

      final canvasWidth = width + (outputPad * 2);
      final canvasHeight = height + (outputPad * 2);

      final dstPoints = cv.VecPoint2f.fromList([
        cv.Point2f(outputPad, outputPad),
        cv.Point2f(width + outputPad, outputPad),
        cv.Point2f(width + outputPad, height + outputPad),
        cv.Point2f(outputPad, height + outputPad),
      ]);

      final M = cv.getPerspectiveTransform2f(srcPoints, dstPoints);
      warpedMat = cv.warpPerspective(
        sourceMat,
        M,
        (canvasWidth.toInt(), canvasHeight.toInt()),
        flags: cv.INTER_LANCZOS4,
      );

      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/warped_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final params = cv.VecI32.fromList([cv.IMWRITE_JPEG_QUALITY, 100]);
      final success = cv.imwrite(path, warpedMat, params: params);

      params.dispose();
      M.dispose();
      srcPoints.dispose();
      dstPoints.dispose();

      if (success) return File(path);
      return null;
    } catch (e) {
      debugPrint('PerspectiveCorrectionHandler.warpPerspective error: $e');
      return null;
    } finally {
      sourceMat?.dispose();
      warpedMat?.dispose();
    }
  }

  /// Re-orders corners to ensure they represent a portrait rectangle.
  /// Standard order: Top-Left, Top-Right, Bottom-Right, Bottom-Left.
  static List<Offset> _ensurePortraitOrder(List<Offset> corners) {
    if (corners.length != 4) return corners;

    // 1. Sort by Y to find top and bottom halves
    final sortedByY = List<Offset>.from(corners)
      ..sort((a, b) => a.dy.compareTo(b.dy));
    
    // 2. Determine top and bottom pairs
    final topTwo = sortedByY.sublist(0, 2)..sort((a, b) => a.dx.compareTo(b.dx));
    final bottomTwo = sortedByY.sublist(2, 4)..sort((a, b) => a.dx.compareTo(b.dx));

    var tl = topTwo[0];
    var tr = topTwo[1];
    var br = bottomTwo[1];
    var bl = bottomTwo[0];

    // 3. Calculate width and height
    final w = ((tr - tl).distance + (br - bl).distance) / 2;
    final h = ((bl - tl).distance + (br - tr).distance) / 2;

    // 4. If width > height, the card is landscape.
    // Shift points to rotate 90 degrees clockwise to make it portrait.
    if (w > h) {
      // Original: [TL, TR, BR, BL] -> [BL, TL, TR, BR] (90 deg CW rotation)
      return [bl, tl, tr, br];
    }

    return [tl, tr, br, bl];
  }

  static Future<cv.Mat> _loadOrientedMat(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return cv.imread(imageFile.path, flags: cv.IMREAD_COLOR);
    }
    final baked = img.bakeOrientation(decoded);
    final encoded = Uint8List.fromList(
      img.encodeJpg(baked, quality: CardScanningQuality.jpegQuality),
    );
    return cv.imdecode(encoded, cv.IMREAD_COLOR);
  }
}
