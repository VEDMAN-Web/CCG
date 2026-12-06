import 'dart:io';
import 'dart:async';
import 'dart:math';

import 'package:card_centering/controllers/dashboardcontrollers/collection_controller.dart';
import 'package:card_centering/controllers/dashboardcontrollers/home_controller.dart';
import 'package:card_centering/pages/dashboard/pages/drawerscreen/preview_manual_grading_page.dart'
    hide DiagonalGridPainter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:card_centering/utils/haptic_feedback_util.dart';

// import 'package:image_picker/image_picker.dart'; // Removed unused import
import 'package:photo_view/photo_view.dart';

import '../../../../apptheme/app_assets.dart';
import '../../../../apptheme/app_colors.dart';
import '../../../../apptheme/app_constants.dart';
import '../../../../apptheme/app_strings.dart';
import '../../../../apptheme/app_textstyle.dart';
import '../../../../controllers/dashboardcontrollers/dashboard_controller.dart';
import '../../../../controllers/dashboardcontrollers/manual_grade_controller.dart';
import '../../../../widgets/common_appbar.dart';
import '../../../../widgets/common_widgets.dart';
import '../cardscanning/handlers/card_auto_crop.dart';
import '../cardscanning/models/card_scan_result.dart';
import '../cardscanning/perspective_correction_page.dart';
import '../grade_calculate.dart';
import '../manual_grading.dart';

class FullManualGradingPage extends StatefulWidget {
  const FullManualGradingPage({
    super.key,
    required this.selectedImage,
    required this.onSave,
    required this.isFront,
    // Add initial values for editing
    this.initialLeft,
    this.initialRight,
    this.initialTop,
    this.initialBottom,
    this.initialOuterLeft,
    this.initialOuterRight,
    this.initialOuterTop,
    this.initialOuterBottom,
    this.isFromAutoFailed = false,
    this.isUpdate = false,
    this.sourceImage,
    this.perspectiveCorners,
    this.scanCapture,
  });

  final File selectedImage;
  final Function onSave;
  final bool isFront;
  final bool isUpdate;
  final bool isFromAutoFailed;

  /// Original camera photo (before perspective warp) for corner re-adjustment.
  final File? sourceImage;
  final List<Offset>? perspectiveCorners;
  final CardScanResult? scanCapture;

  // Initial values for editing (optional)
  final double? initialLeft;
  final double? initialRight;
  final double? initialTop;
  final double? initialBottom;
  final double? initialOuterLeft;
  final double? initialOuterRight;
  final double? initialOuterTop;
  final double? initialOuterBottom;

  @override
  State<FullManualGradingPage> createState() => _FullManualGradingPageState();
}

class _FullManualGradingPageState extends State<FullManualGradingPage> {
  late final GlobalKey iconKey;
  double arrowSize = 35.0;

  // Local variables for alignment adjustments
  late double left, right, top, bottom;
  late double outerLeft, outerRight, outerTop, outerBottom;
  late double gap; // Local gap variable
  late double minValue, maxValue; // Local min/max values

  // Image dimensions
  double? imageWidth;
  double? imageHeight;

  // Container dimensions (calculated based on image)
  double? containerWidth;
  double? containerHeight;

  // True while the OpenCV auto-scan action is running so the popup menu can
  // show a spinner / disable while detection is in flight.
  bool _isAutoScanning = false;
  bool _isAdjustingCorners = false;

  late File _currentImage;
  List<Offset>? _perspectiveCorners;

  // Get controller reference
  late ManualGradeController manualGradeController;

