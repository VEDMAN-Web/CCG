import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../apptheme/app_colors.dart';
import '../../../../apptheme/app_constants.dart';
import '../../../../apptheme/app_textstyle.dart';
import '../../../../widgets/common_appbar.dart';
import '../../../../widgets/common_widgets.dart';
import 'card_scanning_quality.dart';
import 'handlers/card_auto_crop.dart';
import 'handlers/card_corner_detector.dart';
import 'handlers/perspective_correction_handler.dart';

class PerspectiveCorrectionPage extends StatefulWidget {
  final File imageFile;
  final List<Offset>? initialCorners;

  /// ML Kit / auto-crop outer card rect in image pixels — used to focus OpenCV
  /// inside the guide box instead of the full image frame.
  final Rect? cardOuterRect;

  /// Pixel size of [imageFile] when [cardOuterRect] was computed.
  final Size? hintImageSize;

  /// Stream ML Kit hint from scanner — mapped to photo pixels on this page.
  final Rect? detectedStreamRect;
  final Size? streamSize;

  final bool isFront;

  const PerspectiveCorrectionPage({
    super.key,
    required this.imageFile,
    this.initialCorners,
    this.cardOuterRect,
    this.hintImageSize,
    this.detectedStreamRect,
    this.streamSize,
    required this.isFront,
  });

  @override
  State<PerspectiveCorrectionPage> createState() =>
      _PerspectiveCorrectionPageState();
}

class _PerspectiveCorrectionPageState extends State<PerspectiveCorrectionPage> {
  List<Offset> _corners = [];
  bool _isLoading = true;
  bool _isOpenCvDetected = false;
  Size? _imageSize;
  Rect? _guideRect;
  Uint8List? _displayBytes;

