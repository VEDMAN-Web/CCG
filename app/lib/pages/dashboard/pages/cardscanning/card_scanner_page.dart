import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../apptheme/app_colors.dart';
import '../../../../controllers/dashboardcontrollers/card_scanner_controller.dart';
import '../../../../widgets/common_widgets.dart';
import 'card_scanning_quality.dart';
import 'handlers/card_auto_crop.dart';
import 'models/card_scan_result.dart';
import 'painters/card_guide_overlay_painter.dart';
import 'painters/object_detector_painter.dart';
import 'painters/spirit_level_bar.dart';

/// Live camera scanner with ML Kit detection and optional spirit level.
///
/// Tap capture — crops around the ML Kit card box (+ [CardScanningQuality.mlKitCropPaddingPx])
/// then OpenCV runs on the tighter ROI in the grading flow.
class CardScannerPage extends StatefulWidget {
  const CardScannerPage({super.key});

  @override
  State<CardScannerPage> createState() => _CardScannerPageState();
}

class _CardScannerPageState extends State<CardScannerPage> {
  late final CardScannerController _controller;
  bool _isPreparingCapture = false;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(CardScannerController(), permanent: false);
  }

  @override
  void dispose() {
    if (Get.isRegistered<CardScannerController>()) {
      Get.delete<CardScannerController>(force: true);
    }
    super.dispose();
  }

  Future<void> _handleCapture() async {
    HapticFeedback.mediumImpact();
    final capture = await _controller.captureImage();
    if (!mounted) return;
    if (capture == null) {
      showToast(message: 'Could not capture photo — try again');
      await _controller.resumeStream();
      return;
    }

    setState(() => _isPreparingCapture = true);
    try {
      // Crop/zoom around ML Kit box with fixed padding so OpenCV gets a tighter ROI.
      final cropped = await CardAutoCrop.fromCapture(
        imagePath: capture.file.path,
        detectedStreamRect: capture.detectedRect,
        streamSize: capture.streamSize,
        paddingPx: CardScanningQuality.mlKitCropPaddingPx,
        refineWithOpenCv: false,
      );

      Get.back(
        result:
            cropped ??
            CardScanResult(
              imagePath: capture.file.path,
              detectedStreamRect: capture.detectedRect,
              streamSize: capture.streamSize,
            ),
      );
    } finally {
      if (mounted) setState(() => _isPreparingCapture = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<CardScannerController>(
      builder: (controller) {
        final camera = controller.cameraController;
        if (camera == null || !camera.value.isInitialized) {
          return const Scaffold(
            backgroundColor: Colors.black,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // While capturing/processing, show only a clean loading view — no
        // camera preview, overlays, or empty card guides — for smooth UX.
        if (controller.isCapturing || _isPreparingCapture) {
          final message =
          _isPreparingCapture ? 'Preparing card…' : 'Processing…';
          return Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Colors.white),
                  const SizedBox(height: 16),
                  Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final previewAR = 1 / camera.value.aspectRatio;
        final frameColor =
        CardScannerController.levelColorFromScore(controller.levelScore);
        final canCapture = controller.canCapture;

        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: previewAR,
                  child: CameraPreview(camera),
                ),
              ),
              if (controller.detectedObject != null &&
                  controller.imageSize != null &&
                  controller.rotation != null)
                IgnorePointer(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: previewAR,
                      child: CustomPaint(
                        painter: ObjectDetectorPainter(
                          [controller.detectedObject!],
                          controller.imageSize!,
                          controller.rotation!,
                          camera.description.lensDirection,
                          levelColor: frameColor,
                        ),
                      ),
                    ),
                  ),
                ),
              if (!controller.isCapturing && controller.detectedObject != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: CardGuideOverlayPainter(
                        levelColor: Colors.transparent,
                      ),
                    ),
                  ),
                ),
              if (!controller.isCapturing && controller.showSpiritLevel) ...[
                Positioned(
                  top: MediaQuery.of(context).padding.top + 72,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: SpiritLevelBar(
                      axis: SpiritLevelAxis.horizontal,
                      tiltDegrees: controller.rollDeg,
                      levelScore: controller.rollScore,
                      isCentered: controller.isRollCentered,
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: SpiritLevelBar(
                      axis: SpiritLevelAxis.vertical,
                      tiltDegrees: controller.pitchDeg,
                      levelScore: controller.pitchScore,
                      isCentered: controller.isPitchCentered,
                    ),
                  ),
                ),
              ],
              if (!controller.isCapturing)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  left: 0,
                  right: 0,
                  child: Center(child: _buildStatusChip(controller)),
                ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 4,
                left: 8,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: const CircleBorder(),
                  child: IconButton(
                    onPressed: controller.isCapturing ? null : () => Get.back(),
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: SizedBox(
                      height: 64,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Center(
                            child: controller.isCapturing
                                ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                                : FloatingActionButton(
                              heroTag: 'card-scanner-capture',
                              onPressed: _handleCapture,
                              backgroundColor: canCapture
                                  ? Colors.white
                                  : Colors.grey.shade700,
                              child: Icon(
                                Icons.camera_alt,
                                color: canCapture
                                    ? Colors.black
                                    : Colors.white38,
                                size: 28,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 20,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: Material(
                                color: Colors.black.withValues(alpha: 0.45),
                                shape: const CircleBorder(),
                                child: IconButton(
                                  onPressed: controller.toggleSpiritLevel,
                                  icon: Icon(
                                    Icons.straighten,
                                    color: controller.showSpiritLevel
                                        ? Colors.white
                                        : Colors.white38,
                                  ),
                                  tooltip: 'Toggle level guides',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(CardScannerController controller) {
    if (controller.isCapturing) return const SizedBox.shrink();

    String text;
    Color bg;
    IconData icon;

    final levelColor =
    CardScannerController.levelColorFromScore(controller.levelScore);

    if (controller.detectedObject != null && controller.canCapture) {
      text = 'CARD READY — TAP CAPTURE';
      bg = AppColors.primaryPurple.withValues(alpha: 0.85);
      icon = Icons.check_circle_outline;
    } else if (controller.detectedObject != null &&
        !controller.isBubbleCentered) {
      text = 'CENTER LEVEL BUBBLE';
      bg = levelColor.withValues(alpha: 0.9);
      icon = Icons.adjust;
    } else if (controller.detectedObject != null &&
        controller.levelScore > 0.5) {
      text = 'HOLD PHONE FLATTER';
      bg = Colors.red.withValues(alpha: 0.85);
      icon = Icons.warning_amber_rounded;
    } else if (controller.detectedObject != null) {
      text = 'ALIGN TO GREEN';
      bg = levelColor.withValues(alpha: 0.9);
      icon = Icons.tune;
    } else if (controller.isBubbleCentered) {
      text = 'ALIGN CARD IN FRAME';
      bg = Colors.black.withValues(alpha: 0.55);
      icon = Icons.crop_free;
    } else {
      text = 'CENTER LEVEL BUBBLE';
      bg = levelColor.withValues(alpha: 0.75);
      icon = Icons.adjust;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
