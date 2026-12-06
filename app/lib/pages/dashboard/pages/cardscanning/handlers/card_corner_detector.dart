import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:opencv_dart/opencv.dart' as cv;

import '../card_scanning_quality.dart';

class CardCornerValidation {
  final bool isValid;
  final double maxAxisDefectPx;
  final double maxAngleDefectDeg;
  final List<double> axisDefectsPx;
  final List<double> angleDefectsDeg;

  const CardCornerValidation({
    required this.isValid,
    required this.maxAxisDefectPx,
    required this.maxAngleDefectDeg,
    this.axisDefectsPx = const [],
    this.angleDefectsDeg = const [],
  });

  String get displayMessage {
    if (isValid) {
      return 'Corners OK (max ${maxAxisDefectPx.toStringAsFixed(1)}px, '
          '${maxAngleDefectDeg.toStringAsFixed(1)}°)';
    }
    return 'Corner defect too high — max allowed ${CardCornerValidator.maxDefect}px / '
        '${CardCornerValidator.maxDefect}°. '
        'Got ${maxAxisDefectPx.toStringAsFixed(1)}px and '
        '${maxAngleDefectDeg.toStringAsFixed(1)}°. Reposition and scan again.';
  }
}

class CardCornerValidator {
  static const double maxDefect = 30.0;

  static CardCornerValidation validate(
      List<Offset> corners, {
        double maxAllowed = maxDefect,
      }) {
    if (corners.length != 4) {
      return const CardCornerValidation(
        isValid: false,
        maxAxisDefectPx: double.infinity,
        maxAngleDefectDeg: double.infinity,
      );
    }

    final tl = corners[0];
    final tr = corners[1];
    final br = corners[2];
    final bl = corners[3];

    final axisDefectsPx = <double>[
      (tl.dy - tr.dy).abs(),
      (bl.dy - br.dy).abs(),
      (tl.dx - bl.dx).abs(),
      (tr.dx - br.dx).abs(),
    ];

    final angleDefectsDeg = <double>[
      _angleDefectAt(bl, tl, tr),
      _angleDefectAt(tl, tr, br),
      _angleDefectAt(tr, br, bl),
      _angleDefectAt(br, bl, tl),
    ];

    final maxAxis = axisDefectsPx.reduce(math.max);
    final maxAngle = angleDefectsDeg.reduce(math.max);
    final isValid = maxAxis <= maxAllowed && maxAngle <= maxAllowed;

    return CardCornerValidation(
      isValid: isValid,
      maxAxisDefectPx: maxAxis,
      maxAngleDefectDeg: maxAngle,
      axisDefectsPx: axisDefectsPx,
      angleDefectsDeg: angleDefectsDeg,
    );
  }

  static double _angleDefectAt(Offset a, Offset b, Offset c) {
    final v1 = Offset(a.dx - b.dx, a.dy - b.dy);
    final v2 = Offset(c.dx - b.dx, c.dy - b.dy);
    final mag1 = v1.distance;
    final mag2 = v2.distance;
    if (mag1 < 1e-6 || mag2 < 1e-6) return 90.0;
    final cos = ((v1.dx * v2.dx + v1.dy * v2.dy) / (mag1 * mag2)).clamp(
      -1.0,
      1.0,
    );
    final degrees = math.acos(cos) * 180 / math.pi;
    return (degrees - 90).abs();
  }
}

class CardCornerDetectionResult {
  final bool success;
  final List<Offset> corners;
  final Rect outerBoundingBox;
  final String? errorMessage;
  final CardCornerValidation? cornerValidation;

  const CardCornerDetectionResult({
    required this.success,
    this.corners = const [],
    this.outerBoundingBox = Rect.zero,
    this.errorMessage,
    this.cornerValidation,
  });

  bool get cornersValid => cornerValidation?.isValid ?? false;
}

enum CardDetectionProfile {
  fullFrame,
  tightCrop,
  perspective,
}

class CardCornerDetector {
  static const double _targetAspect = 0.714;
  static Rect shrinkRect(Rect rect, double factor) {
    final center = rect.center;
    final newW = rect.width * factor;
    final newH = rect.height * factor;

    return Rect.fromCenter(
      center: center,
      width: newW,
      height: newH,
    );
  }
  static Rect guideRectForImage(double imageW, double imageH) {
    final guideWidth = imageW * 0.8;
    final guideHeight = math.min(guideWidth / _targetAspect, imageH * 0.85);
    return Rect.fromCenter(
      center: Offset(imageW / 2, imageH / 2),
      width: guideWidth,
      height: guideHeight,
    );
  }

  static Rect guideRectForWarpedCard(double imageW, double imageH) {
    final mx = imageW * 0.018;
    final my = imageH * 0.018;
    final expandR = CardScanningQuality.manualGradingOuterExpandRightPx;
    final expandL = CardScanningQuality.manualGradingOuterExpandLeftPx;
    final expandT = CardScanningQuality.manualGradingOuterExpandTopPx;
    final expandB = CardScanningQuality.manualGradingOuterExpandBottomPx;
    return Rect.fromLTRB(
      (mx - expandL).clamp(0.0, imageW),
      (my - expandT).clamp(0.0, imageH),
      (imageW - mx + expandR).clamp(0.0, imageW),
      (imageH - my + expandB).clamp(0.0, imageH),
    );
  }

  static List<Offset> cornersFromRect(Rect rect) => [
    Offset(rect.left, rect.top),
    Offset(rect.right, rect.top),
    Offset(rect.right, rect.bottom),
    Offset(rect.left, rect.bottom),
  ];

