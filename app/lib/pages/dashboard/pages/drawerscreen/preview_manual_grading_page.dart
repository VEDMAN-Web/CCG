import 'dart:io';
import 'dart:math';
import 'dart:math' as math;

import 'package:card_centering/apptheme/app_assets.dart';
import 'package:card_centering/apptheme/app_constants.dart';
import 'package:card_centering/apptheme/app_textstyle.dart';
import 'package:card_centering/controllers/dashboardcontrollers/manual_grade_controller.dart';
import 'package:card_centering/pages/dashboard/pages/standardmodule/preview_card_image.dart';
import 'package:card_centering/widgets/common_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:photo_view/photo_view.dart';
import 'package:sliding_up_panel_custom/sliding_up_panel_custom.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../adhelper/ad_service.dart';
import '../../../../apptheme/app_colors.dart';
import '../../../../apptheme/app_strings.dart';
import '../../../../utils/grade_chart_utils.dart';
import '../../../../widgets/common_widgets.dart';
import '../../../onboardscreen/card_scanning_guide_page.dart';
import '../cardscanning/handlers/card_corner_detector.dart';
import '../standardmodule/standard_screen.dart';
import 'full_screen_manual_grading.dart';
import '../home_page.dart';

class PreviewManualGradingPage extends StatefulWidget {
  final File? frontImage;
  final File? backImage;

  const PreviewManualGradingPage({super.key, this.frontImage, this.backImage});

  @override
  State<PreviewManualGradingPage> createState() =>
      _PreviewManualGradingPageState();
}

class _PreviewManualGradingPageState extends State<PreviewManualGradingPage> {
  final manualController = Get.put(ManualGradeController());
  double arrowSize = 25.0;
  PanelController panelController = PanelController();
  late final GlobalKey iconKey;
  bool isBarChartSelected = true; // Track chart type selection
  int currentTabIndex = 0; // Track current tab (0 = front, 1 = back)
  final LayerLink _layerLinkFront = LayerLink();
  final LayerLink _layerLinkBack = LayerLink();
  OverlayEntry? _overlayEntry;

  // Cached natural pixel size of the front/back images so the preview
  // container can match each image's true aspect ratio (mirroring the math
  // used in [FullManualGradingPage._getImageDimensions]). Without this the
  // hard-coded 250x400 box mis-aligns the inner/outer borders for any image
  // whose aspect ratio is not exactly 0.625.
  Size? _frontImageSize;
  Size? _backImageSize;
  String? _frontImagePath;
  String? _backImagePath;

  // Maximum slot available for the preview card on this page.
  double get _previewMaxWidth => 250.w;

  double get _previewMaxHeight => 400.h;

  Future<void> _loadImageSize(File imageFile, {required bool isFront}) async {
    try {
      final oriented = await CardCornerDetector.orientedImageSize(imageFile);
      if (!mounted || oriented == null) return;
      setState(() {
        if (isFront) {
          _frontImageSize = oriented;
          _frontImagePath = imageFile.path;
        } else {
          _backImageSize = oriented;
          _backImagePath = imageFile.path;
        }
      });
    } catch (_) {
      // Fallback handled by [_previewContainerSize].
    }
  }

  void _ensureImageSizeLoaded(File? imageFile, {required bool isFront}) {
    if (imageFile == null) return;
    final cachedPath = isFront ? _frontImagePath : _backImagePath;
    if (cachedPath == imageFile.path) return;
    // Kick off async load (no await – setState will trigger rebuild).
    _loadImageSize(imageFile, isFront: isFront);
  }