  final GlobalKey _imageKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _initializeCorners();
  }

  Future<void> _initializeCorners({bool showFeedback = false}) async {
    if (mounted) setState(() => _isLoading = true);

    final oriented = await CardCornerDetector.loadOrientedImageForDisplay(
      widget.imageFile,
    );
    if (oriented == null) {
      if (mounted) {
        showToast(message: 'Could not load image');
        setState(() => _isLoading = false);
      }
      return;
    }

    _displayBytes = oriented.jpegBytes;
    _imageSize = oriented.size;

    final w = _imageSize!.width;
    final h = _imageSize!.height;

    Rect? hintOuter = widget.cardOuterRect;
    Size? hintSize = widget.hintImageSize;

    if (hintOuter == null &&
        widget.detectedStreamRect != null &&
        widget.streamSize != null) {
      final mapped = await CardAutoCrop.detectCardOnOriginalPhoto(
        imagePath: widget.imageFile.path,
        detectedStreamRect: widget.detectedStreamRect!,
        streamSize: widget.streamSize!,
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
              _imageSize!,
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

    _guideRect = mappedHint ?? CardCornerDetector.guideRectForImage(w, h);

    final result = await CardCornerDetector.detectForPerspective(
      widget.imageFile,
      hintRect: mappedHint ?? _guideRect,
    );

    final hasUsableCorners = result.corners.length == 4 &&
        !CardCornerDetector.isFullImageQuad(result.corners, w, h);

    _isOpenCvDetected = result.success && hasUsableCorners;

    // Handles sit on detected card edges; 30px crop margin applied on confirm.
    if (_isOpenCvDetected) {
      _corners = List<Offset>.from(result.corners);
    } else if (mappedHint != null) {
      _corners = CardCornerDetector.cornersFromRect(mappedHint);
    } else if (widget.initialCorners != null &&
        widget.initialCorners!.length == 4) {
      _corners = List.from(widget.initialCorners!);
    } else {
      _corners = CardCornerDetector.cornersFromRect(_guideRect!);
    }

    if (showFeedback && mounted) {
      showToast(
        message: _isOpenCvDetected
            ? 'Card corners detected — drag to fine-tune'
            : 'Tap image or refresh to re-detect corners',
      );
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _onPanUpdate(
    int index,
    DragUpdateDetails details,
    Size displayedSize,
  ) {
    final renderBox = _imageKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || _imageSize == null) return;

    final localPosition = renderBox.globalToLocal(details.globalPosition);
    final scaleX = _imageSize!.width / displayedSize.width;
    final scaleY = _imageSize!.height / displayedSize.height;

    setState(() {
      _isOpenCvDetected = false;
      _corners[index] = Offset(
        (localPosition.dx * scaleX).clamp(0, _imageSize!.width),
        (localPosition.dy * scaleY).clamp(0, _imageSize!.height),
      );
    });
  }

  Future<void> _onConfirm() async {
    if (_corners.length != 4) {
      showToast(message: 'Place all 4 corners on the card edges');
      return;
    }

    setState(() => _isLoading = true);
    final cropCorners = CardCornerDetector.expandCornersOutward(
      _corners,
      CardScanningQuality.perspectiveCardPaddingPx,
      imageWidth: _imageSize!.width,
      imageHeight: _imageSize!.height,
    );
    final warpedFile = await PerspectiveCorrectionHandler.warpPerspective(
      widget.imageFile,
      cropCorners,
    );
    if (mounted) setState(() => _isLoading = false);

    if (warpedFile != null) {
      Get.back(result: warpedFile);
    } else {
      showToast(message: 'Failed to correct perspective');
    }
  }

  Widget _buildStatusChip() {
    if (_isOpenCvDetected) {
      return _statusPill('CORNERS DETECTED', Colors.green);
    }

    final validation = CardCornerValidator.validate(_corners);
    if (validation.isValid) {
      return _statusPill('CORNERS ALIGNED', Colors.green);
    }
    if (validation.maxAngleDefectDeg < 15 && validation.maxAxisDefectPx < 60) {
      return _statusPill('ADJUST SLIGHTLY', Colors.orange);
    }
    return _statusPill('ALIGN CORNERS', const Color(0xFFC62828));
  }

  Widget _statusPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: AppTextStyle.bold18(color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: commonAppbar(
        title: 'Perspective Correction',
        action: [
          IconButton(
            onPressed: () => _initializeCorners(showFeedback: true),
            icon: Icon(Icons.refresh, color: isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,),
            tooltip: 'Auto-detect corners',
          ),
          IconButton(
            onPressed: _onConfirm,
            icon: Icon(Icons.check, color: isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,),
            tooltip: 'Confirm alignment',
          ),
        ],
      ),
      body: _isLoading || _imageSize == null || _displayBytes == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: _buildStatusChip(),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final double screenW = constraints.maxWidth;
                      final double screenH = constraints.maxHeight;
                      final double imageAR =
                          _imageSize!.width / _imageSize!.height;

                      double displayW, displayH;
                      if (screenW / screenH > imageAR) {
                        displayH = screenH;
                        displayW = screenH * imageAR;
                      } else {
                        displayW = screenW;
                        displayH = screenW / imageAR;
                      }

                      final displayedSize = Size(displayW, displayH);
                      final scaleX = displayW / _imageSize!.width;
                      final scaleY = displayH / _imageSize!.height;

                      final validation = CardCornerValidator.validate(_corners);
                      final Color themeColor = _isOpenCvDetected
                          ? Colors.green
                          : validation.isValid
                              ? Colors.green
                              : (validation.maxAngleDefectDeg < 15
                                  ? Colors.orange
                                  : Colors.red);

                      final displayCorners = _corners
                          .map((o) => Offset(o.dx * scaleX, o.dy * scaleY))
                          .toList();
                      final cropCorners = CardCornerDetector.expandCornersOutward(
                        _corners,
                        CardScanningQuality.perspectiveCardPaddingPx,
                        imageWidth: _imageSize!.width,
                        imageHeight: _imageSize!.height,
                      );
                      final displayCropCorners = cropCorners
                          .map((o) => Offset(o.dx * scaleX, o.dy * scaleY))
                          .toList();

                      return Center(
                        child: SizedBox(
                          width: displayW,
                          height: displayH,
                          child: Stack(
                            key: _imageKey,
                            clipBehavior: Clip.none,
                            children: [
                              Image.memory(
                                _displayBytes!,
                                fit: BoxFit.fill,
                                width: displayW,
                                height: displayH,
                              ),
                              CustomPaint(
                                size: displayedSize,
                                painter: PerspectiveOverlayPainter(
                                  corners: displayCorners,
                                  cropCorners: displayCropCorners,
                                  color: themeColor,
                                  displayedSize: displayedSize,
                                  guideRect: _guideRect == null
                                      ? null
                                      : Rect.fromLTRB(
                                          _guideRect!.left * scaleX,
                                          _guideRect!.top * scaleY,
                                          _guideRect!.right * scaleX,
                                          _guideRect!.bottom * scaleY,
                                        ),
                                  showGuide: !_isOpenCvDetected,
                                ),
                              ),
                              ...List.generate(_corners.length, (index) {
                                final corner = _corners[index];
                                return Positioned(
                                  left: corner.dx * scaleX - 28,
                                  top: corner.dy * scaleY - 28,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onPanUpdate: (details) => _onPanUpdate(
                                      index,
                                      details,
                                      displayedSize,
                                    ),
                                    child: _CornerHandle(
                                      color: themeColor,
                                      label: const ['TL', 'TR', 'BR', 'BL']
                                          [index],
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    'Drag corners to the card edges. Dashed line = '
                    '${CardScanningQuality.perspectiveCardPaddingPx.toInt()}px crop margin.',
                    textAlign: TextAlign.center,
                    style: AppTextStyle.medium16(color: Colors.white70),
                  ),
                ),
              ],
            ),
    );
  }
}

class _CornerHandle extends StatelessWidget {
  final Color color;
  final String label;

  const _CornerHandle({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.35),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
            child: Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),

        ],
      ),
    );
  }
}

class PerspectiveOverlayPainter extends CustomPainter {
  final List<Offset> corners;
  final List<Offset> cropCorners;
  final Color color;
  final Size displayedSize;
  final Rect? guideRect;
  final bool showGuide;

  PerspectiveOverlayPainter({
    required this.corners,
    this.cropCorners = const [],
    required this.color,
    required this.displayedSize,
    this.guideRect,
    this.showGuide = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (showGuide) {
      final guidePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;

      final guide = guideRect ??
          CardCornerDetector.guideRectForImage(size.width, size.height);
      canvas.drawRect(guide, guidePaint);
    }

    if (corners.length != 4) return;

    const dashWidth = 5.0;
    const dashSpace = 5.0;

    void drawDashedPath(List<Offset> pts, Paint linePaint) {
      for (var i = 0; i < 4; i++) {
        final p1 = pts[i];
        final p2 = pts[(i + 1) % 4];
        final totalDist = (p2 - p1).distance;
        if (totalDist < 1) continue;
        final dir = (p2 - p1) / totalDist;
        var currentDist = 0.0;
        while (currentDist < totalDist) {
          canvas.drawLine(
            p1 + dir * currentDist,
            p1 + dir * math.min(currentDist + dashWidth, totalDist),
            linePaint,
          );
          currentDist += dashWidth + dashSpace;
        }
      }
    }

    if (cropCorners.length == 4) {
      final cropPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke;
      drawDashedPath(cropCorners, cropPaint);
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(corners[0].dx, corners[0].dy)
      ..lineTo(corners[1].dx, corners[1].dy)
      ..lineTo(corners[2].dx, corners[2].dy)
      ..lineTo(corners[3].dx, corners[3].dy)
      ..close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, paint);

    final centerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    void drawDashedLine(Offset p1, Offset p2) {
      final totalDist = (p2 - p1).distance;
      if (totalDist < 1) return;
      final dir = (p2 - p1) / totalDist;
      double currentDist = 0;
      while (currentDist < totalDist) {
        canvas.drawLine(
          p1 + dir * currentDist,
          p1 + dir * math.min(currentDist + dashWidth, totalDist),
          centerPaint,
        );
        currentDist += dashWidth + dashSpace;
      }
    }

    final topMid = Offset(
      (corners[0].dx + corners[1].dx) / 2,
      (corners[0].dy + corners[1].dy) / 2,
    );
    final bottomMid = Offset(
      (corners[3].dx + corners[2].dx) / 2,
      (corners[3].dy + corners[2].dy) / 2,
    );
    final leftMid = Offset(
      (corners[0].dx + corners[3].dx) / 2,
      (corners[0].dy + corners[3].dy) / 2,
    );
    final rightMid = Offset(
      (corners[1].dx + corners[2].dx) / 2,
      (corners[1].dy + corners[2].dy) / 2,
    );

    drawDashedLine(topMid, bottomMid);
    drawDashedLine(leftMid, rightMid);

    const markerLength = 32.0;
    final markerPaint = Paint()
      ..color = color
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 4; i++) {
      final c = corners[i];
      final prev = corners[(i + 3) % 4];
      final next = corners[(i + 1) % 4];

      final v1Dist = (prev - c).distance;
      final v2Dist = (next - c).distance;
      if (v1Dist < 1 || v2Dist < 1) continue;

      final v1 = (prev - c) / v1Dist * markerLength;
      final v2 = (next - c) / v2Dist * markerLength;

      canvas.drawLine(c, c + v1, markerPaint);
      canvas.drawLine(c, c + v2, markerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant PerspectiveOverlayPainter oldDelegate) =>
      oldDelegate.corners != corners ||
      oldDelegate.cropCorners != cropCorners ||
      oldDelegate.color != color ||
      oldDelegate.showGuide != showGuide ||
      oldDelegate.guideRect != guideRect;
}