  static List<Offset> expandCornersOutward(
      List<Offset> corners,
      double paddingPx, {
        required double imageWidth,
        required double imageHeight,
      }) {
    if (corners.length != 4) return corners;

    final tl = corners[0];
    final tr = corners[1];
    final br = corners[2];
    final bl = corners[3];

    return [
      _clampCorner(Offset(tl.dx - paddingPx, tl.dy - paddingPx), imageWidth, imageHeight),
      _clampCorner(Offset(tr.dx + paddingPx, tr.dy - paddingPx), imageWidth, imageHeight),
      _clampCorner(Offset(br.dx + paddingPx, br.dy + paddingPx), imageWidth, imageHeight),
      _clampCorner(Offset(bl.dx - paddingPx, bl.dy + paddingPx), imageWidth, imageHeight),
    ];
  }

  static Offset _clampCorner(Offset p, double imageW, double imageH) => Offset(
    p.dx.clamp(0.0, imageW),
    p.dy.clamp(0.0, imageH),
  );

  static List<Offset> nudgeCornersVertically(
      List<Offset> corners, {
        required double deltaY,
        required double imageW,
        required double imageH,
      }) {
    if (deltaY == 0 || corners.isEmpty) return List<Offset>.from(corners);
    return corners
        .map((c) => _clampCorner(Offset(c.dx, c.dy - deltaY), imageW, imageH))
        .toList();
  }

  static Rect nudgeRectVertically(
      Rect rect,
      double deltaY,
      double imageW,
      double imageH,
      ) {
    if (deltaY == 0) return rect;
    return Rect.fromLTRB(
      rect.left.clamp(0.0, imageW),
      (rect.top - deltaY).clamp(0.0, imageH),
      rect.right.clamp(0.0, imageW),
      (rect.bottom - deltaY).clamp(0.0, imageH),
    );
  }

  static Rect mapRectBetweenSizes(Rect rect, Size fromSize, Size toSize) {
    if (fromSize.width <= 0 || fromSize.height <= 0 || fromSize == toSize) {
      return rect;
    }
    final sx = toSize.width / fromSize.width;
    final sy = toSize.height / fromSize.height;
    return Rect.fromLTRB(
      rect.left * sx,
      rect.top * sy,
      rect.right * sx,
      rect.bottom * sy,
    );
  }

  static Future<Size?> orientedImageSize(File imageFile) async {
    final data = await loadOrientedImageForDisplay(imageFile);
    return data?.size;
  }