  @override
  void initState() {
    super.initState();
    _currentImage = widget.selectedImage;
    _perspectiveCorners = widget.perspectiveCorners;

    // Initialize controller with proper error handling
    try {
      manualGradeController = Get.find<ManualGradeController>();
    } catch (e) {
      // If controller is not found, create a new instance
      manualGradeController = Get.put(ManualGradeController());
    }

    // Initialize local values
    gap = manualGradeController.gap;
    minValue = manualGradeController.minValue;
    maxValue = manualGradeController.maxValue;

    // Initialize local variables with either initial values or controller defaults
    if (widget.isFront) {
      left = widget.initialLeft ?? manualGradeController.left;
      right = widget.initialRight ?? manualGradeController.right;
      top = widget.initialTop ?? manualGradeController.top;
      bottom = widget.initialBottom ?? manualGradeController.bottom;
      outerLeft = widget.initialOuterLeft ?? manualGradeController.outerLeft;
      outerRight = widget.initialOuterRight ?? manualGradeController.outerRight;
      outerTop = widget.initialOuterTop ?? manualGradeController.outerTop;
      outerBottom =
          widget.initialOuterBottom ?? manualGradeController.outerBottom;
    } else {
      left = widget.initialLeft ?? manualGradeController.leftBack;
      right = widget.initialRight ?? manualGradeController.rightBack;
      top = widget.initialTop ?? manualGradeController.topBack;
      bottom = widget.initialBottom ?? manualGradeController.bottomBack;
      outerLeft =
          widget.initialOuterLeft ?? manualGradeController.outerLeftBack;
      outerRight =
          widget.initialOuterRight ?? manualGradeController.outerRightBack;
      outerTop = widget.initialOuterTop ?? manualGradeController.outerTopBack;
      outerBottom =
          widget.initialOuterBottom ?? manualGradeController.outerBottomBack;
    }

    // Get image dimensions after widget is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getImageDimensions();
    });

    iconKey = GlobalKey(
      debugLabel:
          'full_screen_manual_grading_icon_key_${Random().nextInt(1000000)}',
    );
  }

  @override
  void dispose() {
    // Clean up any resources
    super.dispose();
  }

  // Local adjustment methods
  void adjustInnerBorder(String direction, double delta) {
    // Store previous values to check if they actually changed
    String previousHorizontal = _calculateHorizontalCenteringValue();
    String previousVertical = _calculateVerticalCenteringValue();

    setState(() {
      // Store old border values
      double oldLeft = left;
      double oldRight = right;
      double oldTop = top;
      double oldBottom = bottom;

      switch (direction) {
        case "left":
          left = (left + delta).clamp(minValue, maxValue);
          if (outerLeft + gap > left) {
            outerLeft = left - gap;
          }
          // Auto-adjust top/bottom arrows if they were at the edge
          _autoAdjustHorizontalArrows(oldLeft, left);
          break;
        case "right":
          right = (right - delta).clamp(minValue, maxValue);
          if (outerRight + gap > right) {
            outerRight = right - gap;
          }
          // Auto-adjust top/bottom arrows if they were at the edge
          _autoAdjustHorizontalArrows(oldRight, right, isRightBorder: true);
          break;
        case "top":
          top = (top + delta).clamp(minValue, maxValue);
          if (outerTop + gap > top) {
            outerTop = top - gap;
          }
          // Auto-adjust left/right arrows if they were at the edge
          _autoAdjustVerticalArrows(oldTop, top);
          break;
        case "bottom":
          bottom = (bottom - delta).clamp(minValue, maxValue);
          if (outerBottom + gap > bottom) {
            outerBottom = bottom - gap;
          }
          // Auto-adjust left/right arrows if they were at the edge
          _autoAdjustVerticalArrows(oldBottom, bottom, isBottomBorder: true);
          break;
      }
    });

    // Check if values actually changed and trigger vibration
    String newHorizontal = _calculateHorizontalCenteringValue();
    String newVertical = _calculateVerticalCenteringValue();

    if (previousHorizontal != newHorizontal ||
        previousVertical != newVertical) {
      HapticFeedbackUtil.triggerSubtle();
    }
  }

  // Auto-adjust horizontal arrows (top/bottom) when left/right borders change
  void _autoAdjustHorizontalArrows(
    double oldBorder,
    double newBorder, {
    bool isRightBorder = false,
  }) {
    final currentContainerWidth =
        containerWidth ?? MediaQuery.of(context).size.width * 0.95;

    // Calculate new constraints
    final innerHorizontalMin = left - currentContainerWidth / 2 + 50;
    final innerHorizontalMax =
        currentContainerWidth - right - currentContainerWidth / 2 + 50;

    // Adjust top arrow if needed
    if (topInnerArrowOffsetX < innerHorizontalMin) {
      topInnerArrowOffsetX = innerHorizontalMin;
    } else if (topInnerArrowOffsetX > innerHorizontalMax) {
      topInnerArrowOffsetX = innerHorizontalMax;
    }

    // Adjust bottom arrow if needed
    if (bottomInnerArrowOffsetX < innerHorizontalMin) {
      bottomInnerArrowOffsetX = innerHorizontalMin;
    } else if (bottomInnerArrowOffsetX > innerHorizontalMax) {
      bottomInnerArrowOffsetX = innerHorizontalMax;
    }
  }

  // Auto-adjust vertical arrows (left/right) when top/bottom borders change
  void _autoAdjustVerticalArrows(
    double oldBorder,
    double newBorder, {
    bool isBottomBorder = false,
  }) {
    final currentContainerHeight =
        containerHeight ?? MediaQuery.of(context).size.height * 0.7;

    // Calculate new constraints
    final innerVerticalMin = top - currentContainerHeight / 2 + 50;
    final innerVerticalMax =
        currentContainerHeight - bottom - currentContainerHeight / 2 + 50;

    // Adjust left arrow if needed
    if (leftInnerArrowOffsetY < innerVerticalMin) {
      leftInnerArrowOffsetY = innerVerticalMin;
    } else if (leftInnerArrowOffsetY > innerVerticalMax) {
      leftInnerArrowOffsetY = innerVerticalMax;
    }

    // Adjust right arrow if needed
    if (rightInnerArrowOffsetY < innerVerticalMin) {
      rightInnerArrowOffsetY = innerVerticalMin;
    } else if (rightInnerArrowOffsetY > innerVerticalMax) {
      rightInnerArrowOffsetY = innerVerticalMax;
    }
  }

  // Auto-adjust outer horizontal arrows (top/bottom) when outer left/right borders change
  void _autoAdjustOuterHorizontalArrows(
    double oldBorder,
    double newBorder, {
    bool isRightBorder = false,
  }) {
    final currentContainerWidth =
        containerWidth ?? MediaQuery.of(context).size.width * 0.95;

    // Calculate new constraints
    final outerHorizontalMin = outerLeft - currentContainerWidth / 2 - 50;
    final outerHorizontalMax =
        currentContainerWidth - outerRight - currentContainerWidth / 2 - 50;

    // Adjust top outer arrow if needed
    if (topArrowOffsetX < outerHorizontalMin) {
      topArrowOffsetX = outerHorizontalMin;
    } else if (topArrowOffsetX > outerHorizontalMax) {
      topArrowOffsetX = outerHorizontalMax;
    }

    // Adjust bottom outer arrow if needed
    if (bottomArrowOffsetX < outerHorizontalMin) {
      bottomArrowOffsetX = outerHorizontalMin;
    } else if (bottomArrowOffsetX > outerHorizontalMax) {
      bottomArrowOffsetX = outerHorizontalMax;
    }
  }

  // Auto-adjust outer vertical arrows (left/right) when outer top/bottom borders change
  void _autoAdjustOuterVerticalArrows(
    double oldBorder,
    double newBorder, {
    bool isBottomBorder = false,
  }) {
    final currentContainerHeight =
        containerHeight ?? MediaQuery.of(context).size.height * 0.7;

    // Calculate new constraints
    final outerVerticalMin = outerTop - currentContainerHeight / 2 - 50;
    final outerVerticalMax =
        currentContainerHeight - outerBottom - currentContainerHeight / 2 - 50;

    // Adjust left outer arrow if needed
    if (leftArrowOffsetY < outerVerticalMin) {
      leftArrowOffsetY = outerVerticalMin;
    } else if (leftArrowOffsetY > outerVerticalMax) {
      leftArrowOffsetY = outerVerticalMax;
    }

    // Adjust right outer arrow if needed
    if (rightArrowOffsetY < outerVerticalMin) {
      rightArrowOffsetY = outerVerticalMin;
    } else if (rightArrowOffsetY > outerVerticalMax) {
      rightArrowOffsetY = outerVerticalMax;
    }
  }

  void adjustOuterBorder(String direction, double delta) {
    // Store previous values to check if they actually changed
    String previousHorizontal = _calculateHorizontalCenteringValue();
    String previousVertical = _calculateVerticalCenteringValue();

    setState(() {
      // Store old border and inner values
      double oldLeft = left;
      double oldRight = right;
      double oldTop = top;
      double oldBottom = bottom;
      double oldOuterLeft = outerLeft;
      double oldOuterRight = outerRight;
      double oldOuterTop = outerTop;
      double oldOuterBottom = outerBottom;

      switch (direction) {
        case "left":
          outerLeft = (outerLeft + delta).clamp(minValue, maxValue);
          if (outerLeft + gap > left) {
            left = outerLeft + gap;
          }
          // If inner border changed, auto-adjust inner horizontal arrows
          if (left != oldLeft) {
            _autoAdjustHorizontalArrows(oldLeft, left);
          }
          // Auto-adjust outer horizontal arrows for outer border change
          _autoAdjustOuterHorizontalArrows(oldOuterLeft, outerLeft);
          break;
        case "right":
          outerRight = (outerRight - delta).clamp(minValue, maxValue);
          if (outerRight + gap > right) {
            right = outerRight + gap;
          }
          // If inner border changed, auto-adjust inner horizontal arrows
          if (right != oldRight) {
            _autoAdjustHorizontalArrows(oldRight, right, isRightBorder: true);
          }
          // Auto-adjust outer horizontal arrows for outer border change
          _autoAdjustOuterHorizontalArrows(
            oldOuterRight,
            outerRight,
            isRightBorder: true,
          );
          break;
        case "top":
          outerTop = (outerTop + delta).clamp(minValue, maxValue);
          if (outerTop + gap > top) {
            top = outerTop + gap;
          }
          // If inner border changed, auto-adjust inner vertical arrows
          if (top != oldTop) {
            _autoAdjustVerticalArrows(oldTop, top);
          }
          // Auto-adjust outer vertical arrows for outer border change
          _autoAdjustOuterVerticalArrows(oldOuterTop, outerTop);
          break;
        case "bottom":
          outerBottom = (outerBottom - delta).clamp(minValue, maxValue);
          if (outerBottom + gap > bottom) {
            bottom = outerBottom + gap;
          }
          // If inner border changed, auto-adjust inner vertical arrows
          if (bottom != oldBottom) {
            _autoAdjustVerticalArrows(oldBottom, bottom, isBottomBorder: true);
          }
          // Auto-adjust outer vertical arrows for outer border change
          _autoAdjustOuterVerticalArrows(
            oldOuterBottom,
            outerBottom,
            isBottomBorder: true,
          );
          break;
      }
    });

    // Check if values actually changed and trigger vibration
    String newHorizontal = _calculateHorizontalCenteringValue();
    String newVertical = _calculateVerticalCenteringValue();

    if (previousHorizontal != newHorizontal ||
        previousVertical != newVertical) {
      HapticFeedbackUtil.triggerSubtle();
    }
  }

  // === Action handlers wired up to the AppBar popup menu ===

  /// Reset the inner + outer borders to the values that were active when this
  /// page first opened (the initial card-rect derived ones from the scanner,
  /// or the controller defaults when no rect was supplied).
  void _handleReset() {
    setState(() {
      if (widget.isFront) {
        left = widget.initialLeft ?? manualGradeController.left;
        right = widget.initialRight ?? manualGradeController.right;
        top = widget.initialTop ?? manualGradeController.top;
        bottom = widget.initialBottom ?? manualGradeController.bottom;
        outerLeft = widget.initialOuterLeft ?? manualGradeController.outerLeft;
        outerRight =
            widget.initialOuterRight ?? manualGradeController.outerRight;
        outerTop = widget.initialOuterTop ?? manualGradeController.outerTop;
        outerBottom =
            widget.initialOuterBottom ?? manualGradeController.outerBottom;
      } else {
        left = widget.initialLeft ?? manualGradeController.leftBack;
        right = widget.initialRight ?? manualGradeController.rightBack;
        top = widget.initialTop ?? manualGradeController.topBack;
        bottom = widget.initialBottom ?? manualGradeController.bottomBack;
        outerLeft =
            widget.initialOuterLeft ?? manualGradeController.outerLeftBack;
        outerRight =
            widget.initialOuterRight ?? manualGradeController.outerRightBack;
        outerTop = widget.initialOuterTop ?? manualGradeController.outerTopBack;
        outerBottom =
            widget.initialOuterBottom ?? manualGradeController.outerBottomBack;
      }
    });
    showToast(message: 'Borders reset');
  }

  /// Re-run OpenCV corner detection on the already cropped image and snap the
  /// inner/outer borders to the refined card edges. Pixel-space rects from
  /// the detector are projected straight into the container coordinate space
  /// because the image fills the container (see [calculateInitialBorderValuesFromCardRect]).
  Future<void> _handleOpenCvAutoScan() async {
    if (_isAutoScanning) return;
    if (imageWidth == null ||
        imageHeight == null ||
        containerWidth == null ||
        containerHeight == null) {
      showToast(message: 'Still loading the photo — try again in a sec');
      return;
    }
    setState(() => _isAutoScanning = true);

    final detection = await CardAutoCrop.detectGuidesOnImage(_currentImage);

    if (!mounted) return;
    if (detection == null) {
      setState(() => _isAutoScanning = false);
      showToast(message: 'Card not detected — please retake the image');
      return;
    }

    final imageSize = Size(imageWidth!, imageHeight!);
    final containerSize = Size(containerWidth!, containerHeight!);
    final insets = ManualGradeController.containerInsetsFromImageRects(
      inner: detection.innerRect,
      outer: detection.outerRect,
      imagePixelSize: imageSize,
      containerSize: containerSize,
    );

    setState(() {
      _isAutoScanning = false;
      left = insets['left']!;
      right = insets['right']!;
      top = insets['top']!;
      bottom = insets['bottom']!;
      outerLeft = insets['outerLeft']!;
      outerRight = insets['outerRight']!;
      outerTop = insets['outerTop']!;
      outerBottom = insets['outerBottom']!;
    });
    showToast(message: 'Borders snapped to detected card edges');
  }

  /// Re-open perspective correction on the source photo with saved corners.
  Future<void> _handleAdjustCardCorners() async {
    final source = widget.sourceImage;
    if (source == null || _isAdjustingCorners) return;

    setState(() => _isAdjustingCorners = true);
    final capture = widget.scanCapture;

    final warpedFile = await Get.to<File?>(
      () => PerspectiveCorrectionPage(
        imageFile: source,
        initialCorners: _perspectiveCorners,
        cardOuterRect: capture?.cardOuterRect,
        hintImageSize: capture?.imageSize,
        detectedStreamRect: capture?.detectedStreamRect,
        streamSize: capture?.streamSize,
        isFront: widget.isFront,
      ),
      transition: Transition.fadeIn,
    );

    if (!mounted) return;
    setState(() => _isAdjustingCorners = false);

    if (warpedFile == null) return;

    final borders = await manualGradeController.calculateInitialBorderValues(
      warpedFile,
    );
    if (!mounted) return;

    setState(() {
      _currentImage = warpedFile;
      left = borders['initialLeft']!;
      right = borders['initialRight']!;
      top = borders['initialTop']!;
      bottom = borders['initialBottom']!;
      outerLeft = borders['initialOuterLeft']!;
      outerRight = borders['initialOuterRight']!;
      outerTop = borders['initialOuterTop']!;
      outerBottom = borders['initialOuterBottom']!;
    });
    _getImageDimensions();
    showToast(message: 'Card corners updated');
  }

  // Save method to update controller and return
  void saveAlignment() async {
    // Use container dimensions for ratio calculation since borders are positioned relative to container
    final saveContainerWidth =
        containerWidth ?? MediaQuery.of(context).size.width * 0.95;
    final saveContainerHeight =
        containerHeight ?? MediaQuery.of(context).size.height * 0.7;

    if (widget.isFront) {
      // Update front values in controller
      manualGradeController.left = left;
      manualGradeController.right = right;
      manualGradeController.top = top;
      manualGradeController.bottom = bottom;
      manualGradeController.outerLeft = outerLeft;
      manualGradeController.outerRight = outerRight;
      manualGradeController.outerTop = outerTop;
      manualGradeController.outerBottom = outerBottom;

      // Calculate and store border ratios using container dimensions
      manualGradeController.calculateFrontBorderRatios(
        saveContainerWidth,
        saveContainerHeight,
      );

      // Debug: Print the ratios being calculated
      debugPrint('=== Full Screen Save (Front) ===');
      debugPrint('containerWidth: $saveContainerWidth');
      debugPrint('containerHeight: $saveContainerHeight');
      debugPrint('left: $left, right: $right, top: $top, bottom: $bottom');
      debugPrint(
        'outerLeft: $outerLeft, outerRight: $outerRight, outerTop: $outerTop, outerBottom: $outerBottom',
      );
      manualGradeController.printBorderRatios();

      // Calculate and update grading scores
      var result = manualGradeController.calculateGradingScore(
        innerLeft: left,
        innerRight: right,
        innerTop: top,
        innerBottom: bottom,
        outerLeft: outerLeft,
        outerRight: outerRight,
        outerTop: outerTop,
        outerBottom: outerBottom,
      );

      manualGradeController.horizontalCentering = result['horizontalCentering'];
      manualGradeController.verticalCentering = result['verticalCentering'];
      manualGradeController.grading = result['grading'];
      manualGradeController.realTimeFrontBorderChange();
      manualGradeController.centeringScore =
          manualGradeController.calculateFrontCentering();
      debugPrint("LR====${manualGradeController.horizontalCentering}");
      debugPrint("TR====${manualGradeController.verticalCentering}");
      manualGradeController.frontImage = _currentImage;
      manualGradeController.onFrontChange(true);
      manualGradeController.update();

      widget.onSave();
      if (widget.isUpdate) {
        Get.back();
      } else {
        Get.off(
          () => PreviewManualGradingPage(
            frontImage: manualGradeController.frontImage,
            backImage: manualGradeController.backImage,
          ),
        )?.then((_) async {
          await CollectionController.refreshIfRegistered();
        });
      }
      await manualGradeController.calculateCardGrad(widget.isFront);
    } else {
      // Update back values in controller
      manualGradeController.leftBack = left;
      manualGradeController.rightBack = right;
      manualGradeController.topBack = top;
      manualGradeController.bottomBack = bottom;
      manualGradeController.outerLeftBack = outerLeft;
      manualGradeController.outerRightBack = outerRight;
      manualGradeController.outerTopBack = outerTop;
      manualGradeController.outerBottomBack = outerBottom;

      // Calculate and store border ratios using container dimensions
      manualGradeController.calculateBackBorderRatios(
        saveContainerWidth,
        saveContainerHeight,
      );

      // Debug: Print the ratios being calculated
      debugPrint('=== Full Screen Save (Back) ===');
      debugPrint('containerWidth: $saveContainerWidth');
      debugPrint('containerHeight: $saveContainerHeight');
      debugPrint('left: $left, right: $right, top: $top, bottom: $bottom');
      debugPrint(
        'outerLeft: $outerLeft, outerRight: $outerRight, outerTop: $outerTop, outerBottom: $outerBottom',
      );
      manualGradeController.printBorderRatios();

      // Calculate and update grading scores
      var result = manualGradeController.calculateGradingScore(
        innerLeft: left,
        innerRight: right,
        innerTop: top,
        innerBottom: bottom,
        outerLeft: outerLeft,
        outerRight: outerRight,
        outerTop: outerTop,
        outerBottom: outerBottom,
      );

      manualGradeController.horizontalCenteringBack =
          result['horizontalCentering'];
      manualGradeController.verticalCenteringBack = result['verticalCentering'];
      manualGradeController.gradingBack = result['grading'];
      manualGradeController.realTimeBackBorderChange();
      manualGradeController.centeringScoreBack =
          manualGradeController.calculateBackCentering();

      // Only update back side — front image and front borders stay unchanged.
      manualGradeController.backImage = _currentImage;
      manualGradeController.onBackChange(true);
      manualGradeController.update();
      widget.onSave();

      Get.back();

      await manualGradeController.calculateCardGrad(widget.isFront);
      await CollectionController.refreshIfRegistered();

    }
  }

  Widget _overlayButton(String emoji, Color? iconColor, {EdgeInsets? padding}) {
    return Padding(
      padding: padding ?? EdgeInsets.zero,
      child: SvgPicture.asset(
        emoji,
        height: arrowSize,
        width: arrowSize,
        colorFilter: ColorFilter.mode(
          iconColor ?? Colors.transparent,
          BlendMode.color,
        ),
      ),
    );
  }

  double topInnerArrowOffsetX = 0.0;
  double topInnerArrowOffsetY = 0.0;
  double bottomInnerArrowOffsetX = 0.0;
  double leftInnerArrowOffsetY = 0.0;
  double rightInnerArrowOffsetY = 0.0;

  double topArrowOffsetX = 0.0;
  double bottomArrowOffsetX = 0.0;
  double leftArrowOffsetY = 0.0;
  double rightArrowOffsetY = 0.0;

  @override
  Widget build(BuildContext context) {
    // Calculate dynamic dragging limits based on container dimensions
    final currentContainerWidth =
        containerWidth ?? MediaQuery.of(context).size.width * 0.95;
    final currentContainerHeight =
        containerHeight ?? MediaQuery.of(context).size.height * 0.7;

    // Calculate horizontal drag limits (for top/bottom arrows moving left-right)
    // Arrow base offset is -50 or +50, so we calculate the range it can move
    final horizontalDragMin = -(currentContainerWidth / 2.12);
    final horizontalDragMax = (currentContainerWidth / 2.12);

    // Calculate vertical drag limits (for left/right arrows moving top-bottom)
    // Arrow base offset is -50 or +50, so we calculate the range it can move
    final verticalDragMin = -(currentContainerHeight / 2.12);
    final verticalDragMax = (currentContainerHeight / 2.12);

    // Calculate constraints for inner arrows to stay within inner rectangle
    // For top/bottom inner arrows (moving horizontally), constrain by left and right borders
    final innerHorizontalMin = left - currentContainerWidth / 2 + 50;
    final innerHorizontalMax =
        currentContainerWidth - right - currentContainerWidth / 2 + 50;

    // For left/right inner arrows (moving vertically), constrain by top and bottom borders
    final innerVerticalMin = top - currentContainerHeight / 2 + 50;
    final innerVerticalMax =
        currentContainerHeight - bottom - currentContainerHeight / 2 + 50;

    // Calculate constraints for outer arrows to stay within outer rectangle
    // For top/bottom outer arrows (moving horizontally), constrain by outer left and outer right borders
    final outerHorizontalMin = outerLeft - currentContainerWidth / 2 - 50;
    final outerHorizontalMax =
        currentContainerWidth - outerRight - currentContainerWidth / 2 - 50;

    // For left/right outer arrows (moving vertically), constrain by outer top and outer bottom borders
    final outerVerticalMin = outerTop - currentContainerHeight / 2 - 50;
    final outerVerticalMax =
        currentContainerHeight - outerBottom - currentContainerHeight / 2 - 50;

    return Scaffold(
      backgroundColor:
          isDarkMode() ? AppColors.black121212 : AppColors.whiteColor,
      appBar: commonAppbar(
        leadingTap:
            widget.isFromAutoFailed
                ? () {
                  Get.find<HomeController>().isApiCompleted.value = true;
                  Get.find<DashboardController>().setScanStatus(false);
                  showToast(message: "Grading cancelled");
                }
                : null,
        title: preview.tr,
        action: [
          if (widget.sourceImage != null) ...[
            _buildActionIcon(
              icon: Icons.crop_free,
              tooltip: 'Adjust card corners',
              onPressed: _handleAdjustCardCorners,
              showSpinner: _isAdjustingCorners,
            ),
            SizedBox(width: 8.w),
          ],
          _buildActionIcon(
            icon: Icons.restart_alt,
            tooltip: 'Reset borders',
            onPressed: _handleReset,
          ),
          SizedBox(width: 8.w),
          _buildActionIcon(
            icon: Icons.document_scanner_outlined,
            tooltip: 'OpenCV auto scan',
            onPressed: _handleOpenCvAutoScan,
            showSpinner: _isAutoScanning,
          ),
          SizedBox(width: 8.w),
          IconButton(
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            key: iconKey,
            icon: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    isDarkMode()
                        ? AppColors.black1E1E1E
                        : AppColors.whiteFAFAFA,
                border: Border.all(
                  color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                ),
              ),
              height: 45.h,
              width: 45.w,
              child: Icon(
                Icons.done_outlined,
                color:
                    isDarkMode()
                        ? AppColors.whiteColor
                        : AppColors.primaryPurple,
              ),
            ),
            onPressed: saveAlignment,
          ),
          SizedBox(width: 15.w),
        ],
      ),
      body: SafeArea(
        bottom: true,
        child: Column(
          children: [
            // Centering Values Display - Improved UI

            // Image and Controls
            Expanded(
              child: Center(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: 20.h),

                    Center(
                      child: Container(
                        height:
                            containerHeight ??
                            MediaQuery.of(context).size.height * 0.7,
                        width:
                            containerWidth ??
                            MediaQuery.of(context).size.width * 0.95,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12.r),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  isDarkMode()
                                      ? Colors.black.withValues(alpha: 0.3)
                                      : Colors.grey.withValues(alpha: 0.2),
                              blurRadius: 15,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12.r),
                          child: PhotoView.customChild(
                            minScale: PhotoViewComputedScale.contained,
                            maxScale: PhotoViewComputedScale.covered * 2.0,
                            initialScale: PhotoViewComputedScale.contained,
                            enableRotation: false,
                            tightMode: true,
                            backgroundDecoration: BoxDecoration(
                              color:
                                  isDarkMode()
                                      ? AppColors.black121212
                                      : AppColors.whiteColor,
                            ),
                            // childSize: Size(
                            //   imageWidth ?? MediaQuery.of(context).size.width * 0.95,
                            //   imageHeight ?? MediaQuery.of(context).size.height * 0.7,
                            // ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  height:
                                      containerHeight ??
                                      MediaQuery.of(context).size.height * 0.7,
                                  width:
                                      containerWidth ??
                                      MediaQuery.of(context).size.width * 0.95,
                                  color: Colors.transparent,
                                  child: Stack(
                                    children: [
                                      Image.file(
                                        height:
                                            containerHeight ??
                                            MediaQuery.of(context).size.height *
                                                0.7,
                                        width:
                                            containerWidth ??
                                            MediaQuery.of(context).size.width *
                                                0.95,
                                        _currentImage,
                                        fit: BoxFit.contain,
                                      ),
                                      // Diagonal Grid (outside boundary)
                                      CustomPaint(
                                        painter: DiagonalGridPainter(
                                          outerLeft: outerLeft,
                                          outerRight: outerRight,
                                          outerTop: outerTop,
                                          outerBottom: outerBottom,
                                          innerLeft: left,
                                          innerRight: right,
                                          innerTop: top,
                                          innerBottom: bottom,
                                        ),
                                        size: Size(
                                          containerWidth ??
                                              MediaQuery.of(
                                                    context,
                                                  ).size.width *
                                                  0.95,
                                          containerHeight ??
                                              MediaQuery.of(
                                                    context,
                                                  ).size.height *
                                                  0.7,
                                        ),
                                      ),
                                      // Crosshatching for inner selected area
                                      CustomPaint(
                                        painter: InnerCrosshatchPainter(
                                          innerLeft: left,
                                          innerRight: right,
                                          innerTop: top,
                                          innerBottom: bottom,
                                        ),
                                        size: Size(
                                          containerWidth ??
                                              MediaQuery.of(
                                                    context,
                                                  ).size.width *
                                                  0.95,
                                          containerHeight ??
                                              MediaQuery.of(
                                                    context,
                                                  ).size.height *
                                                  0.7,
                                        ),
                                      ),
                                      Positioned(
                                        left: left,
                                        right: right,
                                        top: top,
                                        bottom: bottom,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            // borderRadius: BorderRadius.circular(12.r),
                                            border: Border.all(
                                              color: AppColors.primaryPurple,
                                              width: 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        left: outerLeft,
                                        right: outerRight,
                                        top: outerTop,
                                        bottom: outerBottom,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              12.r,
                                            ),
                                            border: Border.all(
                                              color: AppColors.primaryPurple,
                                              width: 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                //Inner arrow
                                Positioned(
                                  top: top,
                                  child: Transform.translate(
                                    key: const ValueKey('transform_top_inner'),
                                    offset: Offset(
                                      -50 + topInnerArrowOffsetX,
                                      0,
                                    ),
                                    // offset: Offset(-50, 0),
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onPanUpdate: (details) {
                                        if (details.delta.dy.abs() >
                                            details.delta.dx.abs()) {
                                          // Vertical movement is dominant
                                          adjustInnerBorder(
                                            "top",
                                            details.delta.dy,
                                          );
                                        } else {
                                          // Horizontal movement is dominant
                                          setState(() {
                                            // Calculate new offset
                                            double newOffsetX =
                                                topInnerArrowOffsetX +
                                                details.delta.dx;

                                            // Constrain within inner rectangle (between left and right borders)
                                            double clampedOffsetX = newOffsetX
                                                .clamp(
                                                  innerHorizontalMin,
                                                  innerHorizontalMax,
                                                );

                                            topInnerArrowOffsetX =
                                                clampedOffsetX;

                                            print(
                                              'Top Inner Arrow - Position: ${-50 + topInnerArrowOffsetX}, Offset: $topInnerArrowOffsetX',
                                            );
                                          });
                                        }
                                      },

                                      child: _overlayButton(
                                        AppAssets.icManualArrowTop,
                                        Colors.green,
                                        padding: EdgeInsets.only(
                                          left: 60.w,
                                          right: 60.w,
                                          bottom: 60.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: bottom,
                                  child: Transform.translate(
                                    key: const ValueKey(
                                      'transform_bottom_inner',
                                    ),
                                    // offset: const Offset(-50, 0),
                                    offset: Offset(
                                      -50 + bottomInnerArrowOffsetX,
                                      0,
                                    ),
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onPanUpdate: (details) {
                                        if (details.delta.dy.abs() >
                                            details.delta.dx.abs()) {
                                          // Vertical movement is dominant
                                          adjustInnerBorder(
                                            "bottom",
                                            details.delta.dy,
                                          );
                                        } else {
                                          // Horizontal movement is dominant
                                          setState(() {
                                            // Calculate new offset
                                            double newOffsetX =
                                                bottomInnerArrowOffsetX +
                                                details.delta.dx;

                                            // Constrain within inner rectangle (between left and right borders)
                                            double clampedOffsetX = newOffsetX
                                                .clamp(
                                                  innerHorizontalMin,
                                                  innerHorizontalMax,
                                                );

                                            bottomInnerArrowOffsetX =
                                                clampedOffsetX;

                                            print(
                                              'Bottom Inner Arrow - Position: ${-50 + bottomInnerArrowOffsetX}, Offset: $bottomInnerArrowOffsetX',
                                            );
                                          });
                                        }
                                      },
                                      child: _overlayButton(
                                        AppAssets.icManualArrowDown,
                                        Colors.green,
                                        padding: EdgeInsets.only(
                                          left: 60.w,
                                          right: 60.w,
                                          top: 60.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: left,
                                  child: Transform.translate(
                                    key: const ValueKey('transform_left_inner'),
                                    // offset: const Offset(0, -50),
                                    offset: Offset(
                                      0,
                                      -50 + leftInnerArrowOffsetY,
                                    ),
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onPanUpdate: (details) {
                                        if (details.delta.dy.abs() >
                                            details.delta.dx.abs()) {
                                          // Vertical movement is dominant
                                          setState(() {
                                            // Calculate new offset
                                            double newOffsetY =
                                                leftInnerArrowOffsetY +
                                                details.delta.dy;

                                            // Constrain within inner rectangle (between top and bottom borders)
                                            double clampedOffsetY = newOffsetY
                                                .clamp(
                                                  innerVerticalMin,
                                                  innerVerticalMax,
                                                );

                                            leftInnerArrowOffsetY =
                                                clampedOffsetY;

                                            print(
                                              'Left Inner Arrow - Position: ${-50 + leftInnerArrowOffsetY}, Offset: $leftInnerArrowOffsetY',
                                            );
                                          });
                                        } else {
                                          // Horizontal movement is dominant
                                          adjustInnerBorder(
                                            "left",
                                            details.delta.dx,
                                          );
                                        }
                                      },
                                      child: _overlayButton(
                                        AppAssets.icManualArrowLeft,
                                        Colors.green,
                                        padding: EdgeInsets.only(
                                          right: 60.w,
                                          top: 60.h,
                                          bottom: 60.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: right,
                                  child: Transform.translate(
                                    key: const ValueKey(
                                      'transform_right_inner',
                                    ),
                                    // offset: const Offset(0, -50),
                                    offset: Offset(
                                      0,
                                      -50 + rightInnerArrowOffsetY,
                                    ),
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,

                                      onPanUpdate: (details) {
                                        if (details.delta.dy.abs() >
                                            details.delta.dx.abs()) {
                                          // Vertical movement is dominant
                                          setState(() {
                                            // Calculate new offset
                                            double newOffsetY =
                                                rightInnerArrowOffsetY +
                                                details.delta.dy;

                                            // Constrain within inner rectangle (between top and bottom borders)
                                            double clampedOffsetY = newOffsetY
                                                .clamp(
                                                  innerVerticalMin,
                                                  innerVerticalMax,
                                                );

                                            rightInnerArrowOffsetY =
                                                clampedOffsetY;

                                            print(
                                              'Right Inner Arrow - Position: ${-50 + rightInnerArrowOffsetY}, Offset: $rightInnerArrowOffsetY',
                                            );
                                          });
                                        } else {
                                          // Horizontal movement is dominant
                                          adjustInnerBorder(
                                            "right",
                                            details.delta.dx,
                                          );
                                        }
                                      },
                                      child: _overlayButton(
                                        AppAssets.icManualArrowRight,
                                        Colors.green,
                                        padding: EdgeInsets.only(
                                          left: 60.w,
                                          top: 60.h,
                                          bottom: 60.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Outer Arrows
                                Positioned(
                                  top: outerTop - gap,
                                  child: Transform.translate(
                                    offset: Offset(50 + topArrowOffsetX, 0),
                                    // offset: Offset(50, 0),
                                    child: GestureDetector(
                                      onPanUpdate: (details) {
                                        if (details.delta.dy.abs() >
                                            details.delta.dx.abs()) {
                                          // Vertical movement is dominant
                                          adjustOuterBorder(
                                            "top",
                                            details.delta.dy,
                                          );
                                        } else {
                                          // Horizontal movement is dominant
                                          setState(() {
                                            // Calculate new offset
                                            double newOffsetX =
                                                topArrowOffsetX +
                                                details.delta.dx;

                                            // Constrain within outer rectangle (between outer left and outer right borders)
                                            double clampedOffsetX = newOffsetX
                                                .clamp(
                                                  outerHorizontalMin,
                                                  outerHorizontalMax,
                                                );

                                            topArrowOffsetX = clampedOffsetX;

                                            print(
                                              'Outer Top Arrow - Position: ${50 + topArrowOffsetX}, Offset: $topArrowOffsetX',
                                            );
                                          });
                                        }
                                      },

                                      child: _overlayButton(
                                        AppAssets.icManualArrowTop,
                                        Colors.transparent,
                                        padding: EdgeInsets.only(
                                          left: 60.w,
                                          right: 60.w,
                                          bottom: 60.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: outerBottom - gap,
                                  child: Transform.translate(
                                    // offset: const Offset(50, 0),
                                    offset: Offset(50 + bottomArrowOffsetX, 0),
                                    child: GestureDetector(
                                      onPanUpdate: (details) {
                                        if (details.delta.dy.abs() >
                                            details.delta.dx.abs()) {
                                          // Vertical movement is dominant
                                          adjustOuterBorder(
                                            "bottom",
                                            details.delta.dy,
                                          );
                                        } else {
                                          // Horizontal movement is dominant
                                          setState(() {
                                            // Calculate new offset
                                            double newOffsetX =
                                                bottomArrowOffsetX +
                                                details.delta.dx;

                                            // Constrain within outer rectangle (between outer left and outer right borders)
                                            double clampedOffsetX = newOffsetX
                                                .clamp(
                                                  outerHorizontalMin,
                                                  outerHorizontalMax,
                                                );

                                            bottomArrowOffsetX = clampedOffsetX;

                                            print(
                                              'Outer Bottom Arrow - Position: ${50 + bottomArrowOffsetX}, Offset: $bottomArrowOffsetX',
                                            );
                                          });
                                        }
                                      },
                                      child: _overlayButton(
                                        AppAssets.icManualArrowDown,
                                        Colors.transparent,
                                        padding: EdgeInsets.only(
                                          left: 60.w,
                                          right: 60.w,
                                          top: 60.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: outerLeft - gap,
                                  child: Transform.translate(
                                    // offset: const Offset(0, 50),
                                    offset: Offset(0, 50 + leftArrowOffsetY),
                                    child: GestureDetector(
                                      onPanUpdate: (details) {
                                        if (details.delta.dy.abs() >
                                            details.delta.dx.abs()) {
                                          // Vertical movement is dominant
                                          setState(() {
                                            // Calculate new offset
                                            double newOffsetY =
                                                leftArrowOffsetY +
                                                details.delta.dy;

                                            // Constrain within outer rectangle (between outer top and outer bottom borders)
                                            double clampedOffsetY = newOffsetY
                                                .clamp(
                                                  outerVerticalMin,
                                                  outerVerticalMax,
                                                );

                                            leftArrowOffsetY = clampedOffsetY;

                                            print(
                                              'Outer Left Arrow - Position: ${50 + leftArrowOffsetY}, Offset: $leftArrowOffsetY',
                                            );
                                          });
                                        } else {
                                          // Horizontal movement is dominant
                                          adjustOuterBorder(
                                            "left",
                                            details.delta.dx,
                                          );
                                        }
                                      },
                                      child: _overlayButton(
                                        AppAssets.icManualArrowLeft,
                                        Colors.transparent,
                                        padding: EdgeInsets.only(
                                          right: 60.w,
                                          top: 60.h,
                                          bottom: 60.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: outerRight - gap,
                                  child: Transform.translate(
                                    // offset: const Offset(0, 50),
                                    offset: Offset(0, 50 + rightArrowOffsetY),
                                    child: GestureDetector(
                                      onPanUpdate: (details) {
                                        if (details.delta.dy.abs() >
                                            details.delta.dx.abs()) {
                                          // Vertical movement is dominant
                                          setState(() {
                                            // Calculate new offset
                                            double newOffsetY =
                                                rightArrowOffsetY +
                                                details.delta.dy;

                                            // Constrain within outer rectangle (between outer top and outer bottom borders)
                                            double clampedOffsetY = newOffsetY
                                                .clamp(
                                                  outerVerticalMin,
                                                  outerVerticalMax,
                                                );

                                            rightArrowOffsetY = clampedOffsetY;

                                            print(
                                              'Outer Right Arrow - Position: ${50 + rightArrowOffsetY}, Offset: $rightArrowOffsetY',
                                            );
                                          });
                                        } else {
                                          // Horizontal movement is dominant
                                          adjustOuterBorder(
                                            "right",
                                            details.delta.dx,
                                          );
                                        }
                                      },
                                      child: _overlayButton(
                                        AppAssets.icManualArrowRight,
                                        Colors.transparent,
                                        padding: EdgeInsets.only(
                                          left: 60.w,
                                          top: 60.h,
                                          bottom: 60.h,
                                        ),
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
              ),
            ),
            Container(
              margin: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
              child: Row(
                children: [
                  Expanded(
                    child: _buildValueCard(
                      title: leftRight.tr,
                      value: _calculateHorizontalCenteringValue(),
                      icon: Icons.horizontal_distribute,
                    ),
                  ),
                  SizedBox(width: 15.w),
                  Expanded(
                    child: _buildValueCard(
                      title: topBottom.tr,
                      value: _calculateVerticalCenteringValue(),
                      icon: Icons.vertical_distribute,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Grade widget - same as preview screen
  Container gradeWidget({required String title, required String value}) {
    return Container(
      color: Colors.transparent,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "$title:",
            style: AppTextStyle.medium20(color: AppColors.grey9B9B9B),
          ),
          Text(
            value,
            style: AppTextStyle.medium20(
              color:
                  isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
            ),
          ),
        ],
      ),
    );
  }

  String _calculateHorizontalCenteringValue() {
    var result = CardGradingCalculator.calculateGradingScore(
      innerLeft: left,
      innerRight: right,
      innerTop: top,
      innerBottom: bottom,
      outerLeft: outerLeft,
      outerRight: outerRight,
      outerTop: outerTop,
      outerBottom: outerBottom,
    );
    return result['horizontalCentering'];
  }

  String _calculateVerticalCenteringValue() {
    var result = CardGradingCalculator.calculateGradingScore(
      innerLeft: left,
      innerRight: right,
      innerTop: top,
      innerBottom: bottom,
      outerLeft: outerLeft,
      outerRight: outerRight,
      outerTop: outerTop,
      outerBottom: outerBottom,
    );
    return result['verticalCentering'];
  }

  /// Generic circular icon button used in the AppBar for the Reset and
  /// OpenCV Auto Scan actions. Matches the styling of the existing Save
  /// (done ✓) button and renders a spinner in place of the icon when an
  /// async action is in flight.
  Widget _buildActionIcon({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    bool showSpinner = false,
  }) {
    final iconColor =
        isDarkMode() ? AppColors.whiteColor : AppColors.primaryPurple;
    return IconButton(
      tooltip: tooltip,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      onPressed: showSpinner ? null : onPressed,
      icon: Container(
        height: 45.h,
        width: 45.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteFAFAFA,
          border: Border.all(
            color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
          ),
        ),
        alignment: Alignment.center,
        child:
            showSpinner
                ? SizedBox(
                  height: 18.r,
                  width: 18.r,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(iconColor),
                  ),
                )
                : Icon(icon, color: iconColor),
      ),
    );
  }

  Widget _buildValueCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 15.r, vertical: 5),
      decoration: BoxDecoration(
        color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color:
                isDarkMode()
                    ? Colors.black.withValues(alpha: 0.3)
                    : Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTextStyle.medium18(
                  color:
                      isDarkMode()
                          ? AppColors.whiteColor
                          : AppColors.black0D0C0C,
                ).copyWith(fontWeight: FontWeight.bold),
              ),
              Icon(icon, color: AppColors.primaryPurple),
            ],
          ),
          SizedBox(height: 5.h),
          Text(
            value,
            style: AppTextStyle.medium20(
              color:
                  isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  void _getImageDimensions() async {
    try {
      final Image image = Image.file(_currentImage);
      final Completer<void> completer = Completer<void>();
      final ImageStream stream = image.image.resolve(ImageConfiguration.empty);
      final listener = ImageStreamListener((ImageInfo info, bool _) {
        setState(() {
          imageWidth = info.image.width.toDouble();
          imageHeight = info.image.height.toDouble();

          // Calculate container dimensions based on image aspect ratio
          // Max available space
          final maxContainerWidth = MediaQuery.of(context).size.width * 0.95;
          final maxContainerHeight = MediaQuery.of(context).size.height * 0.7;

          // Calculate max dimensions for the image (accounting for 20% extra space)
          // We need to leave room for the 20% expansion
          final maxImageWidth = maxContainerWidth / 1.2;
          final maxImageHeight = maxContainerHeight / 1.2;

          final imageAspectRatio = imageWidth! / imageHeight!;
          final maxAspectRatio = maxImageWidth / maxImageHeight;

          // Calculate base image dimensions (what the image actually needs)
          double baseWidth;
          double baseHeight;

          if (imageAspectRatio > maxAspectRatio) {
            // Image is wider - fit to width
            baseWidth = maxImageWidth;
            baseHeight = maxImageWidth / imageAspectRatio;
          } else {
            // Image is taller - fit to height
            baseHeight = maxImageHeight;
            baseWidth = maxImageHeight * imageAspectRatio;
          }

          // Add 20% extra space to container dimensions
          containerWidth = baseWidth * 1.2;
          containerHeight = baseHeight * 1.2;

          // Ensure container doesn't exceed max dimensions (should rarely happen now)
          if (containerWidth! > maxContainerWidth) {
            containerWidth = maxContainerWidth;
          }
          if (containerHeight! > maxContainerHeight) {
            containerHeight = maxContainerHeight;
          }

          debugPrint('=== Container Dimensions ===');
          debugPrint('Image: ${imageWidth}x$imageHeight');
          debugPrint('Base: ${baseWidth}x$baseHeight');
          debugPrint(
            'Container (with 20% extra): ${containerWidth}x$containerHeight',
          );
        });
        completer.complete();
      });
      stream.addListener(listener);
      await completer.future;
      stream.removeListener(listener);
    } catch (e) {
      debugPrint('Error getting image dimensions: $e');
      // Set fallback container dimensions
      setState(() {
        containerWidth = MediaQuery.of(context).size.width * 0.95;
        containerHeight = MediaQuery.of(context).size.height * 0.7;
      });
    }
  }
}

// Custom painter for crosshatching in the inner selected area
class InnerCrosshatchPainter extends CustomPainter {
  final double innerLeft;
  final double innerRight;
  final double innerTop;
  final double innerBottom;

  InnerCrosshatchPainter({
    required this.innerLeft,
    required this.innerRight,
    required this.innerTop,
    required this.innerBottom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = AppColors.primaryPurple.withValues(alpha: 0.3)
          ..strokeWidth = 1;

    double step = 15;

    // Inner rect boundaries
    double innerLeftX = innerLeft;
    double innerTopY = innerTop;
    double innerRightX = size.width - innerRight;
    double innerBottomY = size.height - innerBottom;

    // Create path for inner rectangle
    Path innerPath =
        Path()..addRect(
          Rect.fromLTRB(innerLeftX, innerTopY, innerRightX, innerBottomY),
        );

    // Clip to the inner area
    canvas.save();
    canvas.clipPath(innerPath);

    // Draw diagonal lines in one direction
    for (double i = -size.height; i < size.width; i += step) {
      canvas.drawLine(
        Offset(i, size.height),
        Offset(i + size.height, 0),
        paint,
      );
    }

    // Draw diagonal lines in the opposite direction for crosshatch effect
    for (double i = -size.height; i < size.width; i += step) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