  /// Keeps local tab + aspect-ratio cache in sync when only one side updates.
  void _syncLocalStateWithController(ManualGradeController ctrl) {
    var needsSetState = false;

    final frontPath = ctrl.frontImage?.path;
    if (frontPath != null && frontPath != _frontImagePath) {
      _frontImagePath = null;
      _frontImageSize = null;
      needsSetState = true;
    }

    final backPath = ctrl.backImage?.path;
    if (backPath != null && backPath != _backImagePath) {
      _backImagePath = null;
      _backImageSize = null;
      needsSetState = true;
    }

    final targetTab = ctrl.isFront.value ? 0 : 1;
    if (currentTabIndex != targetTab) {
      currentTabIndex = targetTab;
      needsSetState = true;
    }

    if (needsSetState && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  Future<void> _scanFromPreview({required bool isFront}) async {
    await Get.find<ManualGradeController>().scanPhoto(isFront: isFront);
    if (!mounted) return;
    final ctrl = Get.find<ManualGradeController>();
    if (isFront) {
      ctrl.onFrontChange(true);
    } else {
      ctrl.onBackChange(true);
    }
    setState(() {
      currentTabIndex = isFront ? 0 : 1;
      if (isFront) {
        _frontImagePath = null;
        _frontImageSize = null;
      } else {
        _backImagePath = null;
        _backImageSize = null;
      }
    });
    _ensureImageSizeLoaded(
      isFront ? ctrl.frontImage : ctrl.backImage,
      isFront: isFront,
    );
  }

  /// Returns the border-arrow positions in the OUTER Stack's coordinate
  /// space (the fixed 250x400 slot). The inner image container is sized to
  /// the image's true aspect ratio and centred in that slot, so we add the
  /// centring offset on top of the values returned by the controller.
  Map<String, double> _arrowPositionedValues(ManualGradeController controller) {
    final isFront = controller.isFront.value;
    final size = _previewContainerSize(isFront: isFront);
    final offsetX = (_previewMaxWidth - size.width) / 2;
    final offsetY = (_previewMaxHeight - size.height) / 2;
    final borderValues =
    isFront
        ? controller.getFrontBorderValuesForPreview(size.width, size.height)
        : controller.getBackBorderValuesForPreview(size.width, size.height);
    return {
      'top': offsetY + (borderValues['top'] ?? 0),
      'bottom': offsetY + (borderValues['bottom'] ?? 0),
      'left': offsetX + (borderValues['left'] ?? 0),
      'right': offsetX + (borderValues['right'] ?? 0),
      'outerTop': offsetY + (borderValues['outerTop'] ?? 0),
      'outerBottom': offsetY + (borderValues['outerBottom'] ?? 0),
      'outerLeft': offsetX + (borderValues['outerLeft'] ?? 0),
      'outerRight': offsetX + (borderValues['outerRight'] ?? 0),
    };
  }

  /// Compute a preview container that has the same aspect ratio as the image
  /// (with the 20% extra padding the manual-grading screen uses for the outer
  /// borders), bounded by the available preview slot. Falls back to the slot
  /// size while the image size is still being decoded.
  Size _previewContainerSize({required bool isFront}) {
    final imageSize = isFront ? _frontImageSize : _backImageSize;
    final maxW = _previewMaxWidth;
    final maxH = _previewMaxHeight;
    if (imageSize == null || imageSize.width <= 0 || imageSize.height <= 0) {
      return Size(maxW, maxH);
    }
    final maxImageWidth = maxW / 1.2;
    final maxImageHeight = maxH / 1.2;
    final imageAspect = imageSize.width / imageSize.height;
    final maxAspect = maxImageWidth / maxImageHeight;
    double baseWidth;
    double baseHeight;
    if (imageAspect > maxAspect) {
      baseWidth = maxImageWidth;
      baseHeight = maxImageWidth / imageAspect;
    } else {
      baseHeight = maxImageHeight;
      baseWidth = maxImageHeight * imageAspect;
    }
    var containerWidth = baseWidth * 1.2;
    var containerHeight = baseHeight * 1.2;
    final scaleDown = math.min(
      1.0,
      math.min(maxW / containerWidth, maxH / containerHeight),
    );
    return Size(containerWidth * scaleDown, containerHeight * scaleDown);
  }

  void _showOverlay(LayerLink link) {
    _hideOverlay(); // Hide any existing overlay first
    _overlayEntry = _createOverlayEntry(link);
    Overlay.of(context).insert(_overlayEntry!);
  }

  OverlayEntry _createOverlayEntry(LayerLink link) {
    RenderBox renderBox = context.findRenderObject() as RenderBox;

    Offset offset = renderBox.localToGlobal(Offset.zero);

    return OverlayEntry(
      builder:
          (context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _hideOverlay,
        child: Stack(
          children: [
            Positioned(
              left: offset.dx + 30,
              top: offset.dy - 20,
              child: CompositedTransformFollower(
                link: link,
                showWhenUnlinked: true,
                offset: Offset(20, -20),
                child: Material(
                  color: Colors.transparent,
                  child: ClipPath(
                    // clipper: ArrowClipper(),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(left: 8),
                      decoration: BoxDecoration(
                        color:
                        isDarkMode()
                            ? AppColors.black1E1E1E
                            : AppColors.whiteColor,
                        border: Border.all(
                          color:
                          isDarkMode()
                              ? AppColors.grey2A2A2A
                              : AppColors.greyEBEBEB,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      width: Get.width * 0.6,
                      child: RichText(
                        text: TextSpan(
                          text: "${determineStandards.tr} ",
                          style: AppTextStyle.regular16(
                            color:
                            isDarkMode()
                                ? AppColors.whiteColor
                                : AppColors.black0D0C0C,
                          ),
                          children: [
                            TextSpan(
                              text: tapHere.tr,
                              style: AppTextStyle.semiBold16(
                                color: AppColors.primaryPurple,
                              ).copyWith(
                                decoration: TextDecoration.underline,
                              ),
                              recognizer:
                              TapGestureRecognizer()
                                ..onTap = () {
                                  _hideOverlay();
                                  Future.delayed(100.milliseconds, () {
                                    Get.to(
                                          () => StandardScreen(),
                                      transition:
                                      Transition
                                          .rightToLeftWithFade,
                                    );
                                  });
                                },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _hideOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  void initState() {
    iconKey = GlobalKey(
      debugLabel:
      'preview_manual_grading_icon_key_${Random().nextInt(1000000)}',
    );
    final ctrl = Get.find<ManualGradeController>();
    if (widget.frontImage != null) {
      ctrl.frontImage = widget.frontImage;
    }
    if (widget.backImage != null) {
      ctrl.backImage = widget.backImage;
    }
    if (widget.backImage != null && widget.frontImage == null) {
      currentTabIndex = 1;
      ctrl.onBackChange(true);
    } else {
      currentTabIndex = 0;
      ctrl.onFrontChange(true);
    }
    super.initState();

    // Load the real pixel size of whichever images we already have so the
    // preview container is built with the correct aspect ratio on first paint.
    _ensureImageSizeLoaded(ctrl.frontImage, isFront: true);
    _ensureImageSizeLoaded(ctrl.backImage, isFront: false);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ManualGradeController>(
      builder: (manualGradeController) {
        // If the controller swapped in a new image (e.g. after scanning the
        // back side from this screen) make sure we re-read its pixel size so
        // the preview container keeps using the correct aspect ratio.
        _ensureImageSizeLoaded(manualGradeController.frontImage, isFront: true);
        _ensureImageSizeLoaded(manualGradeController.backImage, isFront: false);
        _syncLocalStateWithController(manualGradeController);
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) {
              return;
            }
            // if (manualGradeController.frontImage != null || manualGradeController.backImage != null) {
            //   showDialog(
            //     context: context,
            //     builder: (context) {
            //       return showCardSavePopup(manualGradeController);
            //     },
            //   );
            // } else {
            manualGradeController.clearCardData();
            manualGradeController.onFrontChange(false);
            manualGradeController.onBackChange(false);
            manualGradeController.update();
            // Return to home screen from manual scanning flow
            Get.offAll(() => HomePage(), transition: Transition.fadeIn);

            // }
          },
          child: DefaultTabController(
            length: 2,
            child: Scaffold(
              backgroundColor:
              isDarkMode() ? AppColors.black121212 : AppColors.whiteColor,
              appBar: AppBar(
                title: Text(
                  manualCentering.tr,
                  style: AppTextStyle.semiBold24(
                    color:
                    isDarkMode()
                        ? AppColors.whiteColor
                        : AppColors.black0D0C0C,
                  ),
                ),
                leading: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        // if (manualGradeController.frontImage != null || manualGradeController.backImage != null) {
                        //   showDialog(
                        //     context: context,
                        //     builder: (context) {
                        //       return showCardSavePopup(manualGradeController);
                        //     },
                        //   );
                        // } else {
                        manualGradeController.clearCardData();
                        manualGradeController.onFrontChange(false);
                        manualGradeController.onBackChange(false);
                        manualGradeController.update();
                        Get.back();
                        // }
                      },
                      child: Container(
                        height: 45.h,
                        width: 45.w,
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
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SvgPicture.asset(
                              isDarkMode()
                                  ? AppAssets.icArrowBackDark
                                  : AppAssets.icArrowBack,
                              width: 18,
                              height: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                actions: [
                  if (manualGradeController.frontImage != null ||
                      manualGradeController.backImage != null)
                    GestureDetector(
                      onTap: () {
                        AdService.showInterstitialAd(
                          afterAd: () {
                            manualGradeController.onTapAddToCollection(context);
                          },
                          adLabel: addToCollectionIntertitalAd,
                        );
                      },
                      child: Container(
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
                        padding: EdgeInsets.all(5.r),
                        child: Icon(
                          CupertinoIcons.bookmark,
                          size: 20.sp,
                          color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                        ),
                      ),
                    ),

                  if (manualGradeController.frontImage != null ||
                      manualGradeController.backImage != null)
                    IconButton(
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

                        padding: EdgeInsets.all(5.r),
                        child: Icon(Icons.edit, size: 20.sp),
                      ),
                      onPressed: () async {
                        if (manualGradeController.isFront.value) {
                          if (manualGradeController.frontImage != null) {
                            await Get.to(
                                  () => FullManualGradingPage(
                                selectedImage:
                                manualGradeController.frontImage!,
                                isFront: true,
                                isUpdate: true,
                                onSave: () {},
                                initialLeft: manualGradeController.left,
                                initialRight: manualGradeController.right,
                                initialTop: manualGradeController.top,
                                initialBottom: manualGradeController.bottom,
                                initialOuterLeft:
                                manualGradeController.outerLeft,
                                initialOuterRight:
                                manualGradeController.outerRight,
                                initialOuterTop: manualGradeController.outerTop,
                                initialOuterBottom:
                                manualGradeController.outerBottom,
                              ),
                            );
                            if (!mounted) return;
                            setState(() {
                              _frontImagePath = null;
                              _frontImageSize = null;
                            });
                          }
                        } else {
                          if (manualGradeController.backImage != null) {
                            await Get.to(
                                  () => FullManualGradingPage(
                                selectedImage: manualGradeController.backImage!,
                                isFront: false,
                                onSave: () {},
                                isUpdate: true,
                                initialLeft: manualGradeController.leftBack,
                                initialRight: manualGradeController.rightBack,
                                initialTop: manualGradeController.topBack,
                                initialBottom: manualGradeController.bottomBack,
                                initialOuterLeft:
                                manualGradeController.outerLeftBack,
                                initialOuterRight:
                                manualGradeController.outerRightBack,
                                initialOuterTop:
                                manualGradeController.outerTopBack,
                                initialOuterBottom:
                                manualGradeController.outerBottomBack,
                              ),
                            );
                            if (!mounted) return;
                            setState(() {
                              _backImagePath = null;
                              _backImageSize = null;
                              currentTabIndex = 1;
                            });
                          }
                        }
                      },
                    ),
                  if (manualGradeController.frontImage == null ||
                      manualGradeController.backImage == null) ...[
                    GestureDetector(
                      onTap: () {
                        Get.to(
                              () => CardScanningGuidePage(
                            guidVideoUrl:
                            manualGradeController.manualGuideVideo,
                          ),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.all(5.r),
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
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              CupertinoIcons.info_circle_fill,
                              color: AppColors.primaryPurple,
                              size: 24.sp,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  IconButton(
                    splashColor: Colors.transparent,
                    // removes splash effect
                    highlightColor: Colors.transparent,
                    // removes tap highlight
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
                      padding: EdgeInsets.all(15.r),
                      child: SvgPicture.asset(
                        AppAssets.icMore,
                        height: 20,
                        width: 20,
                        colorFilter: ColorFilter.mode(
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    onPressed: () async {
                      final RenderBox renderBox =
                      iconKey.currentContext!.findRenderObject()
                      as RenderBox;
                      final Offset offset = renderBox.localToGlobal(
                        Offset.zero,
                      );
                      final Size size = renderBox.size;

                      final selected = await showMenu<int>(
                        context: context,
                        color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.whiteColor,
                        position: RelativeRect.fromLTRB(
                          offset.dx,
                          offset.dy +
                              size.height, // popup appears BELOW the icon
                          offset.dx + size.width,
                          offset.dy,
                        ),
                        items: [
                          PopupMenuItem<int>(
                            value: 1,
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  AppAssets.icGalleryWhite,
                                  width: 20,
                                  height: 20,
                                  colorFilter: ColorFilter.mode(
                                    isDarkMode()
                                        ? AppColors.whiteColor
                                        : AppColors.black0D0C0C,
                                    BlendMode.srcIn,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  uploadPhoto.tr,
                                  style: AppTextStyle.medium16(
                                    color:
                                    isDarkMode()
                                        ? AppColors.whiteColor
                                        : AppColors.black0D0C0C,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // const PopupMenuDivider(),
                          // PopupMenuItem<int>(
                          //   value: 2,
                          //   child: Row(
                          //     children: [
                          //       SvgPicture.asset(
                          //         AppAssets.icCameraWhite,
                          //         width: 20,
                          //         height: 20,
                          //         colorFilter: ColorFilter.mode(
                          //           isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
                          //           BlendMode.srcIn,
                          //         ),
                          //       )
                          //       SizedBox(width: 10),
                          //       Text(
                          //         takePhoto.tr,
                          //         style: AppTextStyle.medium16(
                          //           color: isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
                          //         ),
                          //       ),
                          //     ],
                          //   ),
                          // ),
                        ],
                      );

                      if (selected == 1) {
                        Get.to(
                              () => CardScanningGuidePage(
                            showVideoOnFirstVisit: true,
                            guidVideoUrl:
                            manualGradeController.manualGuideVideo ?? "",
                            onStart: () async {
                              await _scanFromPreview(
                                isFront: currentTabIndex == 0,
                              );
                            },
                          ),
                        );
                      }
                      // else if (selected == 2) {
                      //   await Get.find<ManualGradeController>().scanPhoto(
                      //     isFront: currentTabIndex == 0, // 0 = front, 1 = back
                      //   );
                      // }
                    },
                  ),

                  // moreMenuWidget(),
                  // GestureDetector(
                  //   onTap: () async {
                  //     await Get.find<ManualGradeController>().pickImage(
                  //       source: ImageSource.camera,
                  //       isFront:
                  //           Get.find<ManualGradeController>().isFront.value
                  //               ? true
                  //               : false,
                  //     );
                  //   },
                  //   child: SvgPicture.asset(
                  //     AppAssets.icCamera,
                  //     height: 30,
                  //     width: 30,
                  //   ),
                  // ),
                  // SizedBox(width: 10.w),
                  // GestureDetector(
                  //   onTap: () async {
                  //     await Get.find<ManualGradeController>().pickImage(
                  //       source: ImageSource.gallery,
                  //       isFront:
                  //           Get.find<ManualGradeController>().isFront.value
                  //               ? true
                  //               : false,
                  //     );
                  //   },
                  //   child: SvgPicture.asset(
                  //     AppAssets.icGallery,
                  //     height: 30,
                  //     width: 30,
                  //   ),
                  // ),
                  SizedBox(width: 15.w),
                ],
              ),
              body:
              /*  (manualGradeController.frontImage != null || manualGradeController.backImage != null)
                      ?*/
              Center(
                child: Stack(
                  children: [
                    SlidingUpPanel(
                      key: const ValueKey("slidingPanel"),
                      controller: panelController,
                      panelBuilder: (sc) => _panel(sc, manualGradeController),
                      options: SlidingUpPanelOptions(
                        parallaxEnabled: true,
                        parallaxOffset: 0.5,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(18.0),
                          topRight: Radius.circular(18.0),
                        ),
                        initialMinHeight: 380.h,
                        initialMaxHeight:
                        MediaQuery.of(context).size.height * 0.65,
                        isDraggable: true,
                        backdropEnabled: false,
                        backdropOpacity: 0.0,
                      ),
                      body: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 20.h),

                          Center(
                            child: SizedBox(
                              height: 400.h,
                              width: 250.w,
                              child: PhotoView.customChild(
                                backgroundDecoration: BoxDecoration(
                                  color: Colors.transparent,
                                ),
                                minScale: PhotoViewComputedScale.contained,
                                maxScale: PhotoViewComputedScale.covered * 2.0,
                                initialScale: PhotoViewComputedScale.contained,
                                basePosition: Alignment.center,
                                tightMode: true,
                                enableRotation: false,

                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        if (manualGradeController.frontImage !=
                                            null &&
                                            manualGradeController
                                                .isFront
                                                .value) {
                                          Get.to(
                                                () => ImagePreviewScreen(
                                              type: 'file',
                                              imagePath:
                                              manualGradeController
                                                  .frontImage!
                                                  .path,
                                            ),
                                          );
                                        } else if (manualGradeController
                                            .backImage !=
                                            null &&
                                            !manualGradeController
                                                .isFront
                                                .value) {
                                          Get.to(
                                                () => ImagePreviewScreen(
                                              type: 'file',
                                              imagePath:
                                              manualGradeController
                                                  .backImage!
                                                  .path,
                                            ),
                                          );
                                        }
                                      },
                                      child: Obx(() {
                                        final activePreviewSize =
                                        _previewContainerSize(
                                          isFront:
                                          manualGradeController
                                              .isFront
                                              .value,
                                        );
                                        final previewWidth =
                                            activePreviewSize.width;
                                        final previewHeight =
                                            activePreviewSize.height;
                                        return Container(
                                          height: previewHeight,
                                          width: previewWidth,
                                          color: Colors.transparent,
                                          child: Stack(
                                            children: [
                                              Obx(() {
                                                return Column(
                                                  children: [
                                                    if (manualGradeController
                                                        .frontImage !=
                                                        null &&
                                                        manualGradeController
                                                            .isFront
                                                            .value)
                                                      Image.file(
                                                        key: ValueKey(
                                                          manualGradeController
                                                              .frontImage!.path,
                                                        ),
                                                        height: previewHeight,
                                                        width: previewWidth,
                                                        manualGradeController
                                                            .frontImage!,
                                                        fit: BoxFit.contain,
                                                      ),
                                                    if (manualGradeController
                                                        .backImage !=
                                                        null &&
                                                        !manualGradeController
                                                            .isFront
                                                            .value)
                                                      Image.file(
                                                        key: ValueKey(
                                                          manualGradeController
                                                              .backImage!.path,
                                                        ),
                                                        height: previewHeight,
                                                        width: previewWidth,
                                                        manualGradeController
                                                            .backImage!,
                                                        fit: BoxFit.contain,
                                                      ),
                                                    if (manualGradeController
                                                        .backImage ==
                                                        null &&
                                                        !manualGradeController
                                                            .isFront
                                                            .value)
                                                      Container(
                                                        height: previewHeight,
                                                        width: previewWidth,
                                                        decoration: BoxDecoration(
                                                          color:
                                                          isDarkMode()
                                                              ? AppColors
                                                              .black1E1E1E
                                                              : AppColors
                                                              .greyF5F5F5,
                                                          borderRadius:
                                                          BorderRadius.circular(
                                                            12.r,
                                                          ),
                                                          border: Border.all(
                                                            color:
                                                            isDarkMode()
                                                                ? AppColors
                                                                .grey2A2A2A
                                                                : AppColors
                                                                .greyEBEBEB,
                                                            style:
                                                            BorderStyle
                                                                .solid,
                                                          ),
                                                        ),
                                                        child: Column(
                                                          mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                          children: [
                                                            SvgPicture.asset(
                                                              isDarkMode()
                                                                  ? AppAssets
                                                                  .icEmptyCollectionDark
                                                                  : AppAssets
                                                                  .icEmptyCollection,
                                                              height: 80.h,
                                                            ),
                                                            SizedBox(
                                                              height: 15.h,
                                                            ),
                                                            Text(
                                                              takePhoto.tr,
                                                              style: AppTextStyle.medium18(
                                                                color:
                                                                isDarkMode()
                                                                    ? AppColors
                                                                    .whiteColor
                                                                    : AppColors
                                                                    .black0D0C0C,
                                                              ),
                                                            ),
                                                            SizedBox(
                                                              height: 8.h,
                                                            ),
                                                            Text(
                                                              backSideDesc.tr,
                                                              textAlign:
                                                              TextAlign
                                                                  .center,
                                                              style: AppTextStyle.medium14(
                                                                color:
                                                                AppColors
                                                                    .grey9B9B9B,
                                                              ),
                                                            ),
                                                            SizedBox(
                                                              height: 20.h,
                                                            ),
                                                            Row(
                                                              mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .center,
                                                              children: [
                                                                GestureDetector(
                                                                  onTap: () =>
                                                                      _scanFromPreview(
                                                                        isFront:
                                                                        false,
                                                                      ),
                                                                  child: Container(
                                                                    padding: EdgeInsets.symmetric(
                                                                      horizontal:
                                                                      12.w,
                                                                      vertical:
                                                                      8.h,
                                                                    ),
                                                                    decoration: BoxDecoration(
                                                                      color:
                                                                      AppColors
                                                                          .primaryPurple,
                                                                      borderRadius:
                                                                      BorderRadius.circular(
                                                                        20.r,
                                                                      ),
                                                                    ),
                                                                    child: Row(
                                                                      mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                      children: [
                                                                        SvgPicture.asset(
                                                                          AppAssets
                                                                              .icGalleryWhite,
                                                                          width:
                                                                          16,
                                                                          height:
                                                                          16,
                                                                        ),
                                                                        SizedBox(
                                                                          width:
                                                                          6.w,
                                                                        ),
                                                                        Text(
                                                                          takePhoto
                                                                              .tr,
                                                                          style: AppTextStyle.medium14(
                                                                            color:
                                                                            AppColors.whiteColor,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                            // SizedBox(height: 20.h),
                                                            // GestureDetector(
                                                            //   onTap: () async {
                                                            //     await manualGradeController.scanPhoto(
                                                            //       isFront: false,
                                                            //     );
                                                            //   },
                                                            //   child: Container(
                                                            //     padding: EdgeInsets.symmetric(
                                                            //       horizontal: 12.w,
                                                            //       vertical: 8.h,
                                                            //     ),
                                                            //     decoration: BoxDecoration(
                                                            //       color: AppColors.primaryPurple,
                                                            //       borderRadius: BorderRadius.circular(20.r),
                                                            //     ),
                                                            //     child: Row(
                                                            //       mainAxisSize: MainAxisSize.min,
                                                            //       children: [
                                                            //         SvgPicture.asset(
                                                            //           AppAssets.icCameraWhite,
                                                            //           width: 16,
                                                            //           height: 16,
                                                            //         ),
                                                            //         SizedBox(width: 6.w),
                                                            //         Text(
                                                            //           takePhoto.tr,
                                                            //           style: AppTextStyle.medium14(
                                                            //             color: AppColors.whiteColor,
                                                            //           ),
                                                            //         ),
                                                            //       ],
                                                            //     ),
                                                            //   ),
                                                            // ),
                                                          ],
                                                        ),
                                                      ),
                                                  ],
                                                );
                                              }),
                                              // Diagonal Grid (outside boundary) - Display Only
                                              Obx(() {
                                                // Only show borders if we have the appropriate image
                                                if (manualGradeController
                                                    .isFront
                                                    .value &&
                                                    manualGradeController
                                                        .frontImage ==
                                                        null) {
                                                  return SizedBox.shrink();
                                                }
                                                if (!manualGradeController
                                                    .isFront
                                                    .value &&
                                                    manualGradeController
                                                        .backImage ==
                                                        null) {
                                                  return SizedBox.shrink();
                                                }

                                                // Get scaled border values for preview
                                                // (previewWidth/Height come from the enclosing Obx so they
                                                // match the active image's aspect-ratio container).
                                                final borderValues =
                                                manualGradeController
                                                    .isFront
                                                    .value
                                                    ? manualGradeController
                                                    .getFrontBorderValuesForPreview(
                                                  previewWidth,
                                                  previewHeight,
                                                )
                                                    : manualGradeController
                                                    .getBackBorderValuesForPreview(
                                                  previewWidth,
                                                  previewHeight,
                                                );

                                                // Debug: Print the calculated values
                                                debugPrint(
                                                  '=== Preview Display ===',
                                                );
                                                debugPrint(
                                                  'previewWidth: $previewWidth, previewHeight: $previewHeight',
                                                );
                                                debugPrint(
                                                  'borderValues: $borderValues',
                                                );

                                                return CustomPaint(
                                                  painter: DiagonalGridPainter(
                                                    outerLeft:
                                                    borderValues['outerLeft']!,
                                                    outerRight:
                                                    borderValues['outerRight']!,
                                                    outerTop:
                                                    borderValues['outerTop']!,
                                                    outerBottom:
                                                    borderValues['outerBottom']!,
                                                    innerLeft:
                                                    borderValues['left']!,
                                                    innerRight:
                                                    borderValues['right']!,
                                                    innerTop:
                                                    borderValues['top']!,
                                                    innerBottom:
                                                    borderValues['bottom']!,
                                                  ),
                                                  size: Size(
                                                    previewWidth,
                                                    previewHeight,
                                                  ),
                                                );
                                              }),
                                              // Center rectangle between inner boundaries - Display Only
                                              Obx(() {
                                                // Only show borders if we have the appropriate image
                                                if (manualGradeController
                                                    .isFront
                                                    .value &&
                                                    manualGradeController
                                                        .frontImage ==
                                                        null) {
                                                  return SizedBox.shrink();
                                                }
                                                if (!manualGradeController
                                                    .isFront
                                                    .value &&
                                                    manualGradeController
                                                        .backImage ==
                                                        null) {
                                                  return SizedBox.shrink();
                                                }

                                                // previewWidth/Height come from the enclosing Obx so they
                                                // match the active image's aspect-ratio container.
                                                final borderValues =
                                                manualGradeController
                                                    .isFront
                                                    .value
                                                    ? manualGradeController
                                                    .getFrontBorderValuesForPreview(
                                                  previewWidth,
                                                  previewHeight,
                                                )
                                                    : manualGradeController
                                                    .getBackBorderValuesForPreview(
                                                  previewWidth,
                                                  previewHeight,
                                                );

                                                return Positioned(
                                                  left: borderValues['left']!,
                                                  right: borderValues['right']!,
                                                  top: borderValues['top']!,
                                                  bottom:
                                                  borderValues['bottom']!,
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      border: Border.all(
                                                        color:
                                                        AppColors
                                                            .primaryPurple,
                                                        width: 1,
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              }),
                                              // Outer rectangle - Display Only
                                              Obx(() {
                                                // Only show borders if we have the appropriate image
                                                if (manualGradeController
                                                    .isFront
                                                    .value &&
                                                    manualGradeController
                                                        .frontImage ==
                                                        null) {
                                                  return SizedBox.shrink();
                                                }
                                                if (!manualGradeController
                                                    .isFront
                                                    .value &&
                                                    manualGradeController
                                                        .backImage ==
                                                        null) {
                                                  return SizedBox.shrink();
                                                }

                                                // previewWidth/Height come from the enclosing Obx so they
                                                // match the active image's aspect-ratio container.
                                                final borderValues =
                                                manualGradeController
                                                    .isFront
                                                    .value
                                                    ? manualGradeController
                                                    .getFrontBorderValuesForPreview(
                                                  previewWidth,
                                                  previewHeight,
                                                )
                                                    : manualGradeController
                                                    .getBackBorderValuesForPreview(
                                                  previewWidth,
                                                  previewHeight,
                                                );

                                                return Positioned(
                                                  left:
                                                  borderValues['outerLeft']!,
                                                  right:
                                                  borderValues['outerRight']!,
                                                  top:
                                                  borderValues['outerTop']!,
                                                  bottom:
                                                  borderValues['outerBottom']!,
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      border: Border.all(
                                                        color:
                                                        AppColors
                                                            .primaryPurple,
                                                        width: 1,
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              }),
                                            ],
                                          ),
                                        );
                                      }),
                                    ),
                                    // Display arrows only (no interaction) - for visual reference
                                    Obx(() {
                                      // Only show arrows if we have the appropriate image
                                      if (manualGradeController.isFront.value &&
                                          manualGradeController.frontImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }
                                      if (!manualGradeController
                                          .isFront
                                          .value &&
                                          manualGradeController.backImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }

                                      // Use slot-relative positions so the arrows align with the
                                      // inner image container (sized to the image's true aspect ratio
                                      // and centred inside the 250x400 slot).
                                      final borderValues =
                                      _arrowPositionedValues(
                                        manualGradeController,
                                      );

                                      return Positioned(
                                        top: borderValues['top']!,
                                        child: Transform.translate(
                                          key: const ValueKey(
                                            'preview_transform_top',
                                          ),
                                          offset: const Offset(-30, 0),
                                          child: _overlayButton(
                                            AppAssets.icManualArrowTop,
                                          ),
                                        ),
                                      );
                                    }),
                                    Obx(() {
                                      // Only show arrows if we have the appropriate image
                                      if (manualGradeController.isFront.value &&
                                          manualGradeController.frontImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }
                                      if (!manualGradeController
                                          .isFront
                                          .value &&
                                          manualGradeController.backImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }

                                      // Use slot-relative positions so the arrows align with the
                                      // inner image container (sized to the image's true aspect ratio
                                      // and centred inside the 250x400 slot).
                                      final borderValues =
                                      _arrowPositionedValues(
                                        manualGradeController,
                                      );

                                      return Positioned(
                                        bottom: borderValues['bottom']!,
                                        child: Transform.translate(
                                          key: const ValueKey(
                                            'preview_transform_bottom',
                                          ),
                                          offset: const Offset(-30, 0),
                                          child: _overlayButton(
                                            AppAssets.icManualArrowDown,
                                          ),
                                        ),
                                      );
                                    }),
                                    Obx(() {
                                      // Only show arrows if we have the appropriate image
                                      if (manualGradeController.isFront.value &&
                                          manualGradeController.frontImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }
                                      if (!manualGradeController
                                          .isFront
                                          .value &&
                                          manualGradeController.backImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }

                                      // Use slot-relative positions so the arrows align with the
                                      // inner image container (sized to the image's true aspect ratio
                                      // and centred inside the 250x400 slot).
                                      final borderValues =
                                      _arrowPositionedValues(
                                        manualGradeController,
                                      );

                                      return Positioned(
                                        left: borderValues['left']!,
                                        child: Transform.translate(
                                          key: const ValueKey(
                                            'preview_transform_left',
                                          ),
                                          offset: const Offset(0, -30),
                                          child: _overlayButton(
                                            AppAssets.icManualArrowLeft,
                                          ),
                                        ),
                                      );
                                    }),
                                    Obx(() {
                                      // Only show arrows if we have the appropriate image
                                      if (manualGradeController.isFront.value &&
                                          manualGradeController.frontImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }
                                      if (!manualGradeController
                                          .isFront
                                          .value &&
                                          manualGradeController.backImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }

                                      // Use slot-relative positions so the arrows align with the
                                      // inner image container (sized to the image's true aspect ratio
                                      // and centred inside the 250x400 slot).
                                      final borderValues =
                                      _arrowPositionedValues(
                                        manualGradeController,
                                      );

                                      return Positioned(
                                        right: borderValues['right']!,
                                        child: Transform.translate(
                                          key: const ValueKey(
                                            'preview_transform_right',
                                          ),
                                          offset: const Offset(0, -30),
                                          child: _overlayButton(
                                            AppAssets.icManualArrowRight,
                                          ),
                                        ),
                                      );
                                    }),
                                    // Outer arrows - Display only
                                    Obx(() {
                                      // Only show arrows if we have the appropriate image
                                      if (manualGradeController.isFront.value &&
                                          manualGradeController.frontImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }
                                      if (!manualGradeController
                                          .isFront
                                          .value &&
                                          manualGradeController.backImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }

                                      // Use slot-relative positions so the arrows align with the
                                      // inner image container (sized to the image's true aspect ratio
                                      // and centred inside the 250x400 slot).
                                      final borderValues =
                                      _arrowPositionedValues(
                                        manualGradeController,
                                      );

                                      return Positioned(
                                        top:
                                        borderValues['outerTop']! -
                                            manualGradeController.gap,
                                        child: _overlayButton(
                                          AppAssets.icManualArrowTop,
                                        ),
                                      );
                                    }),
                                    Obx(() {
                                      // Only show arrows if we have the appropriate image
                                      if (manualGradeController.isFront.value &&
                                          manualGradeController.frontImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }
                                      if (!manualGradeController
                                          .isFront
                                          .value &&
                                          manualGradeController.backImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }

                                      // Use slot-relative positions so the arrows align with the
                                      // inner image container (sized to the image's true aspect ratio
                                      // and centred inside the 250x400 slot).
                                      final borderValues =
                                      _arrowPositionedValues(
                                        manualGradeController,
                                      );

                                      return Positioned(
                                        bottom:
                                        borderValues['outerBottom']! -
                                            manualGradeController.gap,
                                        child: _overlayButton(
                                          AppAssets.icManualArrowDown,
                                        ),
                                      );
                                    }),
                                    Obx(() {
                                      // Only show arrows if we have the appropriate image
                                      if (manualGradeController.isFront.value &&
                                          manualGradeController.frontImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }
                                      if (!manualGradeController
                                          .isFront
                                          .value &&
                                          manualGradeController.backImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }

                                      // Use slot-relative positions so the arrows align with the
                                      // inner image container (sized to the image's true aspect ratio
                                      // and centred inside the 250x400 slot).
                                      final borderValues =
                                      _arrowPositionedValues(
                                        manualGradeController,
                                      );

                                      return Positioned(
                                        left:
                                        borderValues['outerLeft']! -
                                            manualGradeController.gap,
                                        child: _overlayButton(
                                          AppAssets.icManualArrowLeft,
                                        ),
                                      );
                                    }),
                                    Obx(() {
                                      // Only show arrows if we have the appropriate image
                                      if (manualGradeController.isFront.value &&
                                          manualGradeController.frontImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }
                                      if (!manualGradeController
                                          .isFront
                                          .value &&
                                          manualGradeController.backImage ==
                                              null) {
                                        return SizedBox.shrink();
                                      }

                                      // Use slot-relative positions so the arrows align with the
                                      // inner image container (sized to the image's true aspect ratio
                                      // and centred inside the 250x400 slot).
                                      final borderValues =
                                      _arrowPositionedValues(
                                        manualGradeController,
                                      );

                                      return Positioned(
                                        right:
                                        borderValues['outerRight']! -
                                            manualGradeController.gap,
                                        child: _overlayButton(
                                          AppAssets.icManualArrowRight,
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (manualGradeController.isShowLoader.value) showLoader(),
                  ],
                ),
              ),
              /*   : Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          child: Column(
                            // crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SvgPicture.asset(
                                isDarkMode() ? AppAssets.icEmptyCollectionDark : AppAssets.icEmptyCollection,
                              ),
                              SizedBox(height: 10.h),
                              Text(
                                manualGradeController.frontImage != null ? uploadBackSide.tr : checkCentering.tr,
                                style: AppTextStyle.medium24(
                                  color: isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
                                ),
                              ),
                              Text(
                                manualGradeController.frontImage != null ? backSideDesc.tr : centerDesc.tr,
                                textAlign: TextAlign.center,
                                style: AppTextStyle.medium17(color: AppColors.grey9B9B9B),
                              ),

                              SizedBox(height: 40.h),
                              CommonButton(
                                onPressed: () async {
                                  // Get.to(
                                  //   () => CardScanningGuidePage(
                                  //     showVideoOnFirstVisit: true,
                                  //     guidVideoUrl: manualGradeController.manualGuideVideo ?? "",
                                  //     onStart: () async {
                                  //       await manualGradeController.scanPhoto(
                                  //         // source: ImageSource.gallery,
                                  //         isFront: manualGradeController.frontImage == null,
                                  //       );
                                  //     },
                                  //   ),
                                  // );
                                  await _scanFromPreview(
                                    isFront:
                                        manualGradeController.frontImage ==
                                        null,
                                  );
                                },
                                buttonWidth: double.infinity,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SvgPicture.asset(AppAssets.icGalleryWhite, width: 20, height: 20),
                                    SizedBox(width: 10.w),
                                    Text(takePhoto.tr, style: AppTextStyle.medium20(color: AppColors.whiteColor)),
                                  ],
                                ),
                              ),
                              // SizedBox(height: 15.h),
                              // CommonButton(
                              //   onPressed: () async {
                              //     await manualGradeController.scanPhoto(
                              //       isFront: manualGradeController.frontImage == null,
                              //     );
                              //   },
                              //   buttonWidth: double.infinity,
                              //
                              //   child: Row(
                              //     mainAxisAlignment: MainAxisAlignment.center,
                              //     children: [
                              //       SvgPicture.asset(AppAssets.icCameraWhite, width: 20, height: 20),
                              //       SizedBox(width: 10.w),
                              //       Text(takePhoto.tr, style: AppTextStyle.medium20(color: AppColors.whiteColor)),
                              //     ],
                              //   ),
                              // ),
                            ],
                          ),
                        ),
                      ),*/
            ),
          ),
        );
      },
    );
  }

  AlertDialog showCardSavePopup(ManualGradeController controller) {
    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      backgroundColor:
      isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      contentPadding: EdgeInsets.zero,
      content: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(width: 50.w),
                Text(
                  saveCardDetail.tr,
                  style: AppTextStyle.medium24(
                    color:
                    isDarkMode()
                        ? AppColors.whiteColor
                        : AppColors.black0D0C0C,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Get.back();
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyF6F6F6,
                    ),
                    padding: EdgeInsets.all(8.r),
                    child: SvgPicture.asset(
                      AppAssets.icClose,
                      colorFilter: ColorFilter.mode(
                        isDarkMode() ? AppColors.whiteColor : AppColors.black,
                        BlendMode.srcIn,
                      ),
                      height: 12,
                      width: 12,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              doYouWantTo.tr,
              textAlign: TextAlign.center,
              style: AppTextStyle.medium17(color: AppColors.grey9B9B9B),
            ),
            SizedBox(height: 20.h),
            Row(
              children: [
                Expanded(
                  child: CommonButton(
                    buttonColor:
                    isDarkMode()
                        ? AppColors.grey2A2A2A
                        : AppColors.greyEFEFEF,
                    onPressed: () {
                      Get.back();
                      Future.delayed(500.milliseconds, () async {
                        controller.clearCardData();
                        controller.deleteCardApi();
                      });
                      Get.back();
                    },
                    child: Text(
                      no.tr,
                      style: AppTextStyle.medium20(
                        color:
                        isDarkMode()
                            ? AppColors.whiteColor
                            : AppColors.black0D0C0C,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 15.w),
                Expanded(
                  child: CommonButton(
                    buttonColor: AppColors.primaryPurple,
                    onPressed: () {
                      Get.back();
                      Future.delayed(500.milliseconds, () {
                        controller.clearCardData();
                        controller.onFrontChange(false);
                        controller.onBackChange(false);
                        controller.update();
                      });
                      Get.back();
                    },
                    child: Text(
                      yes.tr,
                      style: AppTextStyle.medium20(color: AppColors.whiteColor),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InkWell standardWidget({
    required String leadingIcon,
    required VoidCallback onTap,
    required String value,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [Image.asset(leadingIcon, height: 50, width: 50)]),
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

  Container frontGradingWidget({
    required String lrValue,
    required String tbValue,
    required String gradeValue,
    required ManualGradeController manualGradeController,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 15.w),
      color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      child: Column(
        children: [
          SizedBox(height: 10.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                frontScore.tr,
                style: AppTextStyle.medium20(
                  color:
                  isDarkMode()
                      ? AppColors.whiteColor
                      : AppColors.black0D0C0C,
                ),
              ),
              GestureDetector(
                onTap: () async {
                  await Get.to(
                        () => FullManualGradingPage(
                      selectedImage: manualGradeController.frontImage!,
                      isFront: true,
                      isUpdate: true,
                      onSave: () {},
                      initialLeft: manualGradeController.left,
                      initialRight: manualGradeController.right,
                      initialTop: manualGradeController.top,
                      initialBottom: manualGradeController.bottom,
                      initialOuterLeft: manualGradeController.outerLeft,
                      initialOuterRight: manualGradeController.outerRight,
                      initialOuterTop: manualGradeController.outerTop,
                      initialOuterBottom: manualGradeController.outerBottom,
                    ),
                  );
                  if (!mounted) return;
                  setState(() {
                    _frontImagePath = null;
                    _frontImageSize = null;
                  });
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPurple,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    edit.tr,
                    style: AppTextStyle.medium14(color: AppColors.whiteColor),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 15.h),
          gradeWidget(title: leftRight.tr, value: lrValue),
          Divider(
            color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
          ),
          gradeWidget(title: topBottom.tr, value: tbValue),
          Divider(
            color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
          ),

          // gradeWidget(title: grade.tr, value: gradeValue),
          if (manualGradeController.frontPasGrade != null) ...[
            standardWidget(
              leadingIcon: AppAssets.imgPsa,
              value: manualGradeController.frontPasGrade!,
              onTap: () {
                // Get.to(() => DetailView(grade: psa.tr), transition: Transition.rightToLeftWithFade);
              },
            ),
          ],
          if (manualGradeController.frontBeckettGrade != null) ...[
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              height: 2,
            ),
            standardWidget(
              leadingIcon: AppAssets.imgBeckett,

              onTap: () {
                // Get.to(() => DetailView(grade: beckett.tr), transition: Transition.rightToLeftWithFade);
              },
              value: manualGradeController.frontBeckettGrade!,
            ),
          ],
          if (manualGradeController.frontSgcGrade != null) ...[
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              height: 2,
            ),
            standardWidget(
              leadingIcon:
              isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,

              onTap: () {
                // Get.to(() => DetailView(grade: sgc.tr), transition: Transition.rightToLeftWithFade);
              },
              value: manualGradeController.frontSgcGrade!,
            ),
          ],

          // Divider(color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB, height: 2),
          // standardWidget(
          //   leadingIcon: AppAssets.imgBeckett,
          //
          //   onTap: () {
          //     // Get.to(() => DetailView(grade: beckett.tr), transition: Transition.rightToLeftWithFade);
          //   },
          // ),
          // Divider(color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB, height: 2),
          if (manualGradeController.frontCGCGrade != null) ...[
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              height: 2,
            ),
            standardWidget(
              leadingIcon: AppAssets.imgCgc,
              value: manualGradeController.frontCGCGrade!,
              onTap: () {
                // Get.to(() => DetailView(grade: cgc.tr), transition: Transition.rightToLeftWithFade);
              },
            ),
          ],

          // Divider(color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB, height: 2),
          // standardWidget(
          //   leadingIcon: isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,
          //
          //   onTap: () {
          //     // Get.to(() => DetailView(grade: sgc.tr), transition: Transition.rightToLeftWithFade);
          //   },
          // ),
          if (manualGradeController.frontTagGrade != null) ...[
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              height: 2,
            ),
            standardWidget(
              leadingIcon:
              isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
              value: manualGradeController.frontTagGrade!,
              onTap: () {
                // Get.to(() => DetailView(grade: tag.tr), transition: Transition.rightToLeftWithFade);
              },
            ),
          ],
          SizedBox(height: 20.h),

          // Grade Comparison Section
          _buildGradeComparisonSection(manualGradeController, false),

          SizedBox(height: 16.h),
          _buildDetailedGradeAnalysis(manualGradeController, false),

          SizedBox(height: 20.h),
        ],
      ),
    );
  }

  Container backGradingWidget({
    required String lrValue,
    required String tbValue,
    required String gradeValue,
    required ManualGradeController manualGradeController,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 15.w),
      color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      child: Column(
        children: [
          SizedBox(height: 10.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                backScore.tr,
                style: AppTextStyle.medium20(
                  color:
                  isDarkMode()
                      ? AppColors.whiteColor
                      : AppColors.black0D0C0C,
                ),
              ),
              manualGradeController.backImage != null
                  ? GestureDetector(
                onTap: () async {
                  await Get.to(
                        () => FullManualGradingPage(
                      selectedImage: manualGradeController.backImage!,
                      isFront: false,
                      isUpdate: true,
                      onSave: () {},
                      initialLeft: manualGradeController.leftBack,
                      initialRight: manualGradeController.rightBack,
                      initialTop: manualGradeController.topBack,
                      initialBottom: manualGradeController.bottomBack,
                      initialOuterLeft: manualGradeController.outerLeftBack,
                      initialOuterRight:
                      manualGradeController.outerRightBack,
                      initialOuterTop: manualGradeController.outerTopBack,
                      initialOuterBottom:
                      manualGradeController.outerBottomBack,
                    ),
                  );
                  if (!mounted) return;
                  setState(() {
                    _backImagePath = null;
                    _backImageSize = null;
                    currentTabIndex = 1;
                  });
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPurple,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    edit.tr,
                    style: AppTextStyle.medium14(
                      color: AppColors.whiteColor,
                    ),
                  ),
                ),
              )
                  : SizedBox(),
            ],
          ),
          SizedBox(height: 15.h),
          manualGradeController.backImage != null
              ? Column(
            children: [
              gradeWidget(title: leftRight.tr, value: lrValue),
              Divider(
                color:
                isDarkMode()
                    ? AppColors.grey2A2A2A
                    : AppColors.greyEBEBEB,
              ),
              gradeWidget(title: topBottom.tr, value: tbValue),

              // Divider(
              //   color:
              //       isDarkMode()
              //           ? AppColors.grey2A2A2A
              //           : AppColors.greyEBEBEB,
              // ),
              //  gradeWidget(title: grade.tr, value: gradeValue),
              if (manualGradeController.backPasGrade != null) ...[
                Divider(
                  color:
                  isDarkMode()
                      ? AppColors.grey2A2A2A
                      : AppColors.greyEBEBEB,
                ),
                standardWidget(
                  leadingIcon: AppAssets.imgPsa,
                  value: manualGradeController.backPasGrade!,
                  onTap: () {
                    // Get.to(() => DetailView(grade: psa.tr), transition: Transition.rightToLeftWithFade);
                  },
                ),
              ],
              if (manualGradeController.backBeckettGrade != null) ...[
                Divider(
                  color:
                  isDarkMode()
                      ? AppColors.grey2A2A2A
                      : AppColors.greyEBEBEB,
                  height: 2,
                ),
                standardWidget(
                  leadingIcon: AppAssets.imgBeckett,

                  onTap: () {
                    // Get.to(() => DetailView(grade: beckett.tr), transition: Transition.rightToLeftWithFade);
                  },
                  value: manualGradeController.backBeckettGrade!,
                ),
              ],
              if (manualGradeController.backSgcGrade != null) ...[
                Divider(
                  color:
                  isDarkMode()
                      ? AppColors.grey2A2A2A
                      : AppColors.greyEBEBEB,
                  height: 2,
                ),
                standardWidget(
                  leadingIcon: AppAssets.imgBeckett,

                  onTap: () {
                    // Get.to(() => DetailView(grade: beckett.tr), transition: Transition.rightToLeftWithFade);
                  },
                  value: manualGradeController.backSgcGrade!,
                ),
              ],
              // Divider(color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB, height: 2),
              // standardWidget(
              //   leadingIcon: AppAssets.imgBeckett,
              //
              //   onTap: () {
              //     // Get.to(() => DetailView(grade: beckett.tr), transition: Transition.rightToLeftWithFade);
              //   },
              // ),
              if (manualGradeController.backCGCGrade != null) ...[
                Divider(
                  color:
                  isDarkMode()
                      ? AppColors.grey2A2A2A
                      : AppColors.greyEBEBEB,
                  height: 2,
                ),
                standardWidget(
                  leadingIcon: AppAssets.imgCgc,
                  value: manualGradeController.backCGCGrade!,
                  onTap: () {
                    // Get.to(() => DetailView(grade: cgc.tr), transition: Transition.rightToLeftWithFade);
                  },
                ),
              ],
              // Divider(color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB, height: 2),
              // standardWidget(
              //   leadingIcon: isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,
              //
              //   onTap: () {
              //     // Get.to(() => DetailView(grade: sgc.tr), transition: Transition.rightToLeftWithFade);
              //   },
              // ),
              if (manualGradeController.backTagGrade != null) ...[
                Divider(
                  color:
                  isDarkMode()
                      ? AppColors.grey2A2A2A
                      : AppColors.greyEBEBEB,
                  height: 2,
                ),
                standardWidget(
                  value: manualGradeController.backTagGrade!,
                  leadingIcon:
                  isDarkMode()
                      ? AppAssets.imgTag
                      : AppAssets.imgTagBlack,
                  onTap: () {
                    // Get.to(() => DetailView(grade: tag.tr), transition: Transition.rightToLeftWithFade);
                  },
                ),
              ],
              SizedBox(height: 20.h),

              // Grade Comparison Section
              _buildGradeComparisonSection(manualGradeController, true),
              SizedBox(height: 16.h),
              _buildDetailedGradeAnalysis(manualGradeController, true),
              SizedBox(height: 20.h),
            ],
          )
              : Column(
            children: [
              Center(
                child: Column(
                  children: [
                    // SvgPicture.asset(
                    //   isDarkMode() ? AppAssets.icEmptyCollectionDark : AppAssets.icEmptyCollection,
                    //   height: 80.h,
                    // ),
                    SizedBox(height: 85.h),
                    Text(
                      uploadBackSide.tr,
                      style: AppTextStyle.medium18(
                        color:
                        isDarkMode()
                            ? AppColors.whiteColor
                            : AppColors.black0D0C0C,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      backSideDesc.tr,
                      textAlign: TextAlign.center,
                      style: AppTextStyle.medium14(
                        color: AppColors.grey9B9B9B,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget gradeWidget({required String title, required String value}) {
    return Container(
      color: Colors.transparent,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (title != grade.tr)
            Text(
              "$title:",
              style: AppTextStyle.medium20(color: AppColors.grey9B9B9B),
            ),
          if (title == grade.tr)
            Row(
              children: [
                Text(
                  "$title:",
                  style: AppTextStyle.medium20(color: AppColors.grey9B9B9B),
                ),
                SizedBox(width: 5.w),
                CompositedTransformTarget(
                  link: currentTabIndex == 1 ? _layerLinkBack : _layerLinkFront,
                  child: GestureDetector(
                    onTap: () {
                      Future.delayed(Duration(milliseconds: 10), () {
                        if (_overlayEntry == null) {
                          _showOverlay(
                            currentTabIndex == 1
                                ? _layerLinkBack
                                : _layerLinkFront,
                          );
                        } else {
                          _hideOverlay();
                        }
                      });
                    },
                    child: Tooltip(
                      message: "${determineStandards.tr} ${tapHere.tr}",
                      child: SvgPicture.asset(AppAssets.icInfo),
                    ),
                  ),
                ),
              ],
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

  Widget _overlayButton(String emoji) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
        shape: BoxShape.circle,
      ),
      // padding: EdgeInsets.all(5.r),
      child: SvgPicture.asset(emoji, height: arrowSize, width: arrowSize),
      // child: Text(emoji, style: TextStyle(fontSize: 22.h, color: Colors.white)),
    );
  }

  AlertDialog pickImageDialog({
    required VoidCallback onCameraTap,
    required VoidCallback onGalleryTap,
  }) {
    return AlertDialog(
      backgroundColor:
      isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
      insetPadding: EdgeInsets.zero,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onCameraTap,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      border: Border.all(
                        color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.borderColor,
                      ),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    padding: EdgeInsets.symmetric(
                      vertical: 20.h,
                      horizontal: 15.w,
                    ),

                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(AppAssets.icCamera),
                          SizedBox(height: 10.h),
                          Text(
                            takeAPhoto.tr,
                            textAlign: TextAlign.center,
                            style: AppTextStyle.medium20(
                              color:
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.black0D0C0C,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 20.w),
              Expanded(
                child: GestureDetector(
                  onTap: onGalleryTap,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      border: Border.all(
                        color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.borderColor,
                      ),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    padding: EdgeInsets.symmetric(
                      vertical: 20.h,
                      horizontal: 15.w,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(AppAssets.icGallery),
                          SizedBox(height: 10.h),
                          Text(
                            selectPhoto.tr,
                            textAlign: TextAlign.center,
                            style: AppTextStyle.medium20(
                              color:
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.black0D0C0C,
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
        ],
      ),
      // content: Container(
      //   decoration: BoxDecoration(
      //     borderRadius: BorderRadius.circular(14.r),
      //     color: AppColors.whiteColor,
      //   ),
      //   padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
      //   child: ,
      // ),
    );
  }

  PopupMenuButton<int> moreMenuWidget() {
    return PopupMenuButton<int>(
      color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.whiteColor,
      icon: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteFAFAFA,
          border: Border.all(
            color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
          ),
        ),
        padding: EdgeInsets.all(18.r),
        child: SvgPicture.asset(
          AppAssets.icMore,
          height: 20,
          width: 20,
          colorFilter: ColorFilter.mode(
            isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
            BlendMode.srcIn,
          ),
        ),
      ),
      padding: EdgeInsets.zero,
      menuPadding: EdgeInsets.zero,
      itemBuilder: (context) {
        return [
          PopupMenuItem(
            onTap: () async {
              await _scanFromPreview(isFront: currentTabIndex == 0);
            },
            child: Row(
              children: [
                SvgPicture.asset(
                  AppAssets.icGalleryWhite,
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(
                    isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
                    BlendMode.srcIn,
                  ),
                ),
                SizedBox(width: 10.w),
                Text(
                  uploadPhoto.tr,
                  style: AppTextStyle.medium16(
                    color:
                    isDarkMode()
                        ? AppColors.whiteColor
                        : AppColors.black0D0C0C,
                  ),
                ),
              ],
            ),
          ),
          // PopupMenuDivider(),
          // PopupMenuItem(
          //   onTap: () async {
          //     await Get.find<ManualGradeController>().scanPhoto(
          //       isFront: currentTabIndex == 0, // 0 = front, 1 = back
          //     );
          //   },
          //   child: Row(
          //     children: [
          //       SvgPicture.asset(
          //         AppAssets.icCameraWhite,
          //         width: 20,
          //         height: 20,
          //         colorFilter: ColorFilter.mode(
          //           isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
          //           BlendMode.srcIn,
          //         ),
          //       ),
          //       SizedBox(width: 10.w),
          //       Text(
          //         takePhoto.tr,
          //         style: AppTextStyle.medium16(color: isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C),
          //       ),
          //     ],
          //   ),
          // ),
        ];
      },
    );
  }

  LayoutBuilder _panel(
      ScrollController sc,
      ManualGradeController manualGradeController,
      ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          decoration: BoxDecoration(
            color: isDarkMode() ? AppColors.blackColor : AppColors.whiteColor,
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(15.r),
              topLeft: Radius.circular(15.r),
            ),
          ),
          child: Column(
            children: [
              Container(
                margin: EdgeInsets.only(top: 8.h, bottom: 8.h),
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color:
                  isDarkMode()
                      ? AppColors.grey888888
                      : AppColors.greyEBEBEB,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 15.w),
                    child: Container(
                      padding: EdgeInsets.all(5.r),
                      decoration: BoxDecoration(
                        color:
                        isDarkMode()
                            ? AppColors.black1E1E1E
                            : AppColors.greyF5F5F5,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: TabBar(
                        labelColor:
                        isDarkMode()
                            ? AppColors.black0D0C0C
                            : AppColors.whiteColor,
                        labelStyle: AppTextStyle.medium20(
                          color:
                          isDarkMode()
                              ? AppColors.black0D0C0C
                              : AppColors.whiteColor,
                        ),
                        splashBorderRadius: BorderRadius.circular(30),
                        indicatorWeight: 0.0,
                        dividerHeight: 0.0,
                        labelPadding: EdgeInsets.zero,
                        unselectedLabelColor:
                        isDarkMode()
                            ? AppColors.grey9B9B9B
                            : AppColors.black0D0C0C,
                        onTap: (value) async {
                          setState(() {
                            currentTabIndex = value;
                          });
                          if (value == 1) {
                            manualGradeController.onBackChange(true);
                            // if (manualGradeController.backImage == null) {
                            //   showDialog(
                            //     context: context,
                            //     barrierDismissible: true,
                            //     builder: (context) {
                            //       return pickImageDialog(
                            //         onCameraTap: () async {
                            //           Get.back();
                            //           await manualGradeController.pickImage(
                            //             source: ImageSource.camera,
                            //             isFront: false,
                            //           );
                            //         },
                            //         onGalleryTap: () async {
                            //           Get.back();
                            //           await manualGradeController.pickImage(
                            //             source: ImageSource.gallery,
                            //             isFront: false,
                            //           );
                            //         },
                            //       );
                            //     },
                            //   );
                            // }
                          } else {
                            manualGradeController.onFrontChange(true);
                          }
                        },
                        indicator: BoxDecoration(
                          color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.primaryPurple,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,

                        tabs: [
                          Tab(text: frontDetail.tr),
                          Tab(text: backDetail.tr),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  SizedBox(
                    height:
                    constraints.maxHeight -
                        120.h, // Dynamic height based on available space
                    child: TabBarView(
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildScrollableTabContent(
                          child: frontGradingWidget(
                            lrValue: manualGradeController.horizontalCentering,
                            tbValue: manualGradeController.verticalCentering,
                            gradeValue: manualGradeController.grading,
                            manualGradeController: manualGradeController,
                          ),
                          scrollController: sc,
                        ),

                        _buildScrollableTabContent(
                          child: backGradingWidget(
                            lrValue:
                            manualGradeController.horizontalCenteringBack,
                            tbValue:
                            manualGradeController.verticalCenteringBack,
                            gradeValue: manualGradeController.gradingBack,
                            manualGradeController: manualGradeController,
                          ),
                          scrollController: sc,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildScrollableTabContent({
    required Widget child,
    required ScrollController scrollController,
  }) {
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        // If the panel is not fully expanded, prevent inner scrolling
        if (panelController.isPanelOpen == false) {
          return true; // Prevent the scroll
        }
        return false; // Allow the scroll
      },

      child: Container(
        color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        child: SingleChildScrollView(
          controller: scrollController,
          physics: const ClampingScrollPhysics(),
          child: child,
        ),
      ),
    );
  }

  // Grade Comparison Section
  Widget _buildGradeComparisonSection(
      ManualGradeController controller,
      bool isBackTab,
      ) {
    final grades = _getAvailableGrades(controller, isBackTab);

    if (grades.isEmpty) {
      return Container(
        margin: EdgeInsets.symmetric(vertical: 10.h),
        padding: EdgeInsets.all(20.r),
        decoration: BoxDecoration(
          color: isDarkMode() ? AppColors.black1E1E1E : AppColors.greyF5F5F5,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
          ),
        ),
        child: Column(
          children: [
            Icon(Icons.bar_chart, color: AppColors.grey9B9B9B, size: 48),
            SizedBox(height: 12.h),
            Text(
              noGradesAvailable.tr,
              style: AppTextStyle.medium16(color: AppColors.grey9B9B9B),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              scanCardToSee.tr,
              style: AppTextStyle.regular14(color: AppColors.grey9B9B9B),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Container(
      margin: EdgeInsets.symmetric(vertical: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.bar_chart,
                  color: AppColors.primaryPurple,
                  size: 20,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      gradeComparisonChart.tr,
                      style: AppTextStyle.bold20(
                        color:
                        isDarkMode()
                            ? AppColors.whiteColor
                            : AppColors.black0D0C0C,
                      ),
                    ),
                    Text(
                      visualComparisonOfYourCardGrades.tr,
                      style: AppTextStyle.regular14(
                        color: AppColors.grey9B9B9B,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          // Chart Type Selector
          Row(
            children: [
              Expanded(
                child: _buildChartTypeButton(
                  title: barChart.tr,
                  icon: Icons.bar_chart,
                  isSelected: isBarChartSelected,
                  onTap: () {
                    setState(() {
                      isBarChartSelected = true;
                    });
                  },
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildChartTypeButton(
                  title: lineChart.tr,
                  icon: Icons.show_chart,
                  isSelected: !isBarChartSelected,
                  onTap: () {
                    setState(() {
                      isBarChartSelected = false;
                    });
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),

          // Visual Grade Comparison Chart
          SizedBox(
            height: 240.h,
            child:
            isBarChartSelected
                ? _buildGradeComparisonChart(grades)
                : _buildLineChart(grades),
          ),
        ],
      ),
    );
  }

  // Line Chart
  Widget _buildLineChart(List<Map<String, dynamic>> grades) {
    grades = GradeChartUtils.deduplicateByCompany(grades);
    if (grades.isEmpty) return SizedBox.shrink();

    // Prepare data for the line chart
    List<FlSpot> spots = [];
    List<String> companyNames = [];

    for (int i = 0; i < grades.length; i++) {
      final grade = grades[i];
      final double gradeValue = _parseGradeValue(grade['grade']);
      final String company = grade['company'] as String;

      companyNames.add(company);
      spots.add(FlSpot(i.toDouble(), gradeValue));
    }

    return Container(
      height: 240.h,
      decoration: BoxDecoration(
        color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
        ),
        boxShadow: [
          BoxShadow(
            color:
            isDarkMode()
                ? Colors.black.withValues(alpha: 0.1)
                : Colors.grey.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chart Title
          Row(
            children: [
              Icon(Icons.show_chart, color: AppColors.primaryPurple, size: 20),
              SizedBox(width: 8.w),
              Text(
                gradeTrend.tr,
                style: AppTextStyle.bold16(
                  color:
                  isDarkMode()
                      ? AppColors.whiteColor
                      : AppColors.black0D0C0C,
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          // Line Chart
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: 2,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                      strokeWidth: 0.5,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        if (!GradeChartUtils.shouldShowCompanyLabel(
                          value,
                          companyNames.length,
                        )) {
                          return const SizedBox.shrink();
                        }
                        final index = GradeChartUtils.companyLabelIndex(value);
                        return Padding(
                          padding: EdgeInsets.only(top: 8.h),
                          child: Text(
                            companyNames[index],
                            style: AppTextStyle.medium10(
                              color:
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.black0D0C0C,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30.w,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        return Text(
                          value.toInt().toString(),
                          style: AppTextStyle.regular10(
                            color: AppColors.grey9B9B9B,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border(
                    bottom: BorderSide(
                      color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                    ),
                    left: BorderSide(
                      color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                    ),
                  ),
                ),
                minX: 0,
                maxX: (grades.length - 1).toDouble(),
                minY: 0,
                maxY: 11,
                // Increased to provide buffer for overflow prevention
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppColors.primaryPurple,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: AppColors.primaryPurple,
                          strokeWidth: 2,
                          strokeColor:
                          isDarkMode()
                              ? AppColors.black1E1E1E
                              : AppColors.whiteColor,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.primaryPurple.withValues(alpha: 0.1),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    tooltipPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    tooltipMargin: 8,
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipColor: (group) {
                      // Get the company name and set color based on company
                      final companyName = companyNames[group.x.toInt()];

                      switch (companyName) {
                        case 'PSA':
                          return Colors.blue.withValues(alpha: 0.95);
                        case 'BKT':
                          return Colors.orange.withValues(alpha: 0.95);
                        case 'SGC':
                          return Colors.green.withValues(alpha: 0.95);
                        case 'CGC':
                          return const Color(0xFF1F5BFF).withValues(alpha: 0.95);
                        case 'TAG':
                          return Colors.red.withValues(alpha: 0.95);
                        default:
                          return AppColors.primaryPurple.withValues(
                            alpha: 0.95,
                          );
                      }
                    },
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((touchedSpot) {
                        final companyName = companyNames[touchedSpot.x.toInt()];
                        final gradeValue =
                        grades[touchedSpot.x.toInt()]['grade'];
                        return LineTooltipItem(
                          '$companyName: $gradeValue',
                          TextStyle(
                            color: AppColors.whiteColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            shadows: [
                              Shadow(
                                offset: Offset(0, 1),
                                blurRadius: 2,
                                color: Colors.black.withValues(alpha: 0.3),
                              ),
                            ],
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Visual Grade Comparison Chart
  Widget _buildGradeComparisonChart(List<Map<String, dynamic>> grades) {
    grades = GradeChartUtils.deduplicateByCompany(grades);
    if (grades.isEmpty) return SizedBox.shrink();

    // Prepare data for the chart
    List<BarChartGroupData> barGroups = [];
    List<String> companyNames = [];

    // Find the maximum grade value to set appropriate chart bounds
    double maxGradeValue = 0.0;
    for (int i = 0; i < grades.length; i++) {
      final grade = grades[i];
      final double gradeValue = _parseGradeValue(grade['grade']);
      if (gradeValue > maxGradeValue) {
        maxGradeValue = gradeValue;
      }
    }

    // Set chart max Y to be slightly higher than the maximum grade value
    // Add buffer space to prevent overflow when grade is 10
    final double chartMaxY = (maxGradeValue + 1.2).clamp(5.0, 15.0);

    for (int i = 0; i < grades.length; i++) {
      final grade = grades[i];
      final double gradeValue = _parseGradeValue(grade['grade']);
      final Color color = grade['color'] as Color;
      final String company = grade['company'] as String;

      companyNames.add(company);

      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: gradeValue,
              color: color,
              width: 12.w,
              // Thinner bar to prevent overflow
              borderRadius: BorderRadius.circular(2.r),
              // Less rounding
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: chartMaxY,
                color:
                isDarkMode()
                    ? AppColors.purpleE8B4F3
                    : AppColors.greyF5F5F5,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 240.h,
      decoration: BoxDecoration(
        color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
        ),
        boxShadow: [
          BoxShadow(
            color:
            isDarkMode()
                ? Colors.black.withValues(alpha: 0.1)
                : Colors.grey.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chart Title
          Row(
            children: [
              Icon(Icons.bar_chart, color: AppColors.primaryPurple, size: 20),
              SizedBox(width: 8.w),
              Text(
                "Grade Comparison",
                style: AppTextStyle.bold16(
                  color:
                  isDarkMode()
                      ? AppColors.whiteColor
                      : AppColors.black0D0C0C,
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          // Chart
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: 8.w,
                right: 8.w,
                top: 12.h,
                bottom: 8.h,
              ),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: chartMaxY,
                  minY: 0,
                  groupsSpace: 24.w,
                  // Increased spacing between groups
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (group) {
                        // Get the company name and set color based on company
                        final companyName = companyNames[group.x.toInt()];

                        switch (companyName) {
                          case 'PSA':
                            return Colors.blue.withValues(alpha: 0.95);
                          case 'BKT':
                            return Colors.orange.withValues(alpha: 0.95);
                          case 'SGC':
                            return Colors.green.withValues(alpha: 0.95);
                          case 'CGC':
                            return const Color(0xFF1F5BFF).withValues(alpha: 0.95);
                          case 'TAG':
                            return Colors.red.withValues(alpha: 0.95);
                          default:
                            return AppColors.primaryPurple.withValues(
                              alpha: 0.95,
                            );
                        }
                      },
                      tooltipPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      tooltipMargin: 8,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${companyNames[group.x]}: ${grades[group.x]['grade']}',
                          TextStyle(
                            color: AppColors.whiteColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            shadows: [
                              Shadow(
                                offset: Offset(0, 1),
                                blurRadius: 2,
                                color: Colors.black.withValues(alpha: 0.3),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          if (!GradeChartUtils.shouldShowCompanyLabel(
                            value,
                            companyNames.length,
                          )) {
                            return const SizedBox.shrink();
                          }
                          final index = GradeChartUtils.companyLabelIndex(
                            value,
                          );
                          return Padding(
                            padding: EdgeInsets.only(top: 8.h),
                            child: Text(
                              companyNames[index],
                              style: AppTextStyle.medium10(
                                color:
                                isDarkMode()
                                    ? AppColors.whiteColor
                                    : AppColors.black0D0C0C,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 35.w, // Increased reserved space
                        getTitlesWidget: (double value, TitleMeta meta) {
                          // Show values at appropriate intervals
                          if (value == 0 ||
                              value == chartMaxY / 2 ||
                              value == chartMaxY) {
                            return Text(
                              value.toStringAsFixed(1),
                              style: AppTextStyle.regular10(
                                color: AppColors.grey9B9B9B,
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      bottom: BorderSide(
                        color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                      ),
                      left: BorderSide(
                        color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                      ),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    horizontalInterval: 2,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                        strokeWidth: 0.5,
                      );
                    },
                  ),
                  barGroups: barGroups,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Chart Type Button
  Widget _buildChartTypeButton({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
        decoration: BoxDecoration(
          color:
          isSelected
              ? AppColors.primaryPurple
              : (isDarkMode()
              ? AppColors.grey2A2A2A
              : AppColors.greyF5F5F5),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color:
            isSelected
                ? AppColors.primaryPurple
                : (isDarkMode()
                ? AppColors.grey2A2A2A
                : AppColors.greyEBEBEB),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color:
              isSelected
                  ? AppColors.primaryPurple.withValues(alpha: 0.3)
                  : Colors.transparent,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color:
              isSelected
                  ? AppColors.whiteColor
                  : (isDarkMode()
                  ? AppColors.whiteColor
                  : AppColors.black0D0C0C),
            ),
            SizedBox(width: 8.w),
            Text(
              title,
              style: AppTextStyle.medium14(
                color:
                isSelected
                    ? AppColors.whiteColor
                    : (isDarkMode()
                    ? AppColors.whiteColor
                    : AppColors.black0D0C0C),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Detailed Grade Analysis
  Widget _buildDetailedGradeAnalysis(
      ManualGradeController controller,
      bool isBackTab,
      ) {
    final grades = _getAvailableGrades(controller, isBackTab);

    if (grades.isEmpty) {
      return Container(
        padding: EdgeInsets.all(20.r),
        decoration: BoxDecoration(
          color: isDarkMode() ? AppColors.black1E1E1E : AppColors.greyF5F5F5,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
          ),
        ),
        child: Column(
          children: [
            Icon(Icons.info_outline, color: AppColors.grey9B9B9B, size: 32),
            SizedBox(height: 8.h),
            Text(
              "No grades available",
              style: AppTextStyle.medium16(color: AppColors.grey9B9B9B),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
        ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: AppColors.primaryPurple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12.r),
                topRight: Radius.circular(12.r),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.analytics, color: AppColors.primaryPurple, size: 20),
                SizedBox(width: 8.w),
                Text(
                  gradeAnalysis.tr,
                  style: AppTextStyle.bold16(color: AppColors.primaryPurple),
                ),
              ],
            ),
          ),

          // Grade List
          ...grades.map((grade) => _buildGradeAnalysisItem(grade)),
        ],
      ),
    );
  }

  // Get available grades
  List<Map<String, dynamic>> _getAvailableGrades(
      ManualGradeController controller,
      bool isBackTab,
      ) {
    final grades = <Map<String, dynamic>>[];

    if (!isBackTab) {
      if (GradeChartUtils.isValidGradeValue(controller.frontPasGrade)) {
        grades.add({
          'company': 'PSA',
          'grade': controller.frontPasGrade!,
          'logo': AppAssets.imgPsa,
          'color': Colors.blue,
        });
      }
      if (GradeChartUtils.isValidGradeValue(controller.frontBeckettGrade)) {
        grades.add({
          'company': 'BKT',
          'grade': controller.frontBeckettGrade!,
          'logo': AppAssets.imgBeckett,
          'color': Colors.orange,
        });
      }
      if (GradeChartUtils.isValidGradeValue(controller.frontSgcGrade)) {
        grades.add({
          'company': 'SGC',
          'grade': controller.frontSgcGrade!,
          'logo': isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,
          'color': Colors.green,
        });
      }
      if (GradeChartUtils.isValidGradeValue(controller.frontCGCGrade)) {
        grades.add({
          'company': 'CGC',
          'grade': controller.frontCGCGrade!,
          'logo': AppAssets.imgCgc,
          'color': const Color(0xFF1F5BFF),
        });
      }
      if (GradeChartUtils.isValidGradeValue(controller.frontTagGrade)) {
        grades.add({
          'company': 'TAG',
          'grade': controller.frontTagGrade!,
          'logo': isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
          'color': Colors.red,
        });
      }
    } else {
      if (GradeChartUtils.isValidGradeValue(controller.backPasGrade)) {
        grades.add({
          'company': 'PSA',
          'grade': controller.backPasGrade!,
          'logo': AppAssets.imgPsa,
          'color': Colors.blue,
        });
      }
      if (GradeChartUtils.isValidGradeValue(controller.backBeckettGrade)) {
        grades.add({
          'company': 'BKT',
          'grade': controller.backBeckettGrade!,
          'logo': AppAssets.imgBeckett,
          'color': Colors.orange,
        });
      }
      if (GradeChartUtils.isValidGradeValue(controller.backSgcGrade)) {
        grades.add({
          'company': 'SGC',
          'grade': controller.backSgcGrade!,
          'logo': isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,
          'color': Colors.green,
        });
      }
      if (GradeChartUtils.isValidGradeValue(controller.backCGCGrade)) {
        grades.add({
          'company': 'CGC',
          'grade': controller.backCGCGrade!,
          'logo': AppAssets.imgCgc,
          'color': const Color(0xFF1F5BFF),
        });
      }
      if (GradeChartUtils.isValidGradeValue(controller.backTagGrade)) {
        grades.add({
          'company': 'TAG',
          'grade': controller.backTagGrade!,
          'logo': isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
          'color': Colors.red,
        });
      }
    }

    return GradeChartUtils.deduplicateByCompany(grades);
  }

  // Grade Analysis Item
  Widget _buildGradeAnalysisItem(Map<String, dynamic> grade) {
    final Color color = grade['color'] as Color;
    final String company = grade['company'] as String;
    final String gradeValue = grade['grade'] as String;
    final String logo = grade['logo'] as String;

    // Parse grade value for comparison
    final gradeNumber = _parseGradeValue(gradeValue);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.r, vertical: 10.r),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          // Company Logo
          Container(
            height: 35.h,
            width: 35.w,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Padding(
              padding: EdgeInsets.all(4.r),
              child: Image.asset(logo),
            ),
          ),
          SizedBox(width: 12.w),

          // Company and Grade Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  company,
                  style: AppTextStyle.bold16(
                    color:
                    isDarkMode()
                        ? AppColors.whiteColor
                        : AppColors.black0D0C0C,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  gradeValue,
                  style: AppTextStyle.medium14(
                    color: color,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),

          // Grade Quality Indicator
          _buildGradeQualityIndicator(gradeNumber),
        ],
      ),
    );
  }

  // Parse grade value to number for comparison
  double _parseGradeValue(String gradeValue) {
    try {
      // Find the first number (integer or decimal) in the string
      final match = RegExp(r'\d+(\.\d+)?').firstMatch(gradeValue);
      if (match != null) {
        double parsedValue = double.tryParse(match.group(0)!) ?? 0.0;

        // If the parsed value is 10 (maximum chart value), reduce it slightly to prevent overflow
        if (parsedValue >= 10.0) {
          parsedValue = 9.9; // Set to slightly below max to prevent overflow
        }

        return parsedValue;
      }
      return 0.0;
    } catch (e) {
      return 0.0;
    }
  }

  // Grade Quality Indicator
  Widget _buildGradeQualityIndicator(double gradeNumber) {
    Color indicatorColor;
    IconData indicatorIcon;
    String qualityText;

    if (gradeNumber >= 9.5) {
      indicatorColor = Colors.green;
      indicatorIcon = Icons.star;
      qualityText = "Excellent";
    } else if (gradeNumber >= 8.0) {
      indicatorColor = Colors.blue;
      indicatorIcon = Icons.star_half;
      qualityText = "Very Good";
    } else if (gradeNumber >= 6.0) {
      indicatorColor = Colors.orange;
      indicatorIcon = Icons.star_border;
      qualityText = "Good";
    } else {
      indicatorColor = Colors.red;
      indicatorIcon = Icons.star_border;
      qualityText = "Fair";
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.r, vertical: 4.r),
      decoration: BoxDecoration(
        color: indicatorColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: indicatorColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(indicatorIcon, color: indicatorColor, size: 14),
          SizedBox(width: 4.w),
          Text(
            qualityText,
            style: AppTextStyle.medium12(color: indicatorColor),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // Clean up any resources
    super.dispose();
  }
}

class DiagonalGridPainter extends CustomPainter {
  final double outerLeft;
  final double outerRight;
  final double outerTop;
  final double outerBottom;

  final double innerLeft;
  final double innerRight;
  final double innerTop;
  final double innerBottom;

  DiagonalGridPainter({
    required this.outerLeft,
    required this.outerRight,
    required this.outerTop,
    required this.outerBottom,
    required this.innerLeft,
    required this.innerRight,
    required this.innerTop,
    required this.innerBottom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
    Paint()
      ..color = AppColors.primaryPurple
      ..strokeWidth = 2;

    double step = 15;

    // Outer rect boundaries
    double leftX = outerLeft;
    double topY = outerTop;
    double rightX = size.width - outerRight;
    double bottomY = size.height - outerBottom;

    // Inner rect boundaries
    double innerLeftX = innerLeft;
    double innerTopY = innerTop;
    double innerRightX = size.width - innerRight;
    double innerBottomY = size.height - innerBottom;

    // Create paths
    Path outerPath =
    Path()..addRect(Rect.fromLTRB(leftX, topY, rightX, bottomY));

    Path innerPath =
    Path()..addRect(
      Rect.fromLTRB(innerLeftX, innerTopY, innerRightX, innerBottomY),
    );

    // Create a path that excludes the inner rectangle
    Path gridPath = Path.combine(
      PathOperation.difference,
      outerPath,
      innerPath,
    );

    // Clip to the ring area (between outer and inner)
    canvas.save();
    canvas.clipPath(gridPath);

    // Draw diagonal lines inside the clipped area
    for (double i = -size.height; i < size.width; i += step) {
      canvas.drawLine(
        Offset(i, size.height),
        Offset(i + size.height, 0),
        paint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