  static Future<({Size size, Uint8List jpegBytes})?> loadOrientedImageForDisplay(
      File imageFile,
      ) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final baked = img.bakeOrientation(decoded);
      return (
      size: Size(baked.width.toDouble(), baked.height.toDouble()),
      jpegBytes: Uint8List.fromList(
        img.encodeJpg(baked, quality: CardScanningQuality.jpegQuality),
      ),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<CardCornerDetectionResult> detectFromFile(
      File imageFile, {
        Rect? searchRegion,
        double outerPadding = 8.0,
        CardDetectionProfile profile = CardDetectionProfile.fullFrame,
        bool requireAxisAligned = true,
        bool retryWithoutSearchRegion = true,
      }) async {
    cv.Mat? mat;
    try {
      mat = await _loadOrientedMat(imageFile);
      if (mat.isEmpty) {
        return const CardCornerDetectionResult(
          success: false,
          errorMessage: 'Could not load image',
        );
      }

      var result = detectFromMat(
        mat,
        searchRegion: searchRegion,
        outerPadding: outerPadding,
        profile: profile,
        requireAxisAligned: requireAxisAligned,
      );

      if (!result.success && searchRegion != null && retryWithoutSearchRegion) {
        result = detectFromMat(
          mat,
          searchRegion: null,
          outerPadding: outerPadding,
          profile: profile,
          requireAxisAligned: requireAxisAligned,
        );
      }

      return result;
    } catch (e) {
      return CardCornerDetectionResult(
        success: false,
        errorMessage: e.toString(),
      );
    } finally {
      mat?.dispose();
    }
  }

  static Future<CardCornerDetectionResult> detectForPerspective(
      File imageFile, {
        Rect? hintRect,
      }) async {
    cv.Mat? mat;
    cv.Mat? grayFull;
    try {
      mat = await _loadOrientedMat(imageFile);
      if (mat.isEmpty) {
        return const CardCornerDetectionResult(
          success: false,
          errorMessage: 'Could not load image',
        );
      }

      final imageW = mat.cols.toDouble();
      final imageH = mat.rows.toDouble();
      grayFull = cv.cvtColor(mat, cv.COLOR_BGR2GRAY);

      final expandedHint = hintRect?.inflate(
        math.max(hintRect.width, hintRect.height) * 0.12,
      );

      CardCornerDetectionResult? best;
      var bestScore = -1.0;

      final passes = <({CardDetectionProfile profile, Rect? region, bool listFirst})>[
        (profile: CardDetectionProfile.perspective, region: expandedHint, listFirst: true),
        (profile: CardDetectionProfile.perspective, region: null, listFirst: true),
        (profile: CardDetectionProfile.tightCrop, region: expandedHint, listFirst: true),
        (profile: CardDetectionProfile.tightCrop, region: null, listFirst: false),
      ];

      for (final pass in passes) {
        final result = detectFromMat(
          mat,
          searchRegion: pass.region,
          outerPadding: 0,
          profile: pass.profile,
          requireAxisAligned: false,
          preferListContours: pass.listFirst,
        );
        if (result.corners.length != 4) continue;
        if (isFullImageQuad(result.corners, imageW, imageH)) continue;

        final pickScore = _perspectivePickScore(
          result.corners,
          hintRect,
          imageW,
          imageH,
          success: result.success,
        );
        if (pickScore > bestScore) {
          bestScore = pickScore;
          best = result;
        }
        if (result.success && pickScore > 0.82) break;
      }

      List<Offset> corners;
      var success = false;

      if (best != null) {
        corners = refineQuadCorners(grayFull, best.corners);
        success = true;
      } else if (hintRect != null) {
        corners = refineQuadCorners(grayFull, cornersFromRect(hintRect));
        success = !isFullImageQuad(corners, imageW, imageH);
      } else {
        return const CardCornerDetectionResult(
          success: false,
          errorMessage: 'No card contour found',
        );
      }

      if (isFullImageQuad(corners, imageW, imageH)) {
        return const CardCornerDetectionResult(
          success: false,
          errorMessage: 'Detected image border — card edges not found',
        );
      }

      final nudge = CardScanningQuality.perspectiveDetectionVerticalNudgePx;
      if (nudge != 0) {
        corners = nudgeCornersVertically(
          corners,
          deltaY: nudge,
          imageW: imageW,
          imageH: imageH,
        );
      }

      final outer = _boundsFromCorners(corners);
      return CardCornerDetectionResult(
        success: success,
        corners: corners,
        outerBoundingBox: outer,
      );
    } catch (e) {
      return CardCornerDetectionResult(
        success: false,
        errorMessage: e.toString(),
      );
    } finally {
      mat?.dispose();
      grayFull?.dispose();
    }
  }

  static Future<CardCornerDetectionResult> detectForManualGrading(
      File imageFile, {
        Rect? hintRect,
      }) async {
    cv.Mat? mat;
    cv.Mat? grayFull;
    try {
      mat = await _loadOrientedMat(imageFile);
      if (mat.isEmpty) {
        return const CardCornerDetectionResult(
          success: false,
          errorMessage: 'Could not load image',
        );
      }

      final imageW = mat.cols.toDouble();
      final imageH = mat.rows.toDouble();
      grayFull = cv.cvtColor(mat, cv.COLOR_BGR2GRAY);

      final hint = hintRect ?? guideRectForWarpedCard(imageW, imageH);
      final expandedHint = hint.inflate(
        math.max(hint.width, hint.height) * 0.10,
      );

      CardCornerDetectionResult? best;
      var bestScore = -1.0;

      final passes = <({CardDetectionProfile profile, Rect? region, bool listFirst})>[
        (profile: CardDetectionProfile.perspective, region: expandedHint, listFirst: true),
        (profile: CardDetectionProfile.perspective, region: null, listFirst: true),
        (profile: CardDetectionProfile.tightCrop, region: expandedHint, listFirst: true),
        (profile: CardDetectionProfile.tightCrop, region: null, listFirst: false),
        (profile: CardDetectionProfile.fullFrame, region: expandedHint, listFirst: true),
      ];

      for (final pass in passes) {
        final result = detectFromMat(
          mat,
          searchRegion: pass.region,
          outerPadding: 0,
          profile: pass.profile,
          requireAxisAligned: false,
          preferListContours: pass.listFirst,
        );
        if (result.corners.length != 4) continue;
        if (isFullImageQuad(result.corners, imageW, imageH)) continue;

        final pickScore = _manualGradingPickScore(
          result.corners,
          hint,
          imageW,
          imageH,
          success: result.success,
        );
        if (pickScore > bestScore) {
          bestScore = pickScore;
          best = result;
        }
        if (result.success && pickScore > 0.82) break;
      }

      var success = false;
      List<Offset> corners = refineQuadCorners(
        grayFull,
        cornersFromRect(hint),
      );

      if (best != null) {
        final trial = refineQuadCorners(grayFull, best.corners);
        final trialBounds = _boundsFromCorners(trial);
        final trialArea = (trialBounds.width * trialBounds.height) / (imageW * imageH);
        if (trialArea >= 0.62) {
          corners = trial;
          success = true;
        }
      }

      if (!_isManualGradingQuadUsable(corners, imageW, imageH)) {
        final shrink = math.min(hint.width, hint.height) * 0.04;
        final shrunk = hint.deflate(shrink);
        corners = refineQuadCorners(grayFull, cornersFromRect(shrunk));
      }

      if (!_isManualGradingQuadUsable(corners, imageW, imageH)) {
        return const CardCornerDetectionResult(
          success: false,
          errorMessage: 'Card edges not found',
        );
      }

      final outer = _boundsFromCorners(corners);
      return CardCornerDetectionResult(
        success: success,
        corners: corners,
        outerBoundingBox: outer,
      );
    } catch (e) {
      return CardCornerDetectionResult(
        success: false,
        errorMessage: e.toString(),
      );
    } finally {
      mat?.dispose();
      grayFull?.dispose();
    }
  }

  static bool _isManualGradingQuadUsable(
      List<Offset> corners,
      double imageW,
      double imageH,
      ) {
    if (corners.length != 4 || imageW <= 0 || imageH <= 0) return false;

    final bounds = _boundsFromCorners(corners);
    if (bounds.width < imageW * 0.45 || bounds.height < imageH * 0.45) return false;

    final areaRatio = (bounds.width * bounds.height) / (imageW * imageH);
    if (areaRatio < 0.40 || areaRatio > 0.99) return false;

    final ratio = bounds.width < bounds.height
        ? bounds.width / bounds.height
        : bounds.height / bounds.width;
    if (ratio < 0.48 || ratio > 0.92) return false;

    return true;
  }

  /// Snaps quad corners to strong Canny edges along each card side.
  /// Handles rotated cards by re-ordering corners after refinement.
  static List<Offset> refineQuadCorners(cv.Mat gray, List<Offset> corners) {
    if (corners.length != 4 || gray.isEmpty) {
      return List<Offset>.from(corners);
    }

    cv.Mat? blurred;
    cv.Mat? edges;
    cv.Mat? kernel;
    try {
      blurred = cv.gaussianBlur(gray, (3, 3), 0);
      final canny = cv.canny(blurred, 50.0, 150.0);
      kernel = cv.getStructuringElement(cv.MORPH_RECT, (3, 3));
      edges = cv.dilate(canny, kernel, iterations: 1);
      canny.dispose();

      final sideLines = <({Offset point, Offset dir})>[];
      for (var i = 0; i < 4; i++) {
        final line = _fitSideLine(
          edges,
          corners[i],
          corners[(i + 1) % 4],
        );
        if (line != null) sideLines.add(line);
      }

      if (sideLines.length < 4) return List<Offset>.from(corners);

      final refined = <Offset>[];

      // Uniform shift limit based on image diagonal — avoids asymmetric
      // snapping that breaks rotated cards.
      final diagonal = math.sqrt(
        math.pow(gray.cols, 2) + math.pow(gray.rows, 2),
      );
      final maxShift = diagonal * 0.06;

      for (var i = 0; i < 4; i++) {
        final prev = sideLines[(i + 3) % 4];
        final cur = sideLines[i];

        var hit = _intersectLines(prev.point, prev.dir, cur.point, cur.dir);
        final original = corners[i];

        if (hit == null) {
          refined.add(original);
          continue;
        }

        final distance = (hit - original).distance;

        if (distance > maxShift) {
          // Partially move toward edge instead of discarding entirely
          final clamped = original + (hit - original) / distance * maxShift;
          refined.add(_clampCorner(clamped, gray.cols.toDouble(), gray.rows.toDouble()));
          continue;
        }

        // Aggressively snap to detected edge (0.85 vs old 0.65)
        hit = Offset(
          original.dx + (hit.dx - original.dx) * 0.85,
          original.dy + (hit.dy - original.dy) * 0.85,
        );

        refined.add(_clampCorner(hit, gray.cols.toDouble(), gray.rows.toDouble()));
      }

      // Re-order after refinement — rotation can shift which corner is TL
      return _orderCornerOffsets(refined);
    } catch (_) {
      return List<Offset>.from(corners);
    } finally {
      blurred?.dispose();
      edges?.dispose();
      kernel?.dispose();
    }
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

  static CardCornerDetectionResult detectFromMat(
      cv.Mat source, {
        Rect? searchRegion,
        double outerPadding = 8.0,
        CardDetectionProfile profile = CardDetectionProfile.fullFrame,
        bool requireAxisAligned = true,
        bool preferListContours = false,
      }) {
    final imageWidth = source.cols.toDouble();
    final imageHeight = source.rows.toDouble();
    if (imageWidth <= 0 || imageHeight <= 0) {
      return const CardCornerDetectionResult(
        success: false,
        errorMessage: 'Invalid image dimensions',
      );
    }

    final tuning = _tuningFor(profile);
    final maxDim = math.max(imageWidth, imageHeight);
    final scale = maxDim > tuning.workingMaxDim ? tuning.workingMaxDim / maxDim : 1.0;

    cv.Mat? scaled;
    cv.Mat? gray;
    cv.Mat? blurred;

    try {
      final working = scale < 1.0
          ? (scaled = cv.resize(source, (0, 0), fx: scale, fy: scale, interpolation: cv.INTER_AREA))
          : source;

      gray = cv.cvtColor(working, cv.COLOR_BGR2GRAY);
      final blurredMat = switch (profile) {
        CardDetectionProfile.perspective => cv.bilateralFilter(gray, 7, 60, 60),
        CardDetectionProfile.tightCrop => cv.bilateralFilter(gray, 9, 75, 75),
        CardDetectionProfile.fullFrame => cv.gaussianBlur(gray, (5, 5), 0),
      };
      blurred = blurredMat;

      final scaledSearch = _scaledSearchRegion(
        searchRegion,
        scale,
        working.cols.toDouble(),
        working.rows.toDouble(),
      );

      _CardCandidate? best;
      final imageW = working.cols.toDouble();
      final imageH = working.rows.toDouble();
      final imageArea = working.cols * working.rows;

      void runPass(int contourMode) {
        for (final binary in _buildBinaryImages(blurredMat, profile)) {
          best = _pickBestCandidate(
            binary,
            imageArea: imageArea,
            imageWidth: imageW,
            imageHeight: imageH,
            scaledSearch: scaledSearch,
            currentBest: best,
            contourMode: contourMode,
            tuning: tuning,
          );
          binary.dispose();
          if (best != null && best!.score > tuning.earlyExitScore) break;
        }
      }

      if (preferListContours) {
        runPass(cv.RETR_LIST);
        if (best == null || best!.score < tuning.listRetryMinScore) {
          runPass(cv.RETR_EXTERNAL);
        }
      } else {
        runPass(cv.RETR_EXTERNAL);
        if (best == null || best!.score < tuning.listRetryMinScore) {
          runPass(cv.RETR_LIST);
        }
      }

      if (best == null) {
        return const CardCornerDetectionResult(
          success: false,
          errorMessage: 'No card contour found',
        );
      }

      final picked = best!;
      final workingMinDim = math.min(imageW, imageH);
      final validation = CardCornerValidator.validate(
        picked.corners,
        maxAllowed: tuning.maxCornerDefectPx(workingMinDim),
      );

      final invScale = 1.0 / scale;
      final corners = picked.corners
          .map((p) => Offset(p.dx * invScale, p.dy * invScale))
          .toList();

      if (isFullImageQuad(corners, imageWidth, imageHeight)) {
        return const CardCornerDetectionResult(
          success: false,
          errorMessage: 'Detected image border — card edges not found',
        );
      }

      var minX = corners.first.dx;
      var maxX = corners.first.dx;
      var minY = corners.first.dy;
      var maxY = corners.first.dy;
      for (final c in corners) {
        minX = math.min(minX, c.dx);
        maxX = math.max(maxX, c.dx);
        minY = math.min(minY, c.dy);
        maxY = math.max(maxY, c.dy);
      }

      final outer = Rect.fromLTRB(
        (minX - outerPadding).clamp(0.0, imageWidth),
        (minY - outerPadding).clamp(0.0, imageHeight),
        (maxX + outerPadding).clamp(0.0, imageWidth),
        (maxY + outerPadding).clamp(0.0, imageHeight),
      );

      if (requireAxisAligned && !validation.isValid) {
        return CardCornerDetectionResult(
          success: false,
          corners: corners,
          outerBoundingBox: outer,
          cornerValidation: validation,
          errorMessage: validation.displayMessage,
        );
      }

      return CardCornerDetectionResult(
        success: true,
        corners: corners,
        outerBoundingBox: outer,
        cornerValidation: validation,
      );
    } catch (e) {
      return CardCornerDetectionResult(
        success: false,
        errorMessage: e.toString(),
      );
    } finally {
      scaled?.dispose();
      gray?.dispose();
      blurred?.dispose();
    }
  }

  static bool isFullImageQuad(
      List<Offset> corners,
      double imageW,
      double imageH,
      ) {
    if (corners.length != 4 || imageW <= 0 || imageH <= 0) return false;

    final bounds = _boundsFromCorners(corners);
    final marginX = imageW * 0.04;
    final marginY = imageH * 0.04;

    if (bounds.width >= imageW - marginX * 2 && bounds.height >= imageH - marginY * 2) {
      return true;
    }

    final tl = corners[0];
    final tr = corners[1];
    final br = corners[2];
    final bl = corners[3];
    return tl.dx <= marginX &&
        tl.dy <= marginY &&
        tr.dx >= imageW - marginX &&
        tr.dy <= marginY &&
        br.dx >= imageW - marginX &&
        br.dy >= imageH - marginY &&
        bl.dx <= marginX &&
        bl.dy >= imageH - marginY;
  }

  static List<cv.Mat> _buildBinaryImages(
      cv.Mat blurred,
      CardDetectionProfile profile,
      ) {
    final images = <cv.Mat>[];
    final blockSize = switch (profile) {
      CardDetectionProfile.perspective => 9,
      CardDetectionProfile.tightCrop => 11,
      CardDetectionProfile.fullFrame => 15,
    };

    images.add(cv.adaptiveThreshold(blurred, 255, cv.ADAPTIVE_THRESH_GAUSSIAN_C, cv.THRESH_BINARY, blockSize, 3));
    images.add(cv.adaptiveThreshold(blurred, 255, cv.ADAPTIVE_THRESH_GAUSSIAN_C, cv.THRESH_BINARY_INV, blockSize, 3));

    final (low, high) = switch (profile) {
      CardDetectionProfile.perspective => (25.0, 90.0),
      CardDetectionProfile.tightCrop => (35.0, 110.0),
      CardDetectionProfile.fullFrame => (50.0, 150.0),
    };
    final edges = cv.canny(blurred, low, high);
    final kernel = cv.getStructuringElement(cv.MORPH_RECT, (3, 3));
    final dilated = cv.dilate(edges, kernel, iterations: 1);
    images.add(dilated);

    final (_, otsu) = cv.threshold(blurred, 0, 255, cv.THRESH_BINARY | cv.THRESH_OTSU);
    images.add(otsu);

    final grad = cv.morphologyEx(blurred, cv.MORPH_GRADIENT, kernel);
    final (_, gradThresh) = cv.threshold(grad, 0, 255, cv.THRESH_BINARY | cv.THRESH_OTSU);
    images.add(gradThresh);
    grad.dispose();

    if (profile == CardDetectionProfile.perspective) {
      final closeK = cv.getStructuringElement(cv.MORPH_RECT, (13, 13));
      final closedBlur = cv.morphologyEx(blurred, cv.MORPH_CLOSE, closeK);
      final (_, perspOtsu) = cv.threshold(closedBlur, 0, 255, cv.THRESH_BINARY_INV | cv.THRESH_OTSU);
      images.add(perspOtsu);
      closedBlur.dispose();
      closeK.dispose();
    }

    kernel.dispose();
    return images;
  }

  static _DetectionTuning _tuningFor(CardDetectionProfile profile) {
    switch (profile) {
      case CardDetectionProfile.perspective:
        return const _DetectionTuning(
          workingMaxDim: 2200,
          minAreaFraction: 0.15,
          maxAreaFraction: 0.94,
          minWidthBalance: 0.38,
          minHeightBalance: 0.38,
          minAspect: 0.50,
          maxAspect: 0.90,
          minEdgeInsetFraction: 0.008,
          earlyExitScore: 0.75,
          listRetryMinScore: 0.55,
        );
      case CardDetectionProfile.tightCrop:
        return const _DetectionTuning(
          workingMaxDim: 1800,
          minAreaFraction: 0.22,
          maxAreaFraction: 0.86,
          minWidthBalance: 0.42,
          minHeightBalance: 0.42,
          minAspect: 0.52,
          maxAspect: 0.88,
          minEdgeInsetFraction: 0.018,
          earlyExitScore: 0.78,
          listRetryMinScore: 0.72,
        );
      case CardDetectionProfile.fullFrame:
        return const _DetectionTuning(
          workingMaxDim: 1600,
          minAreaFraction: 0.12,
          maxAreaFraction: 0.92,
          minWidthBalance: 0.50,
          minHeightBalance: 0.50,
          minAspect: 0.50,
          maxAspect: 0.88,
          minEdgeInsetFraction: 0.0,
          earlyExitScore: 0.85,
          listRetryMinScore: 1.0,
        );
    }
  }

  static _CardCandidate? _pickBestCandidate(
      cv.Mat binary, {
        required int imageArea,
        required double imageWidth,
        required double imageHeight,
        required Rect? scaledSearch,
        required _CardCandidate? currentBest,
        required int contourMode,
        required _DetectionTuning tuning,
      }) {
    cv.Mat? closed;
    cv.Mat? kernel;
    try {
      kernel = cv.getStructuringElement(cv.MORPH_RECT, (8, 8));
      closed = cv.morphologyEx(binary, cv.MORPH_CLOSE, kernel);

      final (contours, _) = cv.findContours(closed, contourMode, cv.CHAIN_APPROX_SIMPLE);

      _CardCandidate? best = currentBest;
      for (var i = 0; i < contours.length; i++) {
        final contour = contours[i];

        final area = cv.contourArea(contour);

        if (area < imageArea * tuning.minAreaFraction) continue;
        if (area > imageArea * tuning.maxAreaFraction) continue;

        final corners = _extractCorners(contour);
        if (corners == null) continue;

        if (isFullImageQuad(corners, imageWidth, imageHeight)) {
          continue;
        }

        // --------------------------------------------------
        // NEW: reject contours touching image edges
        // --------------------------------------------------

        const edgeMargin = 15.0;

        bool touchesEdge = false;

        for (final p in corners) {
          if (p.dx < edgeMargin ||
              p.dy < edgeMargin ||
              p.dx > imageWidth - edgeMargin ||
              p.dy > imageHeight - edgeMargin) {
            touchesEdge = true;
            break;
          }
        }

        if (touchesEdge) continue;

        // --------------------------------------------------
        // NEW: bounding box
        // --------------------------------------------------

        double minX = corners.first.dx;
        double maxX = corners.first.dx;
        double minY = corners.first.dy;
        double maxY = corners.first.dy;

        for (final p in corners) {
          minX = math.min(minX, p.dx);
          maxX = math.max(maxX, p.dx);
          minY = math.min(minY, p.dy);
          maxY = math.max(maxY, p.dy);
        }

        final width = maxX - minX;
        final height = maxY - minY;

        if (width <= 0 || height <= 0) continue;

        // --------------------------------------------------
        // NEW: trading card aspect ratio check
        // --------------------------------------------------

        final ratio =
            math.min(width, height) /
                math.max(width, height);

        if (ratio < 0.68 || ratio > 0.75) {
          continue;
        }

        // --------------------------------------------------
        // NEW: card must occupy enough screen
        // --------------------------------------------------

        final coverage =
            (width * height) /
                (imageWidth * imageHeight);

        if (coverage < 0.30) {
          continue;
        }

        // --------------------------------------------------
        // NEW: reject highly skewed shapes
        // --------------------------------------------------

        final rectArea = width * height;

        final rectangularity = area / rectArea;

        if (rectangularity < 0.75) {
          continue;
        }

        final score = _scoreCandidate(
          corners: corners,
          area: area,
          imageArea: imageArea,
          imageWidth: imageWidth,
          imageHeight: imageHeight,
          scaledSearch: scaledSearch,
          tuning: tuning,
        );

        if (score <= 0) continue;

        if (best == null ||
            score > best.score + 0.05 ||
            (score > best.score - 0.05 &&
                area > best.area)) {
          best = _CardCandidate(
            corners: corners,
            area: area,
            score: score,
          );
        }
      }

      return best;
    } finally {
      closed?.dispose();
      kernel?.dispose();
    }
  }

  static List<Offset>? _extractCorners(cv.VecPoint contour) {
    final peri = cv.arcLength(contour, true);
    for (final epsFactor in [0.015, 0.02, 0.025, 0.03, 0.04, 0.05, 0.065, 0.08, 0.1]) {
      final approx = cv.approxPolyDP(contour, epsFactor * peri, true);
      if (approx.length == 4 && cv.isContourConvex(approx)) {
        return _orderCornerPoints(approx);
      }
    }

    final rot = cv.minAreaRect(contour);
    final pts = cv.boxPoints(rot);
    if (pts.length == 4) {
      return _orderCornerPoints2f(pts);
    }
    return null;
  }

  static double _scoreCandidate({
    required List<Offset> corners,
    required double area,
    required int imageArea,
    required double imageWidth,
    required double imageHeight,
    required Rect? scaledSearch,
    required _DetectionTuning tuning,
  }) {
    final bounds = _boundsFromCorners(corners);

    final w = bounds.width;
    final h = bounds.height;
    final minImageDim = math.min(imageWidth, imageHeight);

    if (w < minImageDim * 0.12 || h < minImageDim * 0.15) return 0;

    final ratio = w < h ? w / h : h / w;
    if (ratio < tuning.minAspect || ratio > tuning.maxAspect) return 0;

    final areaRatio = area / imageArea;
    if (areaRatio < tuning.minAreaFraction || areaRatio > tuning.maxAreaFraction) return 0;

    final center = bounds.center;
    final dx = center.dx - imageWidth / 2;
    final dy = center.dy - imageHeight / 2;
    final maxCenterDist = math.sqrt(imageWidth * imageWidth + imageHeight * imageHeight) * 0.5;
    final centerScore = 1.0 - (math.sqrt(dx * dx + dy * dy) / maxCenterDist).clamp(0.0, 1.0);

    final tl = corners[0];
    final tr = corners[1];
    final br = corners[2];
    final bl = corners[3];

    final topWidth = (tr - tl).distance;
    final bottomWidth = (br - bl).distance;
    final leftHeight = (bl - tl).distance;
    final rightHeight = (br - tr).distance;

    final widthBalance = math.min(topWidth, bottomWidth) / math.max(topWidth, bottomWidth);
    final heightBalance = math.min(leftHeight, rightHeight) / math.max(leftHeight, rightHeight);

    if (widthBalance < tuning.minWidthBalance || heightBalance < tuning.minHeightBalance) return 0;

    if (tuning.minEdgeInsetFraction > 0) {
      final inset = _averageInsetFromEdges(corners, imageWidth, imageHeight);
      final minInset = math.min(imageWidth, imageHeight) * tuning.minEdgeInsetFraction;
      if (inset < minInset) return 0;
    }

    double regionScore = 1.0;
    double fillScore = 0.0;
    if (scaledSearch != null) {
      final quadCenter = Offset(
        corners.map((e) => e.dx).reduce((a, b) => a + b) / 4,
        corners.map((e) => e.dy).reduce((a, b) => a + b) / 4,
      );
      regionScore = scaledSearch.contains(quadCenter) ? 1.4 : 0.55;
      final searchArea = scaledSearch.width * scaledSearch.height;
      if (searchArea > 0) {
        fillScore = (area / searchArea).clamp(0.0, 1.0);
      }
    }

    final aspectScore = 1.0 - ((ratio - _targetAspect).abs() / _targetAspect).clamp(0.0, 1.0);

    if (scaledSearch != null) {
      return (aspectScore * 0.25) +
          (areaRatio.clamp(0.0, 1.0) * 0.20) +
          (fillScore * 0.25) +
          (widthBalance * 0.10) +
          (heightBalance * 0.10) +
          (centerScore * 0.05) +
          (regionScore * 0.05);
    }

    return (aspectScore * 0.35) +
        (areaRatio.clamp(0.0, 1.0) * 0.35) +
        (widthBalance * 0.10) +
        (heightBalance * 0.10) +
        (centerScore * 0.05) +
        (regionScore * 0.05);
  }

  static Rect? _scaledSearchRegion(Rect? region, double scale, double maxW, double maxH) {
    if (region == null) return null;
    final expanded = region.inflate(math.max(region.width, region.height) * 0.50);
    return Rect.fromLTRB(
      (expanded.left * scale).clamp(0.0, maxW),
      (expanded.top * scale).clamp(0.0, maxH),
      (expanded.right * scale).clamp(0.0, maxW),
      (expanded.bottom * scale).clamp(0.0, maxH),
    );
  }

  static double _averageInsetFromEdges(List<Offset> corners, double imageW, double imageH) {
    double insetAt(Offset p) =>
        math.min(math.min(p.dx, imageW - p.dx), math.min(p.dy, imageH - p.dy));
    return corners.map(insetAt).reduce((a, b) => a + b) / corners.length;
  }

  static Rect _boundsFromCorners(List<Offset> corners) {
    var minX = corners.first.dx;
    var maxX = corners.first.dx;
    var minY = corners.first.dy;
    var maxY = corners.first.dy;
    for (final c in corners) {
      minX = math.min(minX, c.dx);
      maxX = math.max(maxX, c.dx);
      minY = math.min(minY, c.dy);
      maxY = math.max(maxY, c.dy);
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  static List<Offset> _orderCornerPoints(cv.VecPoint pts) {
    final points = <Offset>[
      for (var i = 0; i < pts.length; i++)
        Offset(pts[i].x.toDouble(), pts[i].y.toDouble()),
    ];
    return _orderCornerOffsets(points);
  }

  static List<Offset> _orderCornerPoints2f(cv.VecPoint2f pts) {
    final points = <Offset>[
      for (var i = 0; i < pts.length; i++) Offset(pts[i].x, pts[i].y),
    ];
    return _orderCornerOffsets(points);
  }

  /// Robust corner ordering for any rotation angle.
  /// Uses centroid-angle sort so TL/TR/BR/BL assignment is correct
  /// even when the card is significantly rotated.
  static List<Offset> _orderCornerOffsets(List<Offset> points) {
    if (points.length != 4) return points;

    // Centroid
    final cx = points.map((p) => p.dx).reduce((a, b) => a + b) / 4;
    final cy = points.map((p) => p.dy).reduce((a, b) => a + b) / 4;

    // Sort clockwise by angle from centroid
    final sorted = [...points];
    sorted.sort((a, b) {
      final angleA = math.atan2(a.dy - cy, a.dx - cx);
      final angleB = math.atan2(b.dy - cy, b.dx - cx);
      return angleA.compareTo(angleB);
    });

    // Find TL: corner with smallest x+y sum (closest to top-left origin)
    int tlIndex = 0;
    double minSum = double.infinity;
    for (int i = 0; i < 4; i++) {
      final s = sorted[i].dx + sorted[i].dy;
      if (s < minSum) {
        minSum = s;
        tlIndex = i;
      }
    }

    // Rotate so TL is first, clockwise order: TL, TR, BR, BL
    return [
      sorted[tlIndex % 4],
      sorted[(tlIndex + 1) % 4],
      sorted[(tlIndex + 2) % 4],
      sorted[(tlIndex + 3) % 4],
    ];
  }

  static double _manualGradingPickScore(
      List<Offset> corners,
      Rect hint,
      double imageW,
      double imageH, {
        required bool success,
      }) {
    var score = _perspectivePickScore(corners, hint, imageW, imageH, success: success);
    final bounds = _boundsFromCorners(corners);
    final areaRatio = (bounds.width * bounds.height) / (imageW * imageH);
    if (areaRatio >= 0.72 && areaRatio <= 0.98) {
      score += 0.28;
    } else if (areaRatio < 0.58) {
      score -= 0.40;
    }
    return score;
  }

  static double _perspectivePickScore(
      List<Offset> corners,
      Rect? hint,
      double imageW,
      double imageH, {
        required bool success,
      }) {
    final bounds = _boundsFromCorners(corners);
    var score = success ? 0.45 : 0.30;

    final areaRatio = (bounds.width * bounds.height) / (imageW * imageH);
    score += areaRatio.clamp(0.12, 0.92) * 0.18;

    final ratio = bounds.width < bounds.height
        ? bounds.width / bounds.height
        : bounds.height / bounds.width;
    score += (1.0 - ((ratio - _targetAspect).abs() / _targetAspect).clamp(0.0, 1.0)) * 0.12;

    if (hint != null && hint.width > 0 && hint.height > 0) {
      final inter = bounds.intersect(hint);
      if (inter.width > 0 && inter.height > 0) {
        final interArea = inter.width * inter.height;
        final unionArea = bounds.width * bounds.height + hint.width * hint.height - interArea;
        final iou = interArea / unionArea;
        score += iou * 0.38;

        final sizeSim = math.min(bounds.width / hint.width, hint.width / bounds.width).clamp(0.0, 1.0) *
            math.min(bounds.height / hint.height, hint.height / bounds.height).clamp(0.0, 1.0);
        score += sizeSim * 0.12;
      }
    }

    return score;
  }

  static ({Offset point, Offset dir})? _fitSideLine(cv.Mat edges, Offset p0, Offset p1) {
    const perpSearch = 35.0;
    const samples = 28;
    final edgePts = <Offset>[];

    for (var i = 0; i <= samples; i++) {
      final t = i / samples;
      final sp = Offset(p0.dx + (p1.dx - p0.dx) * t, p0.dy + (p1.dy - p0.dy) * t);
      final tangent = p1 - p0;
      if (tangent.distance < 1) continue;
      final tanN = tangent / tangent.distance;
      final perp = Offset(-tanN.dy, tanN.dx);

      var bestP = sp;
      var bestV = 0;
      for (var d = -perpSearch; d <= perpSearch; d += 2) {
        final p = sp + perp * d;
        final v = _edgeValue(edges, p.dx.round(), p.dy.round());
        if (v > bestV) {
          bestV = v;
          bestP = p;
        }
      }
      if (bestV > 0) edgePts.add(bestP);
    }

    if (edgePts.length < 4) return null;
    return _fitLine(edgePts);
  }

  static ({Offset point, Offset dir}) _fitLine(List<Offset> pts) {
    final cx = pts.map((e) => e.dx).reduce((a, b) => a + b) / pts.length;
    final cy = pts.map((e) => e.dy).reduce((a, b) => a + b) / pts.length;
    var sxx = 0.0;
    var sxy = 0.0;
    var syy = 0.0;
    for (final p in pts) {
      final dx = p.dx - cx;
      final dy = p.dy - cy;
      sxx += dx * dx;
      sxy += dx * dy;
      syy += dy * dy;
    }
    final theta = 0.5 * math.atan2(2 * sxy, sxx - syy);
    final dir = Offset(math.cos(theta), math.sin(theta));
    return (point: Offset(cx, cy), dir: dir);
  }

  static Offset? _intersectLines(Offset p1, Offset d1, Offset p2, Offset d2) {
    final cross = d1.dx * d2.dy - d1.dy * d2.dx;
    if (cross.abs() < 1e-8) return null;
    final diff = p2 - p1;
    final t = (diff.dx * d2.dy - diff.dy * d2.dx) / cross;
    return p1 + d1 * t;
  }

  static int _edgeValue(cv.Mat edges, int x, int y) {
    if (x < 0 || y < 0 || x >= edges.cols || y >= edges.rows) return 0;
    final data = edges.data;
    if (data.isEmpty) return 0;
    final idx = y * edges.cols + x;
    if (idx < 0 || idx >= data.length) return 0;
    return data[idx];
  }
}

class _CardCandidate {
  final List<Offset> corners;
  final double area;
  final double score;

  const _CardCandidate({
    required this.corners,
    required this.area,
    required this.score,
  });
}

class _DetectionTuning {
  final double workingMaxDim;
  final double minAreaFraction;
  final double maxAreaFraction;
  final double minWidthBalance;
  final double minHeightBalance;
  final double minAspect;
  final double maxAspect;
  final double minEdgeInsetFraction;
  final double earlyExitScore;
  final double listRetryMinScore;

  const _DetectionTuning({
    required this.workingMaxDim,
    required this.minAreaFraction,
    required this.maxAreaFraction,
    required this.minWidthBalance,
    required this.minHeightBalance,
    required this.minAspect,
    required this.maxAspect,
    required this.minEdgeInsetFraction,
    required this.earlyExitScore,
    required this.listRetryMinScore,
  });

  double maxCornerDefectPx(double workingMinDim) =>
      math.max(CardCornerValidator.maxDefect, workingMinDim * 0.045);
}