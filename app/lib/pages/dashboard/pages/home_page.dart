import 'dart:async';
import 'dart:io';

import 'package:card_centering/adhelper/adwidget/banner_ad_widget.dart';
import 'package:card_centering/apptheme/app_assets.dart';
import 'package:card_centering/widgets/ccg_card_art.dart';
import 'package:card_centering/apptheme/app_extension.dart';
import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/apptheme/app_textstyle.dart';
import 'package:card_centering/controllers/authcontroller/auth_controller.dart';

import 'package:card_centering/controllers/dashboardcontrollers/home_controller.dart';
import 'package:card_centering/controllers/dashboardcontrollers/manual_grade_controller.dart';
import 'package:card_centering/controllers/iapcontroller/iap_controller.dart';
import 'package:card_centering/pages/authscreens/auth_screen.dart';
import 'package:card_centering/pages/dashboard/pages/standardmodule/preview_card_image.dart';
import 'package:card_centering/pages/onboardscreen/card_scanning_guide_page.dart';
import 'package:card_centering/prefmanage/pref_manage.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:card_centering/apptheme/app_utils.dart' show useGuestScan;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sliding_up_panel_custom/sliding_up_panel_custom.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../adhelper/ad_service.dart';
import '../../../apptheme/app_colors.dart';
import '../../../apptheme/app_constants.dart';
import '../../../controllers/dashboardcontrollers/dashboard_controller.dart';
import '../../../model/collectionmodel/collection_list_model.dart';
import '../../../widgets/common_button.dart';
import '../../../widgets/common_textfield.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/shimmer_widget.dart';
import 'drawerscreen/full_screen_manual_grading.dart';
import 'paywallscreen/paywall_screen.dart';
import 'standardmodule/standard_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Timer? _debounce;
  bool isBackDetailsClicked = false;
  bool isBarChartSelected = true; // Track chart type selection

  final scrollController = ScrollController();
  PanelController panelController = PanelController();
  final LayerLink _layerLinkFront = LayerLink();
  final LayerLink _layerLinkBack = LayerLink();
  OverlayEntry? _overlayEntry;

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
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ensure overlay is properly managed when dependencies change
    if (_overlayEntry != null && !mounted) {
      _hideOverlay();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    scrollController.dispose();
    panelController.dispose();
    _hideOverlay(); // Ensure overlay is removed on dispose
    super.dispose();
  }

  final manualGradeController = Get.put(ManualGradeController());

  @override
  Widget build(BuildContext context) {
    Get.put(HomeController(), permanent: true);
    return GetBuilder<DashboardController>(
      builder: (dashboardController) {
        return GetBuilder<ManualGradeController>(
          builder: (manualGradeController) {
            return GetBuilder<HomeController>(
              builder: (controller) {
                if (dashboardController.isScanned == true) {
                  return DefaultTabController(
                    length: 2,
                    child: Scaffold(
                      appBar: AppBar(
                        elevation: 0,
                        toolbarHeight: 80.h,
                        leading: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            GestureDetector(
                              onTap: () {
                                if (controller.isApiCompleted.value == false) {
                                  // Show confirmation dialog to stop current process
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      return AlertDialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16.r,
                                          ),
                                        ),
                                        backgroundColor:
                                            isDarkMode()
                                                ? AppColors.black1E1E1E
                                                : AppColors.whiteColor,
                                        contentPadding: EdgeInsets.zero,
                                        content: Container(
                                          width: double.maxFinite,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              16.r,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: 0.1,
                                                ),
                                                blurRadius: 15,
                                                offset: Offset(0, 8),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // Header
                                              Container(
                                                padding: EdgeInsets.all(20.r),
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topLeft,
                                                    end: Alignment.bottomRight,
                                                    colors: [
                                                      Colors.orange,
                                                      Colors.orange.withValues(
                                                        alpha: 0.7,
                                                      ),
                                                      Colors.orange.withValues(
                                                        alpha: 0.9,
                                                      ),
                                                    ],
                                                    stops: [0.0, 0.5, 1.0],
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.only(
                                                        topLeft:
                                                            Radius.circular(
                                                              16.r,
                                                            ),
                                                        topRight:
                                                            Radius.circular(
                                                              16.r,
                                                            ),
                                                      ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .warning_amber_rounded,
                                                      color: Colors.white,
                                                      size: 24.r,
                                                    ),
                                                    SizedBox(width: 12.w),
                                                    Expanded(
                                                      child: Text(
                                                        "Stop Current Process",
                                                        style:
                                                            AppTextStyle.semiBold20(
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              // Content
                                              Padding(
                                                padding: EdgeInsets.all(20.r),
                                                child: Column(
                                                  children: [
                                                    Text(
                                                      "Are you sure you want to stop the current scanning process?",
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: AppTextStyle.medium16(
                                                        color:
                                                            isDarkMode()
                                                                ? AppColors
                                                                    .whiteColor
                                                                : AppColors
                                                                    .black0D0C0C,
                                                      ),
                                                    ),
                                                    SizedBox(height: 20.h),
                                                    Text(
                                                      "This action will cancel the current operation and clear all data.",
                                                      textAlign:
                                                          TextAlign.center,
                                                      style:
                                                          AppTextStyle.regular14(
                                                            color:
                                                                AppColors
                                                                    .grey9B9B9B,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              // Buttons
                                              Padding(
                                                padding: EdgeInsets.all(20.r),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: CommonButton(
                                                        buttonColor:
                                                            isDarkMode()
                                                                ? AppColors
                                                                    .grey2A2A2A
                                                                : AppColors
                                                                    .greyEFEFEF,
                                                        onPressed: () {
                                                          Get.back(); // Close dialog
                                                        },
                                                        child: Text(
                                                          "No",
                                                          style: AppTextStyle.medium18(
                                                            color:
                                                                isDarkMode()
                                                                    ? AppColors
                                                                        .whiteColor
                                                                    : AppColors
                                                                        .black0D0C0C,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    SizedBox(width: 15.w),
                                                    Expanded(
                                                      child: CommonButton(
                                                        buttonColor:
                                                            AppColors
                                                                .primaryPurple,
                                                        onPressed: () {
                                                          Get.back(); // Close dialog
                                                          // Cancel all ongoing API processes first
                                                          Get.find<
                                                                HomeController
                                                              >()
                                                              .cancelAllProcesses();
                                                          // Stop all current processes and clear data
                                                          Get.find<
                                                                HomeController
                                                              >()
                                                              .clearCardData();
                                                          Get.find<
                                                                DashboardController
                                                              >()
                                                              .setScanStatus(
                                                                false,
                                                              );
                                                          Get.find<
                                                                HomeController
                                                              >()
                                                              .onFrontChange(
                                                                false,
                                                              );
                                                          Get.find<
                                                                HomeController
                                                              >()
                                                              .onBackChange(
                                                                false,
                                                              );
                                                          Get.find<
                                                                HomeController
                                                              >()
                                                              .favCardData = null;
                                                          Get.find<
                                                                HomeController
                                                              >()
                                                              .scannedCardName = '';
                                                          Get.find<
                                                                HomeController
                                                              >()
                                                              .selectedCard = '';
                                                          Get.find<
                                                                HomeController
                                                              >()
                                                              .selectedCardId = '';
                                                          Get.find<
                                                                HomeController
                                                              >()
                                                              .update();
                                                        },
                                                        child: Text(
                                                          "Yes",
                                                          style: AppTextStyle.medium18(
                                                            color:
                                                                AppColors
                                                                    .whiteColor,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                } else {
                                  Get.find<HomeController>().clearCardData();
                                  Get.find<DashboardController>().setScanStatus(
                                    false,
                                  );
                                  Get.find<HomeController>().onFrontChange(
                                    false,
                                  );
                                  Get.find<HomeController>().onBackChange(
                                    false,
                                  );
                                  Get.find<HomeController>().favCardData = null;
                                  Get.find<HomeController>().scannedCardName =
                                      '';
                                  Get.find<HomeController>().selectedCard = '';
                                  Get.find<HomeController>().selectedCardId =
                                      '';
                                  Get.find<HomeController>().update();
                                }

                                // showDialog(
                                //   context: context,
                                //   builder: (context) {
                                //     return showSavePopup();
                                //   },
                                // );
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
                          StreamBuilder(
                            stream: controller.isApiCompleted.stream,
                            builder: (context, snapshot) {
                              return Row(
                                children: [
                                  if (controller.isApiCompleted.value ==
                                      true) ...[
                                    GestureDetector(
                                      onTap: () async {
                                        PermissionStatus permissionStatus;
                                        AndroidDeviceInfo androidInfo =
                                            await DeviceInfoPlugin()
                                                .androidInfo;

                                        if (Platform.isAndroid) {
                                          if (androidInfo.version.sdkInt >=
                                              33) {
                                            permissionStatus =
                                                await Permission.photos
                                                    .request();
                                            if (!permissionStatus.isGranted) {
                                              Get.snackbar(
                                                permissionRequired.tr,
                                                photosPermissionRequired.tr,
                                              );
                                              await askPermission(
                                                Permission.photos,
                                                photos.tr,
                                                true,
                                              );
                                            } else {
                                              if (controller.frontImage !=
                                                      null &&
                                                  controller.isFront.value) {
                                                await controller.downloadImage(
                                                  imageUrl:
                                                      controller
                                                          .cardGradingData
                                                          ?.records
                                                          ?.first
                                                          .fullUrlCard ??
                                                      '',
                                                );
                                              } else {
                                                if (controller.backImage !=
                                                        null &&
                                                    controller.isBack.value) {
                                                  await controller.downloadImage(
                                                    imageUrl:
                                                        controller
                                                            .backCardGradingData
                                                            ?.records
                                                            ?.first
                                                            .fullUrlCard ??
                                                        '',
                                                  );
                                                }
                                              }
                                            }
                                          } else {
                                            permissionStatus =
                                                await Permission.storage
                                                    .request();
                                            if (!permissionStatus.isGranted) {
                                              Get.snackbar(
                                                permissionRequired.tr,
                                                "Storage permission is required to save the image.",
                                              );
                                              await askPermission(
                                                Permission.storage,
                                                photos.tr,
                                                true,
                                              );
                                            } else {
                                              if (controller.frontImage !=
                                                      null &&
                                                  controller.isFront.value) {
                                                await controller.downloadImage(
                                                  imageUrl:
                                                      controller
                                                          .cardGradingData
                                                          ?.records
                                                          ?.first
                                                          .fullUrlCard ??
                                                      '',
                                                );
                                              } else {
                                                if (controller.backImage !=
                                                        null &&
                                                    controller.isBack.value) {
                                                  await controller.downloadImage(
                                                    imageUrl:
                                                        controller
                                                            .backCardGradingData
                                                            ?.records
                                                            ?.first
                                                            .fullUrlCard ??
                                                        '',
                                                  );
                                                } else {
                                                  showToast(
                                                    message:
                                                        "Scan back side image first",
                                                  );
                                                }
                                              }
                                            }
                                          }
                                        }
                                      },
                                      child: Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color:
                                                isDarkMode()
                                                    ? AppColors.grey2A2A2A
                                                    : AppColors.greyEBEBEB,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            50.r,
                                          ),
                                          color:
                                              isDarkMode()
                                                  ? AppColors.black1E1E1E
                                                  : AppColors.whiteColor,
                                        ),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 12.w,
                                          vertical: 10.h,
                                        ),
                                        child: Text(
                                          download.tr,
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
                                    GetBuilder<HomeController>(
                                      builder:
                                          (controller) => GestureDetector(
                                            onTap: () async {
                                              if (controller
                                                      .isFavLoader
                                                      .value ==
                                                  false) {
                                                await controller
                                                    .favoriteCardApi();
                                              }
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
                                                          : AppColors
                                                              .greyEBEBEB,
                                                ),
                                              ),
                                              padding: EdgeInsets.all(10.r),
                                              child: SvgPicture.asset(
                                                controller
                                                            .favCardData
                                                            ?.isFavorite ==
                                                        true
                                                    ? AppAssets.icFavFilled
                                                    : AppAssets.icFavorite,
                                                height: 20,
                                                width: 20,
                                                colorFilter: ColorFilter.mode(
                                                  controller
                                                              .favCardData
                                                              ?.isFavorite ==
                                                          true
                                                      ? AppColors.primaryPurple
                                                      : isDarkMode()
                                                      ? AppColors.whiteColor
                                                      : AppColors.black0D0C0C,
                                                  BlendMode.srcIn,
                                                ),
                                              ),
                                            ),
                                          ),
                                    ),
                                    SizedBox(width: 15.w),
                                    GetBuilder<HomeController>(
                                      builder: (homeController) {
                                        return GestureDetector(
                                          onTap: () {
                                            AdService.showInterstitialAd(
                                              afterAd: () {
                                                homeController
                                                    .onTapAddToCollection(
                                                      context,
                                                    );
                                              },
                                              adLabel:
                                                  addToCollectionIntertitalAd,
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
                                            padding: EdgeInsets.all(10.r),

                                            child: Icon(
                                              CupertinoIcons.bookmark,
                                              size: 20,
                                              color:
                                                  isDarkMode()
                                                      ? AppColors.whiteColor
                                                      : AppColors.black0D0C0C,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    SizedBox(width: 15.w),
                                    GetBuilder<HomeController>(
                                      builder: (homeController) {
                                        return GestureDetector(
                                          behavior: HitTestBehavior.translucent,
                                          onTap: () {
                                            if (controller.isFront.value) {
                                              if (controller.frontImage !=
                                                  null) {
                                                Get.to(
                                                  () => FullManualGradingPage(
                                                    selectedImage:
                                                        controller.frontImage!,
                                                    isFront: true,
                                                    isUpdate: true,
                                                    onSave: () {
                                                      homeController
                                                          .enableManualGradingToggle(
                                                            true,
                                                          );
                                                    },
                                                    // Pass current values for editing
                                                    initialLeft:
                                                        manualGradeController
                                                            .left,
                                                    initialRight:
                                                        manualGradeController
                                                            .right,
                                                    initialTop:
                                                        manualGradeController
                                                            .top,
                                                    initialBottom:
                                                        manualGradeController
                                                            .bottom,
                                                    initialOuterLeft:
                                                        manualGradeController
                                                            .outerLeft,
                                                    initialOuterRight:
                                                        manualGradeController
                                                            .outerRight,
                                                    initialOuterTop:
                                                        manualGradeController
                                                            .outerTop,
                                                    initialOuterBottom:
                                                        manualGradeController
                                                            .outerBottom,
                                                  ),
                                                );
                                              }
                                            } else {
                                              if (controller.backImage !=
                                                  null) {
                                                Get.to(
                                                  () => FullManualGradingPage(
                                                    selectedImage:
                                                        controller.backImage!,
                                                    isFront: false,
                                                    onSave: () {
                                                      homeController
                                                          .enableManualGradingToggle(
                                                            false,
                                                          );
                                                    },
                                                    // Pass current values for editing
                                                    initialLeft:
                                                        manualGradeController
                                                            .leftBack,
                                                    initialRight:
                                                        manualGradeController
                                                            .rightBack,
                                                    initialTop:
                                                        manualGradeController
                                                            .topBack,
                                                    initialBottom:
                                                        manualGradeController
                                                            .bottomBack,
                                                    initialOuterLeft:
                                                        manualGradeController
                                                            .outerLeftBack,
                                                    initialOuterRight:
                                                        manualGradeController
                                                            .outerRightBack,
                                                    initialOuterTop:
                                                        manualGradeController
                                                            .outerTopBack,
                                                    initialOuterBottom:
                                                        manualGradeController
                                                            .outerBottomBack,
                                                  ),
                                                );
                                              }
                                            }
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
                                            padding: EdgeInsets.all(10.r),

                                            child: SvgPicture.asset(
                                              height: 20,
                                              width: 20,
                                              AppAssets.icManualGrade,
                                              colorFilter: ColorFilter.mode(
                                                isDarkMode()
                                                    ? AppColors.whiteColor
                                                    : AppColors.black0D0C0C,
                                                BlendMode.srcIn,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    SizedBox(width: 15.w),
                                  ],
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                      body: GetBuilder<HomeController>(
                        builder:
                            (homeController) => Obx(
                              () =>
                                  homeController.isApiCompleted.value == false
                                      ? /*showScanCardShimmer()*/ Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                              height: 100,
                                              width: 100,
                                              child: Obx(
                                                () => CircularPercentIndicator(
                                                  radius: 50.r,
                                                  center: Text(
                                                    "${homeController.percentage.value}%",
                                                    style: AppTextStyle.medium20(
                                                      color:
                                                          isDarkMode()
                                                              ? AppColors
                                                                  .whiteColor
                                                              : AppColors
                                                                  .black0D0C0C,
                                                    ),
                                                  ),
                                                  progressColor:
                                                      AppColors.primaryPurple,
                                                  backgroundColor:
                                                      AppColors.grey9B9B9B,
                                                  lineWidth: 10,
                                                  percent:
                                                      (homeController
                                                              .percentage
                                                              .value /
                                                          100),
                                                ),
                                              ),
                                            ),
                                            SizedBox(height: 15.h),
                                            Text(
                                              processing.tr,
                                              style: AppTextStyle.medium20(
                                                color:
                                                    isDarkMode()
                                                        ? AppColors.whiteColor
                                                        : AppColors.black0D0C0C,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                      : Stack(
                                        children: [
                                          SlidingUpPanel(
                                            key: const ValueKey("slidingPanel"),
                                            controller: panelController,
                                            panelBuilder:
                                                (sc) =>
                                                    _panel(sc, homeController),
                                            options: SlidingUpPanelOptions(
                                              parallaxEnabled: true,
                                              parallaxOffset: 0.5,
                                              borderRadius: BorderRadius.only(
                                                topLeft: Radius.circular(18.0),
                                                topRight: Radius.circular(18.0),
                                              ),
                                              initialMinHeight: 300.h,
                                              initialMaxHeight:
                                                  MediaQuery.of(
                                                    context,
                                                  ).size.height *
                                                  0.8,
                                              isDraggable: true,
                                              backdropEnabled: false,
                                              backdropOpacity: 0.0,
                                            ),
                                            body: Obx(
                                              () => Center(
                                                child: Column(
                                                  children: [
                                                    if (homeController
                                                                .frontImage !=
                                                            null &&
                                                        homeController
                                                            .isFront
                                                            .value)
                                                      InkWell(
                                                        onTap: () {
                                                          Get.to(
                                                            () => ImagePreviewScreen(
                                                              type: 'file',
                                                              imagePath:
                                                                  homeController
                                                                      .frontImage!
                                                                      .path,
                                                            ),
                                                          );
                                                        },
                                                        child: Container(
                                                          height: 350.h,
                                                          width: 250.w,
                                                          decoration: BoxDecoration(
                                                            color:
                                                                Colors
                                                                    .transparent,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8.r,
                                                                ),
                                                          ),
                                                          child: ClipRRect(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8.r,
                                                                ),
                                                            child: Image.file(
                                                              homeController
                                                                  .frontImage!,
                                                              fit: BoxFit.fill,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    if (homeController
                                                                .backImage !=
                                                            null &&
                                                        homeController
                                                            .isBack
                                                            .value)
                                                      InkWell(
                                                        onTap: () {
                                                          Get.to(
                                                            () => ImagePreviewScreen(
                                                              type: 'file',
                                                              imagePath:
                                                                  homeController
                                                                      .backImage!
                                                                      .path,
                                                            ),
                                                          );
                                                        },
                                                        child: Container(
                                                          height: 350.h,
                                                          width: 250.w,
                                                          decoration: BoxDecoration(
                                                            color:
                                                                Colors
                                                                    .transparent,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8.r,
                                                                ),
                                                          ),
                                                          child: ClipRRect(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8.r,
                                                                ),
                                                            child: Image.file(
                                                              homeController
                                                                  .backImage!,
                                                              fit: BoxFit.fill,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    if (homeController
                                                                .backImage ==
                                                            null &&
                                                        !homeController
                                                            .isFront
                                                            .value)
                                                      Container(
                                                        height: 350.h,
                                                        width: 250.w,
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
                                                              scanBackSide.tr,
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
                                                                  onTap: () async {
                                                                    await homeController
                                                                        .getImageFromCamera(
                                                                          false,
                                                                        );
                                                                  },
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
                                                                          scanPhoto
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
                                                            SizedBox(
                                                              height: 20.h,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    if (homeController
                                                        .scannedCardName
                                                        .isNotEmpty) ...[
                                                      SizedBox(height: 5.h),
                                                      Text(
                                                        homeController
                                                            .scannedCardName,
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: AppTextStyle.medium20(
                                                          color:
                                                              isDarkMode()
                                                                  ? AppColors
                                                                      .whiteColor
                                                                  : AppColors
                                                                      .black0D0C0C,
                                                        ),
                                                      ),
                                                      SizedBox(height: 15.h),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          Obx(
                                            () =>
                                                homeController
                                                            .isPriceLoader
                                                            .value ||
                                                        homeController
                                                            .isDeleteLoader
                                                            .value ||
                                                        homeController
                                                            .isAddCollectionLoader
                                                            .value ||
                                                        manualGradeController
                                                            .isShowLoader
                                                            .value
                                                    ? showLoader()
                                                    : const SizedBox.shrink(),
                                          ),
                                        ],
                                      ),
                            ),
                      ),
                    ),
                  );
                } else {
                  return Stack(
                    children: [
                      Center(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            const BannerAdsWidget(adLbl: homeBannerAd),
                            SizedBox(height: 28.h),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 20.w),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FutureBuilder<bool>(
                                    future: PrefManager().getBoolData(
                                      key: isLoginKey,
                                    ),
                                    builder:
                                        (context, snap) => Text(
                                          snap.data == true
                                              ? welcomeBack.tr
                                              : 'Welcome!',
                                          style: AppTextStyle.regular16(
                                            color:
                                                isDarkMode()
                                                    ? const Color(0xFF9AA6BD)
                                                    : AppColors.slate,
                                          ),
                                        ),
                                  ),
                                  Text(
                                    'Know the grade\nbefore you submit.',
                                    style: TextStyle(
                                      fontFamily: 'SpaceGrotesk',
                                      fontSize: 30.sp,
                                      height: 1.15,
                                      letterSpacing: -0.5,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          isDarkMode()
                                              ? AppColors.whiteColor
                                              : AppColors.ink,
                                    ),
                                  ),
                                  SizedBox(height: 8.h),
                                  Text(
                                    uploadAPhoto.tr,
                                    style: AppTextStyle.regular18(
                                      color:
                                          isDarkMode()
                                              ? AppColors.grey9B9B9B
                                              : AppColors.grey878787,
                                    ).copyWith(height: 1.2),
                                  ),
                                  SizedBox(height: 20.h),
                                  GestureDetector(
                                    onTap: () async {
                                      bool isLogin = await PrefManager()
                                          .getBoolData(key: isLoginKey);
                                      if (isLogin == true ||
                                          await useGuestScan()) {
                                        bool hasSeen = await PrefManager()
                                            .getBoolData(key: hasSeenScanGuide);
                                        if (hasSeen == true) {
                                          await manualGradeController.scanPhoto(
                                            isFront: true,
                                          );
                                        } else {
                                          Get.to(
                                            () => CardScanningGuidePage(
                                              showVideoOnFirstVisit: true,
                                              guidVideoUrl:
                                                  manualGradeController
                                                      .manualGuideVideo,
                                              onStart: () async {
                                                await PrefManager().setBoolData(
                                                  key: hasSeenScanGuide,
                                                  value: true,
                                                );
                                                await manualGradeController
                                                    .scanPhoto(isFront: true);
                                              },
                                            ),
                                          );
                                        }
                                      } else {
                                        Get.find<AuthController>().clearAll();
                                        showModalBottomSheet(
                                          context: context,
                                          builder: (context) {
                                            return LoginBottomSheet();
                                          },
                                        );
                                      }
                                    },
                                    child: _ccgScanHero(),
                                  ),
                                ],
                              ),
                            ),
                            Container(),
                          ],
                        ),
                      ),
                      Obx(
                        () =>
                            manualGradeController.isShowLoader.value
                                ? showLoader()
                                : const SizedBox.shrink(),
                      ),
                    ],
                  );
                }
              },
            );
          },
        );
      },
    );
  }

  /// CCG home hero: card with scan guides, title, and a clear "Start scan" action.
  Widget _ccgScanHero() {
    final dark = isDarkMode();
    return Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF121A2B) : AppColors.whiteColor,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(
          color: dark ? const Color(0xFF26324A) : AppColors.line,
        ),
      ),
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const CcgCardArt(width: 72),
              SizedBox(width: 18.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            scanMyCard.tr,
                            style: TextStyle(
                              fontFamily: 'SpaceGrotesk',
                              fontSize: 21.sp,
                              fontWeight: FontWeight.w600,
                              color:
                                  dark ? AppColors.whiteColor : AppColors.ink,
                            ),
                          ),
                        ),
                        GetBuilder<HomeController>(
                          builder:
                              (homeController) => GetBuilder<IapController>(
                                builder: (iapController) {
                                  final label =
                                      !isPremium || iapController.isSubscribed
                                          ? 'Pro'
                                          : homeController.hasFreeAccess.value
                                          ? 'Free trial'
                                          : 'Trial ended';
                                  final ended = label == 'Trial ended';
                                  return Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 5.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          ended
                                              ? AppColors.grade7Bg
                                              : AppColors.blueTint,
                                      borderRadius: BorderRadius.circular(10.r),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontFamily: 'IBMPlexSans',
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            ended
                                                ? AppColors.grade7Fg
                                                : AppColors.bluePressed,
                                      ),
                                    ),
                                  );
                                },
                              ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      scanYourCardIn.tr,
                      style: AppTextStyle.regular14(
                        color: dark ? const Color(0xFF9AA6BD) : AppColors.slate,
                      ).copyWith(height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          Container(
            height: 56.h,
            decoration: BoxDecoration(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.circular(16.r),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.center_focus_strong_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                SizedBox(width: 10.w),
                Text(
                  'Start scan',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSans',
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Expanded priceWidget({required String title, required String value}) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
          ),
          color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        ),
        padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 12.h),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: AppTextStyle.semiBold16(color: AppColors.grey9B9B9B),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
              ),
              Text(
                value,
                style: AppTextStyle.medium20(
                  color:
                      isDarkMode()
                          ? AppColors.whiteColor
                          : AppColors.black0D0C0C,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  AlertDialog showSavePopup() {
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
                GestureDetector(
                  onTap: () {
                    Get.back();
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.transparent,
                    ),
                    padding: EdgeInsets.all(8.r),
                    child: SvgPicture.asset(
                      AppAssets.icClose,
                      colorFilter: ColorFilter.mode(
                        AppColors.transparent,
                        BlendMode.srcIn,
                      ),
                      height: 12,
                      width: 12,
                    ),
                  ),
                ),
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
                        Get.find<HomeController>().clearCardData();
                        Get.find<HomeController>().deleteCardApi();
                      });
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
                        Get.find<HomeController>().clearCardData();
                        Get.find<DashboardController>().setScanStatus(false);
                        Get.find<HomeController>().onFrontChange(false);
                        Get.find<HomeController>().onBackChange(false);
                        Get.find<HomeController>().favCardData = null;
                        Get.find<HomeController>().scannedCardName = '';
                        Get.find<HomeController>().selectedCard = '';
                        Get.find<HomeController>().selectedCardId = '';
                        Get.find<HomeController>().update();
                      });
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

  GetBuilder<HomeController> gradingWidget({bool isBackTab = false}) {
    return GetBuilder<HomeController>(
      builder: (controller) {
        final gradingData =
            isBackTab
                ? controller.backCardGradingData
                : controller.cardGradingData;
        final showGradesToggle =
            isBackTab ? controller.showGradesBack : controller.showGradesFront;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              SizedBox(height: 15.h),

              Row(
                // mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      // mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color:
                                isDarkMode()
                                    ? AppColors.grey2A2A2A
                                    : AppColors.whiteColor,
                            border: Border.all(
                              color:
                                  isDarkMode()
                                      ? AppColors.grey2A2A2A
                                      : AppColors.greyEBEBEB,
                            ),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 10.h,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            spacing: 10.w,
                            children: [
                              Text(
                                lrText,
                                style: AppTextStyle.medium17(
                                  color: AppColors.grey9B9B9B,
                                ),
                              ),
                              Text(
                                gradingData
                                        ?.records
                                        ?.first
                                        .card
                                        ?.first
                                        .centering
                                        ?.leftRight
                                        .toString() ??
                                    '',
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
                        SizedBox(width: 13.w),
                        Container(
                          decoration: BoxDecoration(
                            color:
                                isDarkMode()
                                    ? AppColors.grey2A2A2A
                                    : AppColors.whiteColor,
                            border: Border.all(
                              color:
                                  isDarkMode()
                                      ? AppColors.grey2A2A2A
                                      : AppColors.greyEBEBEB,
                            ),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 10.h,
                          ),
                          child: Row(
                            spacing: 10.w,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                tbText,
                                style: AppTextStyle.medium17(
                                  color: AppColors.grey9B9B9B,
                                ),
                              ),
                              Text(
                                gradingData
                                        ?.records
                                        ?.first
                                        .card
                                        ?.first
                                        .centering
                                        ?.topBottom
                                        .toString() ??
                                    '',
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
                      ],
                    ),
                  ),
                  // SizedBox(width: 10.w),
                  // SizedBox(width: 10.h),
                  GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () {
                      showModalBottomSheet(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.75,
                          minHeight: MediaQuery.of(context).size.height * 0.75,
                        ),
                        isScrollControlled: true,
                        context: context,
                        builder: (context) {
                          return priceCheckerSheet();
                        },
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primaryPurple,
                        border: Border.all(
                          color:
                              isDarkMode()
                                  ? AppColors.grey2A2A2A
                                  : AppColors.greyEBEBEB,
                        ),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 10.h,
                      ),
                      child: Text(
                        priceChecker.tr,
                        style: AppTextStyle.medium20(
                          color: AppColors.whiteColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 15.h),

              // infoWidget(
              //   title: centering.tr,
              //   value:
              //       gradingData?.records?.first.grades?.centering.toString() ??
              //       '',
              //   isBackTab: isBackTab,
              // ),
              // Divider(
              //   color:
              //       isDarkMode()
              //           ? AppColors.grey2A2A2A
              //           : AppColors.greyEBEBEB,
              // ),
              if (!isBackTab &&
                  (controller.isFrontShowAIGrads ?? true) &&
                  controller
                          .cardGradingData
                          ?.records
                          ?.first
                          .grades
                          ?.gradesFinal !=
                      null) ...[
                infoWidget(
                  title: aiGrade.tr,
                  value:
                      "${controller.cardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${controller.cardGradingData?.records?.first.grades?.condition ?? ''}",
                ),
                Divider(
                  color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                ),
              ],
              if (isBackTab &&
                  (controller.isBackShowAIGrads ?? true) &&
                  controller
                          .backCardGradingData
                          ?.records
                          ?.first
                          .grades
                          ?.gradesFinal !=
                      null) ...[
                infoWidget(
                  title: aiGrade.tr,
                  value:
                      "${controller.backCardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${controller.backCardGradingData?.records?.first.grades?.condition ?? ''}",
                ),
                Divider(
                  color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                ),
              ],

              infoWidget(
                title: cardSide.tr,
                value: isBackTab ? 'Back' : 'Front',
              ),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),
              infoWidget(
                title: category.tr,
                value:
                    gradingData
                        ?.records
                        ?.first
                        .card
                        ?.first
                        .tags
                        ?.category
                        ?.first
                        .name ??
                    '',
              ),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),

              Row(
                children: [
                  Text(
                    "Check Grading",
                    style: AppTextStyle.medium20(color: AppColors.grey9B9B9B),
                  ),
                  Spacer(),

                  Transform.scale(
                    scale: 0.7,

                    child: CupertinoSwitch(
                      activeTrackColor: AppColors.primaryPurple,

                      value: showGradesToggle,
                      onChanged: (value) {
                        setState(() {
                          if (isBackTab) {
                            controller.showGradesBack =
                                !controller.showGradesBack;
                          } else {
                            controller.showGradesFront =
                                !controller.showGradesFront;
                          }
                        });
                        controller.update();
                      },
                    ),
                  ),
                ],
              ),

              if (showGradesToggle) ...[
                if (!isBackTab && controller.frontPasGrade != null) ...[
                  Divider(
                    color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                  ),
                  standardWidget(
                    leadingIcon: AppAssets.imgPsa,
                    value: controller.frontPasGrade!,
                    onTap: () {
                      // Get.to(() => DetailView(grade: psa.tr), transition: Transition.rightToLeftWithFade);
                    },
                  ),
                ],
                if (isBackTab && controller.backPasGrade != null) ...[
                  Divider(
                    color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                  ),
                  standardWidget(
                    leadingIcon: AppAssets.imgPsa,
                    value: controller.backPasGrade!,
                    onTap: () {
                      // Get.to(() => DetailView(grade: psa.tr), transition: Transition.rightToLeftWithFade);
                    },
                  ),
                ],
                if (!isBackTab && controller.frontBeckettGrade != null) ...[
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
                    value: controller.frontBeckettGrade!,
                  ),
                ],
                if (isBackTab && controller.backBeckettGrade != null) ...[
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
                    value: controller.backBeckettGrade!,
                  ),
                ],
                if (!isBackTab && controller.frontSgcGrade != null) ...[
                  Divider(
                    color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                    height: 2,
                  ),
                  standardWidget(
                    leadingIcon:
                        isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,

                    onTap: () {
                      // Get.to(() => DetailView(grade: sgc.tr), transition: Transition.rightToLeftWithFade);
                    },
                    value: controller.frontSgcGrade!,
                  ),
                ],
                if (isBackTab && controller.backSgcGrade != null) ...[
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
                    value: controller.backSgcGrade!,
                  ),
                ],
                if (!isBackTab && controller.frontCGCGrade != null) ...[
                  Divider(
                    color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                    height: 2,
                  ),
                  standardWidget(
                    leadingIcon: AppAssets.imgCgc,
                    value: controller.frontCGCGrade!,
                    onTap: () {
                      // Get.to(() => DetailView(grade: cgc.tr), transition: Transition.rightToLeftWithFade);
                    },
                  ),
                ],
                if (isBackTab && controller.backCGCGrade != null) ...[
                  Divider(
                    color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                    height: 2,
                  ),
                  standardWidget(
                    leadingIcon: AppAssets.imgCgc,
                    value: controller.backCGCGrade!,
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
                if (!isBackTab && controller.frontTagGrade != null) ...[
                  Divider(
                    color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                    height: 2,
                  ),
                  standardWidget(
                    leadingIcon:
                        isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
                    value: controller.frontTagGrade!,
                    onTap: () {
                      // Get.to(() => DetailView(grade: tag.tr), transition: Transition.rightToLeftWithFade);
                    },
                  ),
                ],
                if (isBackTab && controller.backTagGrade != null) ...[
                  Divider(
                    color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                    height: 2,
                  ),
                  standardWidget(
                    leadingIcon:
                        isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
                    value: controller.backTagGrade!,
                    onTap: () {
                      // Get.to(() => DetailView(grade: tag.tr), transition: Transition.rightToLeftWithFade);
                    },
                  ),
                ],
                SizedBox(height: 20.h),
              ],

              _buildGradeComparisonSection(controller, isBackTab),

              if (showGradesToggle) ...[
                _buildDetailedGradeAnalysis(controller, isBackTab),
                SizedBox(height: 20.h),
              ],

              if (controller.selectedCard.isNotEmpty)
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        priceWidget(
                          title: ungraded.tr,
                          value:
                              controller.cardInfoData?.loosePrice
                                  ?.formatPrice() ??
                              '-',
                        ),
                        SizedBox(width: 12.w),
                        priceWidget(
                          title: "${grade.tr} 7",
                          value:
                              controller.cardInfoData?.cibPrice
                                  ?.formatPrice() ??
                              '-',
                        ),
                        SizedBox(width: 12.w),

                        priceWidget(
                          title: "${grade.tr} 8",
                          value:
                              controller.cardInfoData?.newPrice
                                  ?.formatPrice() ??
                              '-',
                        ),
                      ],
                    ),
                    SizedBox(height: 15.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        priceWidget(
                          title: "${grade.tr} 9",
                          value:
                              controller.cardInfoData?.gradedPrice
                                  ?.formatPrice() ??
                              '-',
                        ),
                        SizedBox(width: 12.w),

                        priceWidget(
                          title: "${grade.tr} 9.5",
                          value:
                              controller.cardInfoData?.boxOnlyPrice
                                  ?.formatPrice() ??
                              '-',
                        ),
                        SizedBox(width: 12.w),

                        priceWidget(
                          title: "PSA 10",
                          value:
                              controller.cardInfoData?.manualOnlyPrice
                                  ?.formatPrice() ??
                              '-',
                        ),
                      ],
                    ),
                    SizedBox(height: 20.h),
                  ],
                ),
            ],
          ),
        );
      },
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

  Container infoWidget({
    required String title,
    required String value,
    bool isBackTab = false,
  }) {
    return Container(
      color: Colors.transparent,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (title != centering.tr)
            Text(
              "$title:",
              style: AppTextStyle.medium20(color: AppColors.grey9B9B9B),
            ),

          if (title == centering.tr)
            Row(
              children: [
                Text(
                  "$title:",
                  style: AppTextStyle.medium20(color: AppColors.grey9B9B9B),
                ),
                SizedBox(width: 5.w),
                CompositedTransformTarget(
                  link: isBackTab ? _layerLinkBack : _layerLinkFront,
                  child: GestureDetector(
                    onTap: () {
                      Future.delayed(Duration(milliseconds: 10), () {
                        if (_overlayEntry == null) {
                          _showOverlay(
                            isBackTab ? _layerLinkBack : _layerLinkFront,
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

  Widget priceCheckerSheet() {
    String selectedPrice = "";
    return GetBuilder<HomeController>(
      builder:
          (controller) => Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                decoration: BoxDecoration(
                  color:
                      isDarkMode()
                          ? AppColors.black1E1E1E
                          : AppColors.whiteColor,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(20.r),
                    topLeft: Radius.circular(20.r),
                  ),
                ),
                padding: EdgeInsets.only(
                  left: 20.w,
                  right: 20.w,
                  top: 15.h,
                  bottom: 20.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.transparent,
                          ),
                          padding: EdgeInsets.all(8.r),
                          child: SvgPicture.asset(
                            AppAssets.icClose,
                            colorFilter: ColorFilter.mode(
                              AppColors.transparent,
                              BlendMode.srcIn,
                            ),
                            height: 12,
                            width: 12,
                          ),
                        ),
                        Text(
                          priceChecker.tr,
                          style: AppTextStyle.semiBold24(
                            color:
                                isDarkMode()
                                    ? AppColors.whiteColor
                                    : AppColors.black0D0C0C,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Get.back();
                            controller.selectedCard = '';
                            controller.searchController.clear();
                            Future.delayed(
                              1.5.seconds,
                              () => controller.searchCardData = null,
                            );
                            controller.update();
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
                                isDarkMode()
                                    ? AppColors.whiteColor
                                    : AppColors.black,
                                BlendMode.srcIn,
                              ),
                              height: 12,
                              width: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20.h),
                    GetBuilder<HomeController>(
                      builder:
                          (controller) => commonTextfield(
                            controller: controller.searchController,
                            hintText: searchCard.tr,
                            onChanged: (value) async {
                              if (_debounce?.isActive ?? false) {
                                _debounce?.cancel();
                              }
                              _debounce = Timer(500.milliseconds, () async {
                                await controller.searchCard();
                              });
                            },
                            prefixWidget: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SvgPicture.asset(
                                  AppAssets.icSearch,
                                  height: 22,
                                  width: 22,
                                  colorFilter: ColorFilter.mode(
                                    isDarkMode()
                                        ? AppColors.whiteColor
                                        : AppColors.black0D0C0C,
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ],
                            ),
                            suffixWidget: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Obx(
                                  () =>
                                      controller.isShowClosed.value
                                          ? GestureDetector(
                                            onTap: () {
                                              controller.searchController
                                                  .clear();
                                              controller.searchCardData = null;
                                              controller.hasSearched = false;
                                              controller.update();
                                            },
                                            child: SvgPicture.asset(
                                              AppAssets.icClose,
                                              colorFilter: ColorFilter.mode(
                                                isDarkMode()
                                                    ? AppColors.whiteColor
                                                    : AppColors.black0D0C0C,
                                                BlendMode.srcIn,
                                              ),
                                              height: 15,
                                              width: 15,
                                            ),
                                          )
                                          : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                    ),
                    SizedBox(height: 20.h),
                    Expanded(
                      child: Obx(
                        () =>
                            controller.isSearchLoader.value
                                ? showSearchShimmer()
                                // : (controller.hasSearched && (controller.searchCardData?.products?.isEmpty ?? true))
                                // ? _buildNoRecordsFoundWidget(controller)
                                : ((controller
                                        .searchCardData
                                        ?.products
                                        ?.isEmpty ??
                                    true))
                                ? _buildNoRecordsFoundWidget1(controller)
                                : ListView.separated(
                                  itemCount:
                                      controller
                                          .searchCardData
                                          ?.products
                                          ?.length ??
                                      0,
                                  itemBuilder: (context, index) {
                                    final productData =
                                        controller
                                            .searchCardData
                                            ?.products?[index];
                                    return Container(
                                      decoration: BoxDecoration(
                                        border: Border(
                                          bottom: BorderSide(
                                            color:
                                                isDarkMode()
                                                    ? AppColors.grey2A2A2A
                                                    : AppColors.greyEBEBEB,
                                          ),
                                        ),
                                      ),

                                      child: ListTile(
                                        onTap: () {
                                          controller.onCardSelect(
                                            value:
                                                productData?.productName ?? '',
                                            cardID: productData?.id ?? '',
                                          );
                                          selectedPrice = productData?.id ?? '';
                                        },
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 15.w,
                                        ),
                                        leading: Checkbox(
                                          materialTapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          checkColor: AppColors.whiteColor,

                                          side: BorderSide(
                                            color:
                                                isDarkMode()
                                                    ? AppColors.grey3E3E3E
                                                    : AppColors.borderD9D9D9,
                                          ),
                                          visualDensity: VisualDensity(
                                            horizontal:
                                                VisualDensity.minimumDensity,
                                            vertical:
                                                VisualDensity.minimumDensity,
                                          ),
                                          value:
                                              controller.selectedCardId ==
                                              (productData?.id ?? ''),
                                          activeColor: AppColors.primaryPurple,
                                          onChanged: (value) {
                                            controller.onCardSelect(
                                              value:
                                                  productData?.productName ??
                                                  '',
                                              cardID: productData?.id ?? '',
                                            );
                                            selectedPrice =
                                                productData?.id ?? '';
                                          },
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              4.r,
                                            ),
                                          ),
                                        ),
                                        dense: true,
                                        title: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          children: [
                                            Text(
                                              productData?.productName ?? "",
                                              style: AppTextStyle.medium20(
                                                color:
                                                    isDarkMode()
                                                        ? AppColors.whiteColor
                                                        : AppColors.black0D0C0C,
                                              ),
                                            ),
                                            Text(
                                              productData?.loosePrice
                                                      ?.formatPrice() ??
                                                  '',
                                              style: AppTextStyle.medium17(
                                                color:
                                                    isDarkMode()
                                                        ? AppColors.grey9B9B9B
                                                        : AppColors
                                                            .primaryPurple,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                  separatorBuilder: (context, index) {
                                    return SizedBox(height: 10.h);
                                  },
                                ),
                      ),
                    ),
                  ],
                ),
              ),
              (controller.searchCardData?.products != null &&
                      controller.searchCardData!.products!.isNotEmpty)
                  ? Padding(
                    padding: EdgeInsets.only(
                      left: 20.w,
                      right: 20.w,
                      bottom: 20.h,
                    ),
                    child: CommonButton(
                      buttonWidth: double.infinity,
                      buttonColor:
                          selectedPrice == ""
                              ? isDarkMode()
                                  ? AppColors.disableColorDark
                                  : AppColors.disableColor
                              : AppColors.primaryPurple,
                      onPressed: () {
                        controller.searchController.clear();
                        Future.delayed(1.5.seconds, () {
                          controller.searchCardData = null;
                          controller.hasSearched = false;
                        });
                        controller.update();
                        controller.cardInfoApi();
                        Get.back();
                      },
                      child: Text(
                        done.tr,
                        style: AppTextStyle.medium20(
                          color:
                              selectedPrice == ""
                                  ? AppColors.whiteColor.withValues(alpha: 0.4)
                                  : AppColors.whiteColor,
                        ),
                      ),
                    ),
                  )
                  : SizedBox(),
            ],
          ),
    );
  }

  LayoutBuilder _panel(ScrollController sc, HomeController homeController) {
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
          child: SingleChildScrollView(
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
                // Manual Grading Toggle - Front Image
                Obx(
                  () =>
                      homeController.isFront.value &&
                              homeController.showManualGradingToggleFront.value
                          ? Container(
                            margin: EdgeInsets.all(15.r),
                            padding: EdgeInsets.all(12.r),
                            decoration: BoxDecoration(
                              color:
                                  isDarkMode()
                                      ? AppColors.black1E1E1E
                                      : AppColors.greyF5F5F5,
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(
                                color:
                                    isDarkMode()
                                        ? AppColors.grey2A2A2A
                                        : AppColors.greyEBEBEB,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.tune,
                                  color: AppColors.primaryPurple,
                                  size: 20,
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Manual Grading (Front)",
                                        style: AppTextStyle.medium16(
                                          color:
                                              isDarkMode()
                                                  ? AppColors.whiteColor
                                                  : AppColors.black0D0C0C,
                                        ),
                                      ),
                                      Text(
                                        "Switch between manual and auto grading data",
                                        style: AppTextStyle.regular12(
                                          color: AppColors.grey9B9B9B,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Transform.scale(
                                  scale: 0.8,
                                  child: CupertinoSwitch(
                                    activeTrackColor: AppColors.primaryPurple,
                                    value:
                                        homeController
                                            .useManualGradingFront
                                            .value,
                                    onChanged: (value) {
                                      homeController
                                          .useManualGradingFront
                                          .value = value;
                                      homeController.update();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          )
                          : SizedBox.shrink(),
                ),

                // Manual Grading Toggle - Back Image
                Obx(
                  () =>
                      homeController.isBack.value &&
                              homeController.showManualGradingToggleBack.value
                          ? Container(
                            margin: EdgeInsets.all(15.r),
                            padding: EdgeInsets.all(12.r),
                            decoration: BoxDecoration(
                              color:
                                  isDarkMode()
                                      ? AppColors.black1E1E1E
                                      : AppColors.greyF5F5F5,
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(
                                color:
                                    isDarkMode()
                                        ? AppColors.grey2A2A2A
                                        : AppColors.greyEBEBEB,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.tune,
                                  color: AppColors.primaryPurple,
                                  size: 20,
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Manual Grading (Back)",
                                        style: AppTextStyle.medium16(
                                          color:
                                              isDarkMode()
                                                  ? AppColors.whiteColor
                                                  : AppColors.black0D0C0C,
                                        ),
                                      ),
                                      Text(
                                        "Switch between manual and auto grading data",
                                        style: AppTextStyle.regular12(
                                          color: AppColors.grey9B9B9B,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Transform.scale(
                                  scale: 0.8,
                                  child: CupertinoSwitch(
                                    activeTrackColor: AppColors.primaryPurple,
                                    value:
                                        homeController
                                            .useManualGradingBack
                                            .value,
                                    onChanged: (value) {
                                      homeController
                                          .useManualGradingBack
                                          .value = value;
                                      homeController.update();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          )
                          : SizedBox.shrink(),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(5.r),
                        decoration: BoxDecoration(
                          color:
                              isDarkMode()
                                  ? AppColors.black1E1E1E
                                  : const Color(0xFFE9EDF4),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: TabBar(
                          labelColor:
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.ink,
                          labelStyle: AppTextStyle.semiBold16(
                            color:
                                isDarkMode()
                                    ? AppColors.whiteColor
                                    : AppColors.ink,
                          ),
                          splashBorderRadius: BorderRadius.circular(30),
                          indicatorWeight: 0.0,
                          dividerHeight: 0.0,
                          labelPadding: EdgeInsets.zero,
                          unselectedLabelColor:
                              isDarkMode()
                                  ? const Color(0xFF9AA6BD)
                                  : AppColors.slate,
                          onTap: (value) async {
                            _hideOverlay(); // Hide overlay when switching tabs
                            if (value == 1) {
                              // await homeController.getImageFromCamera(false);
                              homeController.onBackChange(true);
                            } else {
                              homeController.onFrontChange(true);
                            }
                          },
                          indicator: BoxDecoration(
                            color:
                                isDarkMode()
                                    ? const Color(0xFF26324A)
                                    : AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1F0B1220),
                                blurRadius: 3,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          indicatorSize: TabBarIndicatorSize.tab,
                          tabs: [
                            Tab(text: frontDetail.tr),
                            Tab(text: backDetail.tr),
                          ],
                        ),
                      ),
                      // SizedBox(height: 12.h),
                      SizedBox(
                        height:
                            ((homeController.isFront.value &&
                                        homeController
                                            .showManualGradingToggleFront
                                            .value) ||
                                    homeController.isBack.value &&
                                        homeController
                                            .showManualGradingToggleBack
                                            .value)
                                ? (constraints.maxHeight - 210.h)
                                : (constraints.maxHeight -
                                    100.h), // Dynamic height based on available space
                        child: TabBarView(
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            // Front Tab
                            _buildScrollableTabContent(
                              child:
                                  homeController.isFront.value &&
                                          homeController
                                              .useManualGradingFront
                                              .value
                                      ? GetBuilder<ManualGradeController>(
                                        builder:
                                            (manualController) =>
                                                frontManualGradingWidget(
                                                  lrValue:
                                                      manualController
                                                          .horizontalCentering,
                                                  tbValue:
                                                      manualController
                                                          .verticalCentering,
                                                  gradeValue:
                                                      manualController.grading,
                                                  manualGradeController:
                                                      manualController,
                                                  homeController:
                                                      homeController,
                                                ),
                                      )
                                      : gradingWidget(isBackTab: false),
                              scrollController: sc,
                            ),
                            // Back Tab
                            _buildScrollableTabContent(
                              child:
                                  homeController.isBack.value &&
                                          homeController
                                              .useManualGradingBack
                                              .value
                                      ? GetBuilder<ManualGradeController>(
                                        builder:
                                            (
                                              manualController,
                                            ) => backManualGradingWidget(
                                              lrValue:
                                                  manualController
                                                      .horizontalCenteringBack,
                                              tbValue:
                                                  manualController
                                                      .verticalCenteringBack,
                                              gradeValue:
                                                  manualController.gradingBack,
                                              manualGradeController:
                                                  manualController,
                                              homeController: homeController,
                                            ),
                                      )
                                      : gradingWidget(isBackTab: true),
                              scrollController: sc,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20.h),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Column frontManualGradingWidget({
    required String lrValue,
    required String tbValue,
    required String gradeValue,
    required ManualGradeController manualGradeController,
    required HomeController homeController,
  }) {
    return Column(
      children: [
        SizedBox(height: 10.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              frontScore.tr,
              style: AppTextStyle.medium20(
                color:
                    isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
              ),
            ),
            GestureDetector(
              onTap: () {
                // Navigate to full screen editing for front image
                Get.to(
                  () => FullManualGradingPage(
                    selectedImage: homeController.frontImage!,
                    isFront: true,
                    onSave: () {
                      // Values will be updated in controller automatically
                    },
                    // Pass current values for editing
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
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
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
        gradeWidget(title: grade.tr, value: gradeValue),
        Divider(
          color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
        ),
        Row(
          children: [
            Text(
              "Check Grading",
              style: AppTextStyle.medium20(color: AppColors.grey9B9B9B),
            ),
            Spacer(),

            Transform.scale(
              scale: 0.7,

              child: CupertinoSwitch(
                activeTrackColor: AppColors.primaryPurple,

                value: homeController.showGradesFront,
                onChanged: (value) {
                  setState(() {
                    homeController.showGradesFront =
                        !(homeController.showGradesFront);
                  });
                },
              ),
            ),
          ],
        ),
        if (homeController.showGradesFront) ...[
          if (manualGradeController.frontPasGrade != null) ...[
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
            ),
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
        ],

        // Grade Comparison Section
        _buildManualGradeComparisonSection(manualGradeController, false),

        SizedBox(height: 16.h),

        // Detailed Grade Analysis
        if (homeController.showGradesFront)
          _buildManualDetailedGradeAnalysis(manualGradeController, false),

        SizedBox(height: 20.h),
      ],
    );
  }

  Column backManualGradingWidget({
    required String lrValue,
    required String tbValue,
    required String gradeValue,
    required ManualGradeController manualGradeController,
    required HomeController homeController,
  }) {
    return Column(
      children: [
        SizedBox(height: 10.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              backScore.tr,
              style: AppTextStyle.medium20(
                color:
                    isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
              ),
            ),
            homeController.backImage != null
                ? GestureDetector(
                  onTap: () {
                    // Navigate to full screen editing for back image
                    Get.to(
                      () => FullManualGradingPage(
                        selectedImage: homeController.backImage!,
                        isFront: false,
                        onSave: () {
                          // Values will be updated in controller automatically
                        },
                        // Pass current values for editing
                        initialLeft: manualGradeController.leftBack,
                        initialRight: manualGradeController.rightBack,
                        initialTop: manualGradeController.topBack,
                        initialBottom: manualGradeController.bottomBack,
                        initialOuterLeft: manualGradeController.outerLeftBack,
                        initialOuterRight: manualGradeController.outerRightBack,
                        initialOuterTop: manualGradeController.outerTopBack,
                        initialOuterBottom:
                            manualGradeController.outerBottomBack,
                      ),
                    );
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
                )
                : SizedBox(),
          ],
        ),
        SizedBox(height: 15.h),

        Column(
          children: [
            gradeWidget(title: leftRight.tr, value: lrValue),
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
            ),
            gradeWidget(title: topBottom.tr, value: tbValue),
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
            ),
            gradeWidget(title: grade.tr, value: gradeValue),
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
            ),
            Row(
              children: [
                Text(
                  "Check Grading",
                  style: AppTextStyle.medium20(color: AppColors.grey9B9B9B),
                ),
                Spacer(),

                Transform.scale(
                  scale: 0.7,

                  child: CupertinoSwitch(
                    activeTrackColor: AppColors.primaryPurple,

                    value: homeController.showGradesBack,
                    onChanged: (value) {
                      setState(() {
                        homeController.showGradesBack =
                            !(homeController.showGradesBack);
                      });
                      homeController.update();
                    },
                  ),
                ),
              ],
            ),
            if (homeController.showGradesBack) ...[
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
                      isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
                  onTap: () {
                    // Get.to(() => DetailView(grade: tag.tr), transition: Transition.rightToLeftWithFade);
                  },
                ),
              ],
              SizedBox(height: 20.h),
            ],

            // Grade Comparison Section
            _buildManualGradeComparisonSection(manualGradeController, true),
            if (homeController.showGradesBack)
              _buildManualDetailedGradeAnalysis(manualGradeController, true),
            SizedBox(height: 20.h),
          ],
        ),
      ],
    );
  }

  Widget _buildManualGradeComparisonSection(
    ManualGradeController controller,
    bool isBackTab,
  ) {
    final grades = _getManualAvailableGrades(controller, isBackTab);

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

  Widget _buildManualDetailedGradeAnalysis(
    ManualGradeController controller,
    bool isBackTab,
  ) {
    final grades = _getManualAvailableGrades(controller, isBackTab);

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

  /// CCG metric row: label + value; ratios like "52/48" also get a bar with a centre marker.
  Widget gradeWidget({required String title, required String value}) {
    final dark = isDarkMode();
    final m = RegExp(
      r'^\s*([0-9]+(?:\.[0-9]+)?)\s*/\s*([0-9]+(?:\.[0-9]+)?)\s*$',
    ).firstMatch(value);
    double? share;
    if (m != null) {
      final a = double.parse(m.group(1)!), b = double.parse(m.group(2)!);
      if (a + b > 0) share = a / (a + b);
    }
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTextStyle.regular16(
                  color: dark ? const Color(0xFF9AA6BD) : AppColors.slate,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  color: dark ? AppColors.whiteColor : AppColors.ink,
                ),
              ),
            ],
          ),
          if (share != null) ...[
            SizedBox(height: 8.h),
            SizedBox(
              height: 16,
              child: LayoutBuilder(
                builder:
                    (context, c) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 10,
                          decoration: BoxDecoration(
                            color:
                                dark
                                    ? const Color(0xFF1A2438)
                                    : AppColors.blueTint,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: share!.clamp(0.0, 1.0)),
                          duration: Duration(
                            milliseconds:
                                MediaQuery.of(context).disableAnimations
                                    ? 0
                                    : 800,
                          ),
                          curve: Curves.easeOutCubic,
                          builder:
                              (_, v, __) => Container(
                                width: c.maxWidth * v,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryColor,
                                  borderRadius: BorderRadius.horizontal(
                                    left: Radius.circular(5),
                                  ),
                                ),
                              ),
                        ),
                        Positioned(
                          left: c.maxWidth / 2 - 1,
                          child: Container(
                            width: 2,
                            height: 16,
                            color: dark ? AppColors.whiteColor : AppColors.ink,
                          ),
                        ),
                      ],
                    ),
              ),
            ),
          ],
        ],
      ),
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
      child: SingleChildScrollView(
        controller: scrollController,
        physics: const ClampingScrollPhysics(),
        child: child,
      ),
    );
  }

  // Grade Comparison Section
  Widget _buildGradeComparisonSection(
    HomeController controller,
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
      clipBehavior: Clip.none,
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
                      gradeComparisonTitle.tr,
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
            // margin: EdgeInsets.symmetric(horizontal: 20.w),
            child:
                isBarChartSelected
                    ? _buildGradeComparisonChart(grades)
                    : _buildLineChart(grades),
          ),

          SizedBox(height: 16.h),

          // Detailed Grade Analysis
        ],
      ),
    );
  }

  // Line Chart
  Widget _buildLineChart(List<Map<String, dynamic>> grades) {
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
                      getTitlesWidget: (double value, TitleMeta meta) {
                        if (value.toInt() < companyNames.length) {
                          return Padding(
                            padding: EdgeInsets.only(top: 8.h),
                            child: Text(
                              companyNames[value.toInt()],
                              style: AppTextStyle.medium10(
                                color:
                                    isDarkMode()
                                        ? AppColors.whiteColor
                                        : AppColors.black0D0C0C,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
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
                maxY: 10,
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
                          return const Color(
                            0xFF1F5BFF,
                          ).withValues(alpha: 0.95);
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
    if (grades.isEmpty) return SizedBox.shrink();

    // Prepare data for the chart
    List<BarChartGroupData> barGroups = [];
    List<String> companyNames = [];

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
              width: 20.w,
              borderRadius: BorderRadius.circular(4.r),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: 11, // Updated to match new maxY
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
                gradeComparison.tr,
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
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 11,
                // Increased to provide buffer for overflow prevention
                minY: 0,
                groupsSpace: 20.w,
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
                          return const Color(
                            0xFF1F5BFF,
                          ).withValues(alpha: 0.95);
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
                      getTitlesWidget: (double value, TitleMeta meta) {
                        if (value.toInt() < companyNames.length) {
                          return Padding(
                            padding: EdgeInsets.only(top: 8.h),
                            child: Text(
                              companyNames[value.toInt()],
                              style: AppTextStyle.medium10(
                                color:
                                    isDarkMode()
                                        ? AppColors.whiteColor
                                        : AppColors.black0D0C0C,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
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
    HomeController controller,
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
              noGradesAvailable.tr,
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

  List<Map<String, dynamic>> _getManualAvailableGrades(
    ManualGradeController controller,
    bool isBackTab,
  ) {
    final grades = <Map<String, dynamic>>[];

    if (!isBackTab) {
      if (controller.frontPasGrade != null &&
          controller.frontPasGrade!.isNotEmpty) {
        grades.add({
          'company': 'PSA',
          'grade': controller.frontPasGrade!,
          'logo': AppAssets.imgPsa,
          'color': Colors.blue,
        });
      }
      if (controller.frontBeckettGrade != null &&
          controller.frontBeckettGrade!.isNotEmpty) {
        grades.add({
          'company': 'BKT',
          'grade': controller.frontBeckettGrade!,
          'logo': AppAssets.imgBeckett,
          'color': Colors.orange,
        });
      }
      if (controller.frontSgcGrade != null &&
          controller.frontSgcGrade!.isNotEmpty) {
        grades.add({
          'company': 'SGC',
          'grade': controller.frontSgcGrade!,
          'logo': isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,
          'color': Colors.green,
        });
      }
      if (controller.frontCGCGrade != null &&
          controller.frontCGCGrade!.isNotEmpty) {
        grades.add({
          'company': 'CGC',
          'grade': controller.frontCGCGrade!,
          'logo': AppAssets.imgCgc,
          'color': const Color(0xFF1F5BFF),
        });
      }
      if (controller.frontTagGrade != null &&
          controller.frontTagGrade!.isNotEmpty) {
        grades.add({
          'company': 'TAG',
          'grade': controller.frontTagGrade!,
          'logo': isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
          'color': Colors.red,
        });
      }
    } else {
      if (controller.backPasGrade != null &&
          controller.backPasGrade!.isNotEmpty) {
        grades.add({
          'company': 'PSA',
          'grade': controller.backPasGrade!,
          'logo': AppAssets.imgPsa,
          'color': Colors.blue,
        });
      }
      if (controller.backBeckettGrade != null &&
          controller.backBeckettGrade!.isNotEmpty) {
        grades.add({
          'company': 'BKT',
          'grade': controller.backBeckettGrade!,
          'logo': AppAssets.imgBeckett,
          'color': Colors.orange,
        });
      }
      if (controller.backSgcGrade != null &&
          controller.backSgcGrade!.isNotEmpty) {
        grades.add({
          'company': 'SGC',
          'grade': controller.backSgcGrade!,
          'logo': isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,
          'color': Colors.green,
        });
      }
      if (controller.backCGCGrade != null &&
          controller.backCGCGrade!.isNotEmpty) {
        grades.add({
          'company': 'CGC',
          'grade': controller.backCGCGrade!,
          'logo': AppAssets.imgCgc,
          'color': const Color(0xFF1F5BFF),
        });
      }
      if (controller.backTagGrade != null &&
          controller.backTagGrade!.isNotEmpty) {
        grades.add({
          'company': 'TAG',
          'grade': controller.backTagGrade!,
          'logo': isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
          'color': Colors.red,
        });
      }
    }

    return grades;
  }

  // Get available grades
  List<Map<String, dynamic>> _getAvailableGrades(
    HomeController controller,
    bool isBackTab,
  ) {
    final grades = <Map<String, dynamic>>[];

    if (!isBackTab) {
      if (controller.frontPasGrade != null &&
          controller.frontPasGrade!.isNotEmpty) {
        grades.add({
          'company': 'PSA',
          'grade': controller.frontPasGrade!,
          'logo': AppAssets.imgPsa,
          'color': Colors.blue,
        });
      }
      if (controller.frontBeckettGrade != null &&
          controller.frontBeckettGrade!.isNotEmpty) {
        grades.add({
          'company': 'BKT',
          'grade': controller.frontBeckettGrade!,
          'logo': AppAssets.imgBeckett,
          'color': Colors.orange,
        });
      }
      if (controller.frontSgcGrade != null &&
          controller.frontSgcGrade!.isNotEmpty) {
        grades.add({
          'company': 'SGC',
          'grade': controller.frontSgcGrade!,
          'logo': isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,
          'color': Colors.green,
        });
      }
      if (controller.frontCGCGrade != null &&
          controller.frontCGCGrade!.isNotEmpty) {
        grades.add({
          'company': 'CGC',
          'grade': controller.frontCGCGrade!,
          'logo': AppAssets.imgCgc,
          'color': const Color(0xFF1F5BFF),
        });
      }
      if (controller.frontTagGrade != null &&
          controller.frontTagGrade!.isNotEmpty) {
        grades.add({
          'company': 'TAG',
          'grade': controller.frontTagGrade!,
          'logo': isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
          'color': Colors.red,
        });
      }
    } else {
      if (controller.backPasGrade != null &&
          controller.backPasGrade!.isNotEmpty) {
        grades.add({
          'company': 'PSA',
          'grade': controller.backPasGrade!,
          'logo': AppAssets.imgPsa,
          'color': Colors.blue,
        });
      }
      if (controller.backBeckettGrade != null &&
          controller.backBeckettGrade!.isNotEmpty) {
        grades.add({
          'company': 'BKT',
          'grade': controller.backBeckettGrade!,
          'logo': AppAssets.imgBeckett,
          'color': Colors.orange,
        });
      }
      if (controller.backSgcGrade != null &&
          controller.backSgcGrade!.isNotEmpty) {
        grades.add({
          'company': 'SGC',
          'grade': controller.backSgcGrade!,
          'logo': isDarkMode() ? AppAssets.imgSgc : AppAssets.imgSgcBlack,
          'color': Colors.green,
        });
      }
      if (controller.backCGCGrade != null &&
          controller.backCGCGrade!.isNotEmpty) {
        grades.add({
          'company': 'CGC',
          'grade': controller.backCGCGrade!,
          'logo': AppAssets.imgCgc,
          'color': const Color(0xFF1F5BFF),
        });
      }
      if (controller.backTagGrade != null &&
          controller.backTagGrade!.isNotEmpty) {
        grades.add({
          'company': 'TAG',
          'grade': controller.backTagGrade!,
          'logo': isDarkMode() ? AppAssets.imgTag : AppAssets.imgTagBlack,
          'color': Colors.red,
        });
      }
    }

    return grades;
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
      // Remove any non-numeric characters except decimal points
      final cleanValue = gradeValue.replaceAll(RegExp(r'[^0-9.]'), '');
      double parsedValue = double.tryParse(cleanValue) ?? 0.0;

      // If the parsed value is 10 (maximum chart value), reduce it slightly to prevent overflow
      if (parsedValue >= 10.0) {
        parsedValue = 9.9; // Set to slightly below max to prevent overflow
      }

      return parsedValue;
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
      qualityText = excellent.tr;
    } else if (gradeNumber >= 8.0) {
      indicatorColor = Colors.blue;
      indicatorIcon = Icons.star_half;
      qualityText = veryGood.tr;
    } else if (gradeNumber >= 6.0) {
      indicatorColor = Colors.orange;
      indicatorIcon = Icons.star_border;
      qualityText = good.tr;
    } else {
      indicatorColor = Colors.red;
      indicatorIcon = Icons.star_border;
      qualityText = fair.tr;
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

  // Build No Records Found Widget (with manual entry)
  Widget _buildNoRecordsFoundWidget(HomeController controller) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated Icon Container
            Container(
              width: 120.w,
              height: 120.h,
              decoration: BoxDecoration(
                color:
                    isDarkMode() ? AppColors.black1E1E1E : AppColors.greyF5F5F5,
                borderRadius: BorderRadius.circular(60.r),
                border: Border.all(
                  color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color:
                        isDarkMode()
                            ? Colors.black.withValues(alpha: 0.1)
                            : Colors.grey.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 60,
                color:
                    isDarkMode() ? AppColors.grey9B9B9B : AppColors.grey6D6D6D,
              ),
            ),

            SizedBox(height: 24.h),

            // Main Title
            Text(
              noCard.tr,
              style: AppTextStyle.bold24(
                color:
                    isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: 12.h),

            // Subtitle
            Text(
              controller.searchController.text.isNotEmpty
                  ? '${noCardsFound.tr} ${controller.searchController.text}'
                  : noCardsFound.tr,
              style: AppTextStyle.medium16(
                color:
                    isDarkMode() ? AppColors.grey9B9B9B : AppColors.grey6D6D6D,
              ),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: 32.h),

            // Manual Entry Section
            Container(
              padding: EdgeInsets.all(20.r),
              decoration: BoxDecoration(
                color:
                    isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color:
                        isDarkMode()
                            ? Colors.black.withValues(alpha: 0.05)
                            : Colors.grey.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: AppColors.primaryPurple.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Icon(
                          Icons.edit_rounded,
                          color: AppColors.primaryPurple,
                          size: 20,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Text(
                        manualEntry.tr,
                        style: AppTextStyle.bold18(
                          color:
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.black0D0C0C,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 16.h),

                  // Description
                  Text(
                    cantFindYourCard.tr,
                    style: AppTextStyle.medium14(
                      color:
                          isDarkMode()
                              ? AppColors.grey9B9B9B
                              : AppColors.grey6D6D6D,
                    ),
                  ),

                  SizedBox(height: 16.h),

                  // Text Field
                  Container(
                    decoration: BoxDecoration(
                      color:
                          isDarkMode()
                              ? AppColors.black1E1E1E
                              : AppColors.greyF5F5F5,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color:
                            isDarkMode()
                                ? AppColors.grey2A2A2A
                                : AppColors.greyEBEBEB,
                        width: 1,
                      ),
                    ),
                    child: TextField(
                      controller: controller.manualCardNameController,
                      style: AppTextStyle.medium16(
                        color:
                            isDarkMode()
                                ? AppColors.whiteColor
                                : AppColors.black0D0C0C,
                      ),
                      decoration: InputDecoration(
                        hintText: enterCardNameExample.tr,
                        hintStyle: AppTextStyle.medium16(
                          color:
                              isDarkMode()
                                  ? AppColors.grey9B9B9B
                                  : AppColors.grey6D6D6D,
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 16.h,
                        ),
                        border: InputBorder.none,
                        suffixIcon:
                            controller.manualCardNameController.text.isNotEmpty
                                ? IconButton(
                                  icon: Icon(
                                    Icons.clear_rounded,
                                    color:
                                        isDarkMode()
                                            ? AppColors.grey9B9B9B
                                            : AppColors.grey6D6D6D,
                                  ),
                                  onPressed: () {
                                    controller.manualCardNameController.clear();
                                    controller.update();
                                  },
                                )
                                : null,
                      ),
                      onChanged: (value) {
                        controller.update();
                      },
                    ),
                  ),

                  SizedBox(height: 16.h),

                  // Use Manual Entry Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                          controller.manualCardNameController.text
                                  .trim()
                                  .isNotEmpty
                              ? () {
                                // Set the manually entered card name
                                controller.selectedCard =
                                    controller.manualCardNameController.text
                                        .trim();
                                controller.scannedCardName =
                                    controller.manualCardNameController.text
                                        .trim();
                                controller.update();

                                // Show success message
                                showToast(
                                  message:
                                      "${cardNameSet.tr} ${controller.manualCardNameController.text.trim()}",
                                );

                                // Clear the manual entry field
                                controller.manualCardNameController.clear();
                                Get.back();
                              }
                              : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryPurple,
                        foregroundColor: AppColors.whiteColor,
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        elevation: 2,
                        shadowColor: AppColors.primaryPurple.withValues(
                          alpha: 0.4,
                        ),
                      ),
                      icon: Icon(
                        Icons.check_rounded,
                        color: AppColors.whiteColor,
                        size: 20,
                      ),
                      label: Text(
                        useThisCardName.tr,
                        style: AppTextStyle.medium16(
                          color: AppColors.whiteColor,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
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

  Widget _buildNoRecordsFoundWidget1(HomeController controller) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated Icon Container
          Container(
            width: 120.w,
            height: 120.h,
            decoration: BoxDecoration(
              color:
                  isDarkMode() ? AppColors.black1E1E1E : AppColors.greyF5F5F5,
              borderRadius: BorderRadius.circular(60.r),
              border: Border.all(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color:
                      isDarkMode()
                          ? Colors.black.withValues(alpha: 0.1)
                          : Colors.grey.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 60,
              color: isDarkMode() ? AppColors.grey9B9B9B : AppColors.grey6D6D6D,
            ),
          ),

          SizedBox(height: 24.h),

          // Main Title
          Text(
            noCard.tr,
            style: AppTextStyle.bold24(
              color:
                  isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 12.h),

          // Subtitle
          Text(
            controller.searchController.text.isNotEmpty
                ? '${noCardsFound.tr} ${controller.searchController.text}'
                : noCardsFound.tr,
            style: AppTextStyle.medium16(
              color: isDarkMode() ? AppColors.grey9B9B9B : AppColors.grey6D6D6D,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

GetBuilder<HomeController> createCollectionDialog(BuildContext context) {
  return GetBuilder<HomeController>(
    builder: (controller) {
      return AlertDialog(
        insetPadding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        backgroundColor:
            isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        contentPadding: EdgeInsets.zero,
        content: Padding(
          padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 10.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(),
                  Text(
                    createCollection.tr,
                    style: AppTextStyle.semiBold24(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),

                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            isDarkMode()
                                ? AppColors.grey2A2A2A
                                : AppColors.greyF6F6F6,
                      ),
                      padding: EdgeInsets.all(5.r),
                      child: SvgPicture.asset(
                        AppAssets.icClose,
                        colorFilter: ColorFilter.mode(
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                          BlendMode.srcIn,
                        ),
                        height: 14,
                        width: 14,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 15.h),
              Text(
                collectionName.tr,
                textAlign: TextAlign.center,
                style: AppTextStyle.medium20(
                  color:
                      isDarkMode()
                          ? AppColors.whiteColor
                          : AppColors.black0D0C0C,
                ),
              ),
              SizedBox(height: 10.h),
              commonTextfield(
                onChanged: (value) {
                  controller.update();
                },
                controller: controller.collectionNameController,
                hintText: enterYourCollectionName.tr,
              ),
              SizedBox(height: 20.h),
              CommonButton(
                onPressed: () {
                  controller.createCollectionApi(context);
                  Get.back();
                },
                buttonColor:
                    controller.collectionNameController.text.isEmpty
                        ? isDarkMode()
                            ? AppColors.disableColorDark
                            : AppColors.disableColor
                        : AppColors.primaryPurple,
                buttonWidth: double.infinity,
                child: Text(
                  continueText.tr,
                  style: AppTextStyle.medium20(
                    color: AppColors.whiteColor.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

GetBuilder<HomeController> addCollectionDialog(BuildContext context) {
  return GetBuilder<HomeController>(
    builder: (controller) {
      return AlertDialog(
        insetPadding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        backgroundColor:
            isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        contentPadding: EdgeInsets.zero,
        content: Padding(
          padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 10.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(),
                  Text(
                    createNewCollection.tr,
                    style: AppTextStyle.medium22(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),

                  GestureDetector(
                    onTap: () => Get.back(),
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
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                          BlendMode.srcIn,
                        ),
                        height: 12,
                        width: 12,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              Text(
                addCards.tr,
                textAlign: TextAlign.center,
                style: AppTextStyle.medium17(color: AppColors.grey9B9B9B),
              ),
              SizedBox(height: 10.h),
              CommonButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) {
                      return createCollectionDialog(context);
                    },
                  );
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 15.w),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        AppAssets.icAddWhite,
                        width: 16,
                        height: 16,
                      ),
                      SizedBox(width: 12.w),
                      Padding(
                        padding: EdgeInsets.only(bottom: 4.h),
                        child: Text(
                          createCollection.tr,
                          style: AppTextStyle.medium20(
                            color: AppColors.whiteColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

GetBuilder<HomeController> collectionListDialog(BuildContext context) {
  return GetBuilder<HomeController>(
    builder: (controller) {
      return AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 10.w),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        backgroundColor:
            isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        contentPadding: EdgeInsets.zero,
        content: Padding(
          padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 10.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(),
                  Text(
                    addToCollection.tr,
                    style: AppTextStyle.semiBold24(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),

                  GestureDetector(
                    onTap: () => Get.back(),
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
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                          BlendMode.srcIn,
                        ),
                        height: 12,
                        width: 12,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              SizedBox(
                height: 200.h,
                width: Get.width,
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: controller.collectionList.length,
                  separatorBuilder: (BuildContext context, int index) {
                    return SizedBox(height: 10.h);
                  },
                  itemBuilder: (BuildContext context, int index) {
                    CollectionListData data = controller.collectionList[index];
                    return InkWell(
                      onTap: () {
                        controller.selectedCollectionID = data.id;
                        controller.selectedCollectionItems = data.itemCount;
                        controller.update();
                      },
                      child: Row(
                        children: [
                          Icon(
                            controller.selectedCollectionID == data.id
                                ? Icons.check_box
                                : Icons.check_box_outline_blank_rounded,
                            color:
                                controller.selectedCollectionID == data.id
                                    ? AppColors.primaryPurple
                                    : AppColors.blackB3B3B3,
                          ),
                          SizedBox(width: 10.w),
                          SvgPicture.asset(AppAssets.icCollectionIcon),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data.name ?? '',
                                  style: AppTextStyle.medium20(
                                    color:
                                        isDarkMode()
                                            ? AppColors.whiteColor
                                            : AppColors.black0D0C0C,
                                  ),
                                ),

                                Text(
                                  '${data.itemCount.toString()} ${items.tr}',
                                  style: AppTextStyle.medium17(
                                    color: AppColors.grey9B9B9B,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SvgPicture.asset(AppAssets.icArrowRightDark),
                        ],
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 10.h),
              CommonButton(
                buttonWidth: double.infinity,
                onPressed: () {
                  if ((controller.selectedCollectionItems ?? 0) >= 10) {
                    showModalBottomSheet(
                      isScrollControlled: true,
                      context: context,
                      backgroundColor: Colors.transparent,
                      builder: (context) {
                        return DraggableScrollableSheet(
                          initialChildSize: 0.85,
                          // Start at 60% of screen height
                          minChildSize: 0.3,
                          // Minimum 30% of screen height
                          maxChildSize: 0.9,
                          // Maximum 90% of screen height
                          expand: false,
                          builder: (context, scrollController) {
                            return Container(
                              decoration: BoxDecoration(
                                color:
                                    isDarkMode()
                                        ? AppColors.black1E1E1E
                                        : AppColors.whiteColor,
                                borderRadius: BorderRadius.only(
                                  topRight: Radius.circular(20.r),
                                  topLeft: Radius.circular(20.r),
                                ),
                              ),
                              child: PaywallScreen(),
                            );
                          },
                        );
                      },
                    );
                  } else {
                    controller.onTapContinue();
                  }
                },
                child: Text(
                  continueText.tr,
                  style: AppTextStyle.medium20(color: AppColors.whiteColor),
                ),
              ),

              SizedBox(height: 10.h),

              TextButton.icon(
                onPressed: () {
                  Get.back();
                  showDialog(
                    context: context,
                    builder: (context) {
                      return createCollectionDialog(context);
                    },
                  );
                },
                label: Text(
                  createCollection.tr,
                  style: AppTextStyle.medium20(color: AppColors.whiteColor),
                ),
                icon: Icon(Icons.add, color: AppColors.whiteColor, size: 26),
              ),
            ],
          ),
        ),
      );
    },
  );
}
