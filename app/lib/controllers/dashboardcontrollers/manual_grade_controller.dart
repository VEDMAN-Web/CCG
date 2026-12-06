import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui';

import 'package:card_centering/apptheme/app_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart' as dio;
import '../../apiservice/api_service.dart';
import '../../apptheme/app_assets.dart';
import '../../apptheme/app_colors.dart';
import '../../apptheme/app_constants.dart';
import '../../apptheme/app_strings.dart';
import '../../apptheme/app_textstyle.dart';
import '../../model/cardmodel/create_card_model.dart';
import '../../model/collectionmodel/collection_list_model.dart';
import '../../model/response_model.dart';
import '../../pages/dashboard/pages/cardscanning/card_scanner_page.dart';
import '../../pages/dashboard/pages/cardscanning/card_scanning_quality.dart';
import '../../pages/dashboard/pages/cardscanning/handlers/perspective_capture_pipeline.dart';
import '../../pages/dashboard/pages/cardscanning/models/card_scan_result.dart';
import '../../pages/dashboard/pages/cardscanning/perspective_correction_page.dart';
import '../../pages/dashboard/pages/drawerscreen/full_screen_manual_grading.dart';
import '../../pages/dashboard/pages/grade_calculate.dart';
import '../../widgets/common_button.dart';
import '../../widgets/common_textfield.dart';
import '../../widgets/common_widgets.dart';
import 'home_controller.dart';

class ManualGradeController extends GetxController {
  File? frontImage;
  File? backImage;

  String? manualGuideVideo;

  //Front Inner boundaries
  double left = 22, right = 33, top = 20, bottom = 100;
  RxBool isShowLoader = false.obs;

  //Front Outer boundaries
  double outerLeft = 5, outerRight = 5, outerTop = 5, outerBottom = 5;

  // Front border ratios (as percentages of image dimensions)
  double leftRatio = 0.0, rightRatio = 0.0, topRatio = 0.0, bottomRatio = 0.0;
  double outerLeftRatio = 0.0,
      outerRightRatio = 0.0,
      outerTopRatio = 0.0,
      outerBottomRatio = 0.0;

  final double maxValue = 150.0;
  final double minValue = 0.0;
  String horizontalCentering = '';
  String verticalCentering = '';
  String grading = "";
  String? frontPasGrade;
  String? frontBeckettGrade;
  String? frontSgcGrade;
  String? backBeckettGrade;
  String? backSgcGrade;
  String? frontTagGrade;
  String? frontCGCGrade;
  String? backPasGrade;
  String? backTagGrade;
  String? backCGCGrade;

  double centeringScore = 0.0;
  final double gap = 0;

  double lrRatio = 0.0;
  double tbRatio = 0.0;
  double outerLrRatio = 0.0;
  double outerTbRatio = 0.0;
  double gapLeft = 0.0;
  double gapRight = 0.0;
  double gapTop = 0.0;
  double gapBottom = 0.0;

  //Back Inner boundaries
  double leftBack = 22, rightBack = 22, topBack = 22, bottomBack = 22;

  //Back Outer boundaries
  double outerLeftBack = 10,
      outerRightBack = 10,
      outerTopBack = 10,
      outerBottomBack = 10;

  // Back border ratios (as percentages of image dimensions)
  double leftRatioBack = 0.0,
      rightRatioBack = 0.0,
      topRatioBack = 0.0,
      bottomRatioBack = 0.0;
  double outerLeftRatioBack = 0.0,
      outerRightRatioBack = 0.0,
      outerTopRatioBack = 0.0,
      outerBottomRatioBack = 0.0;

  final double maxValueBack = 150.0;
  final double minValueBack = 0.0;
  String horizontalCenteringBack = '';
  String verticalCenteringBack = '';
  String gradingBack = "";

  double centeringScoreBack = 0.0;
  final double gapBack = 0;

  double lrRatioBack = 0.0;
  double tbRatioBack = 0.0;
  double outerLrRatioBack = 0.0;
  double outerTbRatioBack = 0.0;
  double gapLeftBack = 0.0;
  double gapRightBack = 0.0;
  double gapTopBack = 0.0;
  double gapBottomBack = 0.0;

  RxBool isFront = false.obs;
  RxBool isBack = false.obs;

  CreateCardData? createCardData;

  TextEditingController collectionNameController = TextEditingController();
  List<CollectionListData> collectionList = [];
  String? selectedCollectionID;
  int? selectedCollectionItems;

  // //Pick Image
  // pickImage({required ImageSource source, required bool isFront}) async {
  //   final ImagePicker imagePicker = ImagePicker();
  //   final XFile? pickedFile = await imagePicker.pickImage(source: source);
  //   if (pickedFile != null) {
  //     // Crop the image after picking
  //     // final CroppedFile? croppedFile = await ImageCropper().cropImage(
  //     //   sourcePath: pickedFile.path,
  //     //
  //     //   // aspectRatio: CropAspectRatio(ratioX: 200, ratioY: 200), // Removed to use image's original ratio
  //     //   uiSettings: [
  //     //     AndroidUiSettings(
  //     //       toolbarTitle: cropImage.tr,
  //     //       toolbarColor: Colors.black,
  //     //       toolbarWidgetColor: Colors.white,
  //     //       statusBarColor: Colors.black,
  //     //
  //     //       initAspectRatio: CropAspectRatioPreset.original,
  //     //       lockAspectRatio: false,
  //     //
  //     //       // The following line helps ensure the toolbar is below the status bar on new cropper versions
  //     //       // If your cropper version supports it, this will help with SafeArea
  //     //       // You can remove the comment if your version supports it:
  //     //       // showCropGrid: true, // (Optional) Example of using new options
  //     //     ),
  //     //     IOSUiSettings(title: cropImage.tr),
  //     //   ],
  //     // );
  //     // if (croppedFile == null) return;
  //     // final File imageFile = File(croppedFile.path);
  //     if (isFront) {
  //       Get.to(
  //         () => FullManualGradingPage(
  //           selectedImage: File(pickedFile.path),
  //           isFront: true,
  //           onSave: () async {
  //             frontImage = File(pickedFile.path);
  //             onFrontChange(true);
  //             realTimeFrontBorderChange();
  //             centeringScore = calculateFrontCentering();
  //             await startCreateCardProcessInIsolate();
  //           },
  //         ),
  //       );
  //     } else {
  //       Get.to(
  //         () => FullManualGradingPage(
  //           selectedImage: File(pickedFile.path),
  //           isFront: false,
  //           onSave: () async {
  //             backImage = File(pickedFile.path);
  //             onBackChange(true);
  //             realTimeBackBorderChange();
  //             centeringScoreBack = calculateBackCentering();
  //             await updateCardApi();
  //           },
  //         ),
  //       );
  //     }
  //     update();
  //   }
  // }

  Future<void> createCollectionApi(BuildContext context) async {
    setLoader(true);
    try {
      ResponseModel response = await ApiService.createCollectionApi(
        collectionName: collectionNameController.text,
      );
      debugPrint("Create Collection Response: ${response.body}");

      if (response.status == true) {
        setLoader(false);
        showToast(message: response.message);
        await fetchCollectionList();
        collectionNameController.clear();
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (context) {
              return collectionListDialog(context);
            },
          );
        }

        update();
      } else {
        debugPrint("Collection List Error: ${response.message}");
        setLoader(false);
        showToast(message: response.message);
      }
    } catch (e) {
      setLoader(false);
      showToast(message: e.toString());
      debugPrint("Collection List Catch Error: $e");
    } finally {
      setLoader(false);
    }
  }

  GetBuilder<ManualGradeController> collectionListDialog(BuildContext context) {
    return GetBuilder<ManualGradeController>(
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
                      CollectionListData data =
                          controller.collectionList[index];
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
                    // if ((controller.selectedCollectionItems ?? 0) >= 10) {
                    // showModalBottomSheet(
                    //   constraints: BoxConstraints(
                    //     maxHeight: MediaQuery.of(context).size.height * 0.8,
                    //     minHeight: MediaQuery.of(context).size.height * 0.8,
                    //   ),
                    //   isScrollControlled: true,
                    //   context: context,
                    //   builder: (context) {
                    //     return PaywallScreen();
                    //   },
                    // );
                    // } else {
                    controller.onTapContinue();
                    // }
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
                        return controller.createCollectionDialog(context);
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

  GetBuilder<ManualGradeController> createCollectionDialog(
    BuildContext context,
  ) {
    return GetBuilder<ManualGradeController>(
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
                    update();
                  },
                  controller: collectionNameController,
                  hintText: enterYourCollectionName.tr,
                ),
                SizedBox(height: 20.h),
                CommonButton(
                  onPressed:
                      collectionNameController.text.isEmpty
                          ? () {}
                          : () {
                            createCollectionApi(context);
                            Get.back();
                          },
                  buttonColor:
                      collectionNameController.text.isEmpty
                          ? isDarkMode()
                              ? AppColors.disableColorDark
                              : AppColors.disableColor
                          : AppColors.primaryPurple,
                  buttonWidth: double.infinity,
                  child: Text(
                    continueText.tr,
                    style: AppTextStyle.medium20(
                      color:
                          collectionNameController.text.isNotEmpty
                              ? Colors.white
                              : AppColors.whiteColor.withValues(alpha: 0.4),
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

  Future<void> onTapContinue() async {
    if (selectedCollectionID == null) {
      // fluttertoast now returns Future<bool?>; await and exit without
      // forwarding the result through this Future<void>.
      await showToast(message: selectCollection.tr);
      return;
    }
    await saveCardInCollectionApi(
      cardID: createCardData?.id ?? '',
      collectionID: selectedCollectionID ?? '',
    );
  }

  Future<void> saveCardInCollectionApi({
    required String cardID,
    required String collectionID,
  }) async {
    Get.back();
    setLoader(true);
    try {
      Map<String, dynamic> data = {
        "cardId": cardID,
        "collectionId": collectionID,
      };
      ResponseModel response = await ApiService.saveCardToCollection(
        data: data,
      );
      dev.log('${response.toJson()}');
      showToast(message: response.message);
      setLoader(false);
    } catch (e) {
      setLoader(false);
    }
  }

  Future<void> fetchCollectionList() async {
    setLoader(true);
    update();
    try {
      ResponseModel response = await ApiService.collectionListApi();

      if (response.status == true && response.body is List) {
        try {
          final List<Map<String, dynamic>> collectionListList =
              List<Map<String, dynamic>>.from(response.body);

          collectionList =
              collectionListList
                  .map((e) => CollectionListData.fromJson(e))
                  .toList();
          update();
          setLoader(false);
        } catch (e) {
          debugPrint("Collection List Parsing Error: $e");
          setLoader(false);
        }
      } else {
        debugPrint("Collection List Error: ${response.message}");
        setLoader(false);
      }
    } catch (e) {
      setLoader(false);

      debugPrint("Collection List Catch Error: $e");
    } finally {
      setLoader(false);
    }
  }

  Future<void> onTapAddToCollection(BuildContext context) async {
    selectedCollectionID = null;
    selectedCollectionItems = null;
    setLoader(true);
    try {
      await fetchCollectionList();
      setLoader(false);
      if (collectionList.isEmpty) {
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (context) {
              return addCollectionDialog(context);
            },
          );
        }
      } else {
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (context) {
              return collectionListDialog(context);
            },
          );
        }
      }
    } catch (e) {
      setLoader(false);
      dev.log('ON TAP ADD TO COLLECTION :: ERROR :: $e');
    }
  }

  GetBuilder<ManualGradeController> addCollectionDialog(BuildContext context) {
    return GetBuilder<ManualGradeController>(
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

  /// Grading UI container size for an image (20% handle margin, aspect-safe).
  static Size computeGradingContainerSize(Size imagePixelSize, Size viewport) {
    final maxContainerWidth = viewport.width * 0.95;
    final maxContainerHeight = viewport.height * 0.7;
    final maxImageWidth = maxContainerWidth / 1.2;
    final maxImageHeight = maxContainerHeight / 1.2;

    final imageAspectRatio = imagePixelSize.width / imagePixelSize.height;
    final maxAspectRatio = maxImageWidth / maxImageHeight;

    double baseWidth;
    double baseHeight;
    if (imageAspectRatio > maxAspectRatio) {
      baseWidth = maxImageWidth;
      baseHeight = maxImageWidth / imageAspectRatio;
    } else {
      baseHeight = maxImageHeight;
      baseWidth = maxImageHeight * imageAspectRatio;
    }

    var containerWidth = baseWidth * 1.2;
    var containerHeight = baseHeight * 1.2;

    final scaleDown = math.min(
      1.0,
      math.min(
        maxContainerWidth / containerWidth,
        maxContainerHeight / containerHeight,
      ),
    );
    return Size(containerWidth * scaleDown, containerHeight * scaleDown);
  }

  /// Expands the outer guide rect in image pixels (e.g. right edge outward).
  static Rect tuneOuterGuideRect(Rect outer, Size imagePixelSize) {
    final w = imagePixelSize.width;
    final h = imagePixelSize.height;
    final expandL = CardScanningQuality.manualGradingOuterExpandLeftPx;
    final expandR = CardScanningQuality.manualGradingOuterExpandRightPx;
    final expandT = CardScanningQuality.manualGradingOuterExpandTopPx;
    final expandB = CardScanningQuality.manualGradingOuterExpandBottomPx;

    return Rect.fromLTRB(
      (outer.left - expandL).clamp(0.0, w),
      (outer.top - expandT).clamp(0.0, h),
      (outer.right + expandR).clamp(0.0, w),
      (outer.bottom + expandB).clamp(0.0, h),
    );
  }

  /// Maps image-pixel guide rects to [Positioned] insets inside a grading
  /// container (BoxFit.contain layout).
  static Map<String, double> containerInsetsFromImageRects({
    required Rect inner,
    required Rect outer,
    required Size imagePixelSize,
    required Size containerSize,
    double minInnerInsetPx = CardScanningQuality.manualGradingInnerInsetPx,
  }) {
    final tunedOuter = tuneOuterGuideRect(outer, imagePixelSize);

    final scale = math.min(
      containerSize.width / imagePixelSize.width,
      containerSize.height / imagePixelSize.height,
    );
    final displayW = imagePixelSize.width * scale;
    final displayH = imagePixelSize.height * scale;
    final offsetX = (containerSize.width - displayW) / 2;
    final offsetY = (containerSize.height - displayH) / 2;

    var innerLeft = offsetX + inner.left * scale;
    var innerTop = offsetY + inner.top * scale;
    var innerRight = containerSize.width - (offsetX + inner.right * scale);
    var innerBottom = containerSize.height - (offsetY + inner.bottom * scale);

    final outerLeft = offsetX + tunedOuter.left * scale;
    final outerTop = offsetY + tunedOuter.top * scale;
    final outerRight =
        containerSize.width - (offsetX + tunedOuter.right * scale);
    final outerBottom =
        containerSize.height - (offsetY + tunedOuter.bottom * scale);

    if (innerLeft < outerLeft + minInnerInsetPx) {
      innerLeft = outerLeft + minInnerInsetPx;
    }
    if (innerTop < outerTop + minInnerInsetPx) {
      innerTop = outerTop + minInnerInsetPx;
    }
    if (innerRight < outerRight + minInnerInsetPx) {
      innerRight = outerRight + minInnerInsetPx;
    }
    if (innerBottom < outerBottom + minInnerInsetPx) {
      innerBottom = outerBottom + minInnerInsetPx;
    }

    final cw = containerSize.width;
    final ch = containerSize.height;
    return {
      'left': innerLeft.clamp(0.0, cw),
      'right': innerRight.clamp(0.0, cw),
      'top': innerTop.clamp(0.0, ch),
      'bottom': innerBottom.clamp(0.0, ch),
      'outerLeft': outerLeft.clamp(0.0, cw),
      'outerRight': outerRight.clamp(0.0, cw),
      'outerTop': outerTop.clamp(0.0, ch),
      'outerBottom': outerBottom.clamp(0.0, ch),
    };
  }

  // Helper method to calculate initial border values based on image dimensions
  Future<Map<String, double>> calculateInitialBorderValues(
    File imageFile,
  ) async {
    try {
      final imageBytes = await imageFile.readAsBytes();
      final decodedImage = await decodeImageFromList(imageBytes);

      final imageWidth = decodedImage.width.toDouble();
      final imageHeight = decodedImage.height.toDouble();

      // Max container size
      final maxContainerWidth = Get.width * 0.95;
      final maxContainerHeight = Get.height * 0.7;

      // Leave room for adjustment handles
      final maxImageWidth = maxContainerWidth / 1.2;
      final maxImageHeight = maxContainerHeight / 1.2;

      final imageAspectRatio = imageWidth / imageHeight;
      final maxAspectRatio = maxImageWidth / maxImageHeight;

      double baseWidth;
      double baseHeight;

      if (imageAspectRatio > maxAspectRatio) {
        baseWidth = maxImageWidth;
        baseHeight = maxImageWidth / imageAspectRatio;
      } else {
        baseHeight = maxImageHeight;
        baseWidth = maxImageHeight * imageAspectRatio;
      }

      // Container with extra space
      double containerWidth = baseWidth * 1.2;
      double containerHeight = baseHeight * 1.2;

      if (containerWidth > maxContainerWidth) {
        containerWidth = maxContainerWidth;
      }

      if (containerHeight > maxContainerHeight) {
        containerHeight = maxContainerHeight;
      }

      // Space around image
      final leftRightOffset = (containerWidth - baseWidth) / 2;
      final topBottomOffset = (containerHeight - baseHeight) / 2;

      const double outerBase = -5.0;
      final innerInset = CardScanningQuality.manualGradingInnerInsetPx;
      final expandR = CardScanningQuality.manualGradingOuterExpandRightPx;
      final expandL = CardScanningQuality.manualGradingOuterExpandLeftPx;
      final expandT = CardScanningQuality.manualGradingOuterExpandTopPx;
      final expandB = CardScanningQuality.manualGradingOuterExpandBottomPx;

      final initialOuterLeft = leftRightOffset + outerBase - expandL;
      final initialOuterRight = leftRightOffset + outerBase - expandR;
      final initialOuterTop = topBottomOffset + outerBase - expandT;
      final initialOuterBottom = topBottomOffset + outerBase - expandB;

      final initialLeft = initialOuterLeft + innerInset;
      final initialRight = initialOuterRight + innerInset;
      final initialTop = initialOuterTop + innerInset;
      final initialBottom = initialOuterBottom + innerInset;

      debugPrint('=== Image Border Calculation ===');
      debugPrint('Image Size: ${imageWidth}x$imageHeight');
      debugPrint('Base Size: ${baseWidth}x$baseHeight');
      debugPrint('Container Size: ${containerWidth}x$containerHeight');
      debugPrint(
        'Inner Borders: '
        'L=$initialLeft, '
        'R=$initialRight, '
        'T=$initialTop, '
        'B=$initialBottom',
      );

      return {
        'initialLeft': initialLeft,
        'initialRight': initialRight,
        'initialTop': initialTop,
        'initialBottom': initialBottom,
        'initialOuterLeft': initialOuterLeft,
        'initialOuterRight': initialOuterRight,
        'initialOuterTop': initialOuterTop,
        'initialOuterBottom': initialOuterBottom,
      };
    } catch (e) {
      debugPrint('Error calculating initial border values: $e');
      // Fallback to default values
      return {
        'initialLeft': 5.0,
        'initialRight': 5.0,
        'initialTop': 5.0,
        'initialBottom': 5.0,
        'initialOuterLeft': 2.0,
        'initialOuterRight': 2.0,
        'initialOuterTop': 2.0,
        'initialOuterBottom': 2.0,
      };
    }
  }

  /// Like [calculateInitialBorderValues], but uses card edge rectangles
  /// detected by the real-time scanner so the inner AND outer borders start
  /// exactly on the card edges the user confirmed in the scanner preview
  /// instead of the default image-edge fallback.
  ///
  /// [cardInnerRect] / [cardOuterRect] are in pixel coordinates of the image
  /// at [imageFile]. [cardOuterRect] is optional — when omitted the outer
  /// borders snap to the container edges (legacy behaviour).
  Future<Map<String, double>> calculateInitialBorderValuesFromCardRect(
    File imageFile,
    Rect cardInnerRect,
    Size imagePixelSize, {
    Rect? cardOuterRect,
  }) async {
    try {
      final imageWidth = imagePixelSize.width;
      final imageHeight = imagePixelSize.height;
      if (imageWidth <= 0 || imageHeight <= 0) {
        return calculateInitialBorderValues(imageFile);
      }

      final containerSize = computeGradingContainerSize(
        imagePixelSize,
        Size(Get.width, Get.height),
      );
      final containerWidth = containerSize.width;
      final containerHeight = containerSize.height;
      final outer =
          cardOuterRect ?? Rect.fromLTWH(0, 0, imageWidth, imageHeight);

      final insets = containerInsetsFromImageRects(
        inner: cardInnerRect,
        outer: outer,
        imagePixelSize: imagePixelSize,
        containerSize: containerSize,
      );

      debugPrint('=== Image Border Calculation (from card rect) ===');
      debugPrint('Image Size: ${imageWidth}x$imageHeight');
      debugPrint('Container: ${containerWidth}x$containerHeight');
      debugPrint('Card inner rect: $cardInnerRect');
      debugPrint('Card outer rect: $cardOuterRect');
      debugPrint('Insets: $insets');

      return {
        'initialLeft': insets['left']!,
        'initialRight': insets['right']!,
        'initialTop': insets['top']!,
        'initialBottom': insets['bottom']!,
        'initialOuterLeft': insets['outerLeft']!,
        'initialOuterRight': insets['outerRight']!,
        'initialOuterTop': insets['outerTop']!,
        'initialOuterBottom': insets['outerBottom']!,
        'containerWidth': containerWidth,
        'containerHeight': containerHeight,
      };
    } catch (e) {
      debugPrint('Error calculating borders from card rect: $e');
      return calculateInitialBorderValues(imageFile);
    }
  }

  Future<void> scanPhoto({required bool isFront}) async {
    final scanResult = await Get.to<CardScanResult?>(
      () => const CardScannerPage(),
      transition: Transition.rightToLeftWithFade,
      fullscreenDialog: true,
    );

    if (scanResult == null || scanResult.imagePath.isEmpty) return;

    final sourceFile = File(scanResult.imagePath);

    try {
      // Show progress on the manual grading screen as soon as we return from
      // the scanner while OpenCV warp + border detection run.
      setLoader(true);
      final auto = await PerspectiveCapturePipeline.autoWarpIfDetected(
        imageFile: sourceFile,
        cardOuterRect: scanResult.cardOuterRect,
        hintImageSize: scanResult.imageSize,
        detectedStreamRect: scanResult.detectedStreamRect,
        streamSize: scanResult.streamSize,
      );

      late final File gradedImage;
      File? cornerSourceImage;
      List<Offset>? perspectiveCorners;

      if (auto != null) {
        gradedImage = auto.warpedFile;
        cornerSourceImage = auto.sourceImage;
        perspectiveCorners = auto.sourceCorners;
      } else {
        setLoader(false);
        final warpedFile = await Get.to<File?>(
          () => PerspectiveCorrectionPage(
            imageFile: sourceFile,
            cardOuterRect: scanResult.cardOuterRect,
            hintImageSize: scanResult.imageSize,
            detectedStreamRect: scanResult.detectedStreamRect,
            streamSize: scanResult.streamSize,
            isFront: isFront,
          ),
          transition: Transition.fadeIn,
        );
        if (warpedFile == null) return;
        setLoader(true);
        gradedImage = warpedFile;
        cornerSourceImage = sourceFile;
      }

      final initialBorders = await calculateInitialBorderValues(gradedImage);
      setLoader(false);

      await _openFullManualGradingPage(
        gradedImage: gradedImage,
        isFront: isFront,
        initialBorders: initialBorders,
        sourceImage: cornerSourceImage,
        perspectiveCorners: perspectiveCorners,
        scanCapture: scanResult,
        onSave: () async {
          if (isFront) {
            Get.find<HomeController>().frontImage = frontImage;
            Get.find<HomeController>().isFront.value = true;
            Get.find<HomeController>().update();
            onFrontChange(true);
            realTimeFrontBorderChange();
            centeringScore = calculateFrontCentering();
            await startCreateCardProcessInIsolate();
            // Navigation to preview is handled in FullManualGradingPage.saveAlignment.
          } else {
            Get.find<HomeController>().backImage = backImage;
            Get.find<HomeController>().isBack.value = true;
            Get.find<HomeController>().update();
            onBackChange(true);
            realTimeBackBorderChange();
            centeringScoreBack = calculateBackCentering();
            await updateCardApi();
            // Stay on the existing preview screen — saveAlignment pops grading page.
            update();
          }
        },
      );
      update();
    } catch (e) {
      setLoader(false);
      debugPrint('Error opening manual grading: $e');
      showToast(message: 'Failed to process image. Please try again.');
    }
  }

  Future<void> _openFullManualGradingPage({
    required File gradedImage,
    required bool isFront,
    required Map<String, double> initialBorders,
    required VoidCallback onSave,
    File? sourceImage,
    List<Offset>? perspectiveCorners,
    CardScanResult? scanCapture,
  }) async {
    return Get.to(
      () => FullManualGradingPage(
        selectedImage: gradedImage,
        isFront: isFront,
        sourceImage: sourceImage,
        perspectiveCorners: perspectiveCorners,
        scanCapture: scanCapture,
        initialLeft: initialBorders['initialLeft'],
        initialRight: initialBorders['initialRight'],
        initialTop: initialBorders['initialTop'],
        initialBottom: initialBorders['initialBottom'],
        initialOuterLeft: initialBorders['initialOuterLeft'],
        initialOuterRight: initialBorders['initialOuterRight'],
        initialOuterTop: initialBorders['initialOuterTop'],
        initialOuterBottom: initialBorders['initialOuterBottom'],
        onSave: onSave,
      ),
    );
  }

  void setLoader(bool value) {
    isShowLoader.value = value;
    update();
  }

  Future<void> startCreateCardProcessInIsolate() async {
    // CCG guest mode: results are shown, saving needs an account.
    if (!await isLoggedIn()) {
      await countGuestScan();
      setLoader(false);
      showToast(message: "Sign in to save this scan to your collection.");
      return;
    }
    setLoader(true);
    ReceivePort mainReceivePort = ReceivePort();

    // ✅ Get the root isolate token
    final RootIsolateToken rootToken = RootIsolateToken.instance!;

    // ✅ Create a message map with token and port
    final Map<String, dynamic> isolateParams = {
      'sendPort': mainReceivePort.sendPort,
      'token': rootToken,
    };

    // ✅ Start the isolate
    await Isolate.spawn(createCardInIsolate, isolateParams);

    SendPort? isolateSendPort;

    // ✅ Listen for messages from the isolate
    mainReceivePort.listen((message) async {
      if (message is SendPort) {
        isolateSendPort = message;

        // Build the request body on the main thread
        final requestBody = {"body": await createCardRequestBody()};

        isolateSendPort?.send(requestBody);
      } else if (message != null && message is Map<String, dynamic>) {
        if (message['status'] == true) {
          ResponseModel response = ResponseModel.fromJson(message);
          //Error
          if (response.body != null) {
            createCardData = CreateCardData.fromJson(response.body);
          }
          dev.log("Isolate Success: ${response.toJson()}");
          setLoader(false);
          if (response.message.isNotEmpty) {
            showToast(message: response.message);
          }
        } else {
          setLoader(false);

          dev.log("Isolate Error: ${message['error']}");
          showToast(message: "Error: ${message['error']}");
        }
      } else if (message == null) {
        setLoader(false);

        showToast(message: "Something went wrong. please try again");
      }
    });
  }

  Future<Map<String, dynamic>> createCardRequestBody() async {
    final backDetails = {
      "left_right": horizontalCenteringBack,
      "bottom_top": verticalCenteringBack,
      "centering": gradingBack,
      // "ai_Grade":
      // "${backCardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${backCardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side": 'Back',
      "category": 'My Card',
    };
    final frontDetails = {
      "left_right": horizontalCentering,
      "bottom_top": verticalCentering,
      "centering": grading,
      // "ai_Grade":
      // "${cardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${cardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side": 'Front',
      "category": 'My Card',
    };

    return {
      "frontImageFile":
          frontImage != null
              ? await dio.MultipartFile.fromFile(frontImage!.path)
              : '',
      "backImageFile":
          backImage != null
              ? await dio.MultipartFile.fromFile(backImage!.path)
              : '',
      "frontDetails": jsonEncode(frontDetails),
      "backDetails": jsonEncode(backDetails),
      // "priceCheckerDetails": jsonEncode(priceDetails),
    };
  }

  //Update Card API
  Future<void> updateCardApi() async {
    if (!await isLoggedIn()) {
      setLoader(false);
      return;
    }
    setLoader(true);
    final backDetails = {
      "left_right": horizontalCenteringBack,
      "bottom_top": verticalCenteringBack,
      "centering": gradingBack,
      // "ai_Grade":
      // "${backCardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${backCardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side": 'Back',
      "category": 'My Card',
    };
    final frontDetails = {
      "left_right": horizontalCentering,
      "bottom_top": verticalCentering,
      "centering": grading,
      // "ai_Grade":
      // "${cardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${cardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side": 'Front',
      "category": 'My Card',
    };
    final updateCardRequestBody = {
      "frontImageFile":
          frontImage != null
              ? await dio.MultipartFile.fromFile(frontImage!.path)
              : '',
      "backImageFile":
          backImage != null
              ? await dio.MultipartFile.fromFile(backImage!.path)
              : '',
      "frontDetails": jsonEncode(frontDetails),
      "backDetails": jsonEncode(backDetails),
      // "priceCheckerDetails": jsonEncode(priceDetails),
    };
    dev.log("Update Card API Body === $updateCardRequestBody");
    try {
      ResponseModel response = await ApiService.updateCardApi(
        body: updateCardRequestBody,
        cardId: createCardData?.id ?? '',
      );

      dev.log("Update Card API Response === ${response.toJson()}");

      if (response.status == true) {
        setLoader(false);
        showToast(message: response.message);
      } else {
        setLoader(false);

        showToast(message: response.message);
      }
    } catch (error) {
      debugPrint('Update Card Cache Error ${error.toString()}');
      setLoader(false);
      String errorMessage = getCatchFinalErrorMsg(error);
      showToast(message: errorMessage);
    }
  }

  Future<void> calculateCardGrad(bool isFront) async {
    setLoader(true);
    Map<String, dynamic> body = {};
    if (isFront) {
      body = {
        "L/R": horizontalCentering.replaceAll("/", ","),
        "T/B": verticalCentering.replaceAll("/", ","),
      };
    } else {
      body = {
        "L/R": horizontalCenteringBack.replaceAll("/", ","),
        "T/B": verticalCenteringBack.replaceAll("/", ","),
      };
    }
    try {
      ResponseModel response = await ApiService.calculateCardGradApi(
        body: body,
      );

      dev.log("Create Card API Response === ${response.toJson()}");

      if (response.status == true) {
        if (isFront) {
          frontPasGrade = response.body['PSA'].toString();
          frontTagGrade = response.body['TAG'].toString();
          frontCGCGrade = response.body['CGC'].toString();
          frontSgcGrade = response.body['SGC'].toString();
          frontBeckettGrade = response.body['Beckett'].toString();
        } else {
          backPasGrade = response.body['PSA'].toString();
          backTagGrade = response.body['TAG'].toString();
          backCGCGrade = response.body['CGC'].toString();
          backSgcGrade = response.body['SGC'].toString();
          backBeckettGrade = response.body['Beckett'].toString();
        }
        update();
        setLoader(false);
      } else {
        setLoader(false);
      }
    } catch (error) {
      debugPrint('Update Card Cache Error ${error.toString()}');
      String errorMessage = getCatchFinalErrorMsg(error);
      showToast(message: errorMessage);
      setLoader(false);
    }
  }

  double calculateFrontCentering() {
    double horizontalRatio = left / (left + right);
    double verticalRatio = top / (top + bottom);
    return ((horizontalRatio + verticalRatio) / 2) * 100;
  }

  double calculateBackCentering() {
    double horizontalRatio = leftBack / (leftBack + rightBack);
    double verticalRatio = topBack / (topBack + bottomBack);
    return ((horizontalRatio + verticalRatio) / 2) * 100;
  }

  void adjustFrontInnerBorder(String direction, double delta) {
    switch (direction) {
      case "left":
        left = (left + delta).clamp(minValue, maxValue);
        if (outerLeft + gap > left) {
          outerLeft = left - gap;
        }
        break;
      case "right":
        right = (right - delta).clamp(minValue, maxValue);
        if (outerRight + gap > right) {
          outerRight = right - gap;
        }
        break;
      case "top":
        top = (top + delta).clamp(minValue, maxValue);
        if (outerTop + gap > top) {
          outerTop = top - gap;
        }
        break;
      case "bottom":
        bottom = (bottom - delta).clamp(minValue, maxValue);
        if (outerBottom + gap > bottom) {
          outerBottom = bottom - gap;
        }
        break;
    }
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

    debugPrint("Horizontal Centering: ${result['horizontalCentering']}%");
    debugPrint("Vertical Centering: ${result['verticalCentering']}%");
    debugPrint("Grading Score: ${result['grading']}");
    horizontalCentering = result['horizontalCentering'];
    verticalCentering = result['verticalCentering'];
    grading = result['grading'];
    realTimeFrontBorderChange();
    centeringScore = calculateFrontCentering();
    update();
  }

  void adjustFrontOuterBorder(String direction, double delta) {
    switch (direction) {
      case "left":
        outerLeft = (outerLeft + delta).clamp(minValue, maxValue);
        if (outerLeft + gap > left) {
          left = outerLeft + gap;
        }
        break;
      case "right":
        outerRight = (outerRight - delta).clamp(minValue, maxValue);
        if (outerRight + gap > right) {
          right = outerRight + gap;
        }
        break;
      case "top":
        outerTop = (outerTop + delta).clamp(minValue, maxValue);
        if (outerTop + gap > top) {
          top = outerTop + gap;
        }
        break;
      case "bottom":
        outerBottom = (outerBottom - delta).clamp(minValue, maxValue);
        if (outerBottom + gap > bottom) {
          bottom = outerBottom + gap;
        }
        break;
    }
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

    debugPrint("Horizontal Centering: ${result['horizontalCentering']}%");
    debugPrint("Vertical Centering: ${result['verticalCentering']}%");
    debugPrint("Grading Score: ${result['grading']}");
    horizontalCentering = result['horizontalCentering'];
    verticalCentering = result['verticalCentering'];
    grading = result['grading'];

    realTimeFrontBorderChange();
    centeringScore = calculateFrontCentering();

    update();
  }

  void realTimeFrontBorderChange() {
    lrRatio = left / (left + right);
    tbRatio = top / (top + bottom);

    outerLrRatio = outerLeft / (outerLeft + outerRight);
    outerTbRatio = outerTop / (outerTop + outerBottom);

    gapLeft = (left - outerLeft).clamp(0, double.infinity);
    gapRight = (right - outerRight).clamp(0, double.infinity);
    gapTop = (top - outerTop).clamp(0, double.infinity);
    gapBottom = (bottom - outerBottom).clamp(0, double.infinity);
  }

  void adjustBackInnerBorder(String direction, double delta) {
    switch (direction) {
      case "left":
        leftBack = (leftBack + delta).clamp(minValueBack, maxValueBack);
        if (outerLeftBack + gapBack > leftBack) {
          outerLeftBack = leftBack - gapBack;
        }
        break;
      case "right":
        rightBack = (rightBack - delta).clamp(minValueBack, maxValueBack);
        if (outerRightBack + gapBack > rightBack) {
          outerRightBack = rightBack - gapBack;
        }
        break;
      case "top":
        topBack = (topBack + delta).clamp(minValueBack, maxValueBack);
        if (outerTopBack + gapBack > topBack) {
          outerTopBack = topBack - gapBack;
        }
        break;
      case "bottom":
        bottomBack = (bottomBack - delta).clamp(minValueBack, maxValueBack);
        if (outerBottomBack + gapBack > bottomBack) {
          outerBottomBack = bottomBack - gapBack;
        }
        break;
    }
    var result = CardGradingCalculator.calculateGradingScore(
      innerLeft: leftBack,
      innerRight: rightBack,
      innerTop: topBack,
      innerBottom: bottomBack,
      outerLeft: outerLeftBack,
      outerRight: outerRightBack,
      outerTop: outerTopBack,
      outerBottom: outerBottomBack,
    );

    debugPrint("Horizontal Centering: ${result['horizontalCentering']}%");
    debugPrint("Vertical Centering: ${result['verticalCentering']}%");
    debugPrint("Grading Score: ${result['grading']}");
    horizontalCenteringBack = result['horizontalCentering'];
    verticalCenteringBack = result['verticalCentering'];
    gradingBack = result['grading'];
    realTimeBackBorderChange();
    centeringScoreBack = calculateBackCentering();
    update();
  }

  void adjustBackOuterBorder(String direction, double delta) {
    switch (direction) {
      case "left":
        outerLeftBack = (outerLeftBack + delta).clamp(
          minValueBack,
          maxValueBack,
        );
        if (outerLeftBack + gapBack > leftBack) {
          leftBack = outerLeftBack + gapBack;
        }
        break;
      case "right":
        outerRightBack = (outerRightBack - delta).clamp(
          minValueBack,
          maxValueBack,
        );
        if (outerRightBack + gapBack > rightBack) {
          rightBack = outerRightBack + gapBack;
        }
        break;
      case "top":
        outerTopBack = (outerTopBack + delta).clamp(minValueBack, maxValueBack);
        if (outerTopBack + gapBack > topBack) {
          topBack = outerTopBack + gapBack;
        }
        break;
      case "bottom":
        outerBottomBack = (outerBottomBack - delta).clamp(
          minValueBack,
          maxValueBack,
        );
        if (outerBottomBack + gapBack > bottomBack) {
          bottomBack = outerBottomBack + gapBack;
        }
        break;
    }
    var result = CardGradingCalculator.calculateGradingScore(
      innerLeft: leftBack,
      innerRight: rightBack,
      innerTop: topBack,
      innerBottom: bottomBack,
      outerLeft: outerLeftBack,
      outerRight: outerRightBack,
      outerTop: outerTopBack,
      outerBottom: outerBottomBack,
    );

    debugPrint("Horizontal Centering: ${result['horizontalCentering']}%");
    debugPrint("Vertical Centering: ${result['verticalCentering']}%");
    debugPrint("Grading Score: ${result['grading']}");
    horizontalCenteringBack = result['horizontalCentering'];
    verticalCenteringBack = result['verticalCentering'];
    gradingBack = result['grading'];

    realTimeBackBorderChange();
    centeringScoreBack = calculateBackCentering();

    update();
  }

  void realTimeBackBorderChange() {
    lrRatioBack = leftBack / (leftBack + rightBack);
    tbRatioBack = topBack / (topBack + bottomBack);

    outerLrRatioBack = outerLeftBack / (outerLeftBack + outerRightBack);
    outerTbRatioBack = outerTopBack / (outerTopBack + outerBottomBack);

    gapLeftBack = (leftBack - outerLeftBack).clamp(0, double.infinity);
    gapRightBack = (rightBack - outerRightBack).clamp(0, double.infinity);
    gapTopBack = (topBack - outerTopBack).clamp(0, double.infinity);
    gapBottomBack = (bottomBack - outerBottomBack).clamp(0, double.infinity);
  }

  void onFrontChange(bool isFrontSide) {
    isFront.value = isFrontSide;
    isBack.value = false;
  }

  void onBackChange(bool isBackSide) {
    isBack.value = isBackSide;
    isFront.value = false;
  }

  // Add method to calculate grading score
  Map<String, dynamic> calculateGradingScore({
    required double innerLeft,
    required double innerRight,
    required double innerTop,
    required double innerBottom,
    required double outerLeft,
    required double outerRight,
    required double outerTop,
    required double outerBottom,
  }) {
    return CardGradingCalculator.calculateGradingScore(
      innerLeft: innerLeft,
      innerRight: innerRight,
      innerTop: innerTop,
      innerBottom: innerBottom,
      outerLeft: outerLeft,
      outerRight: outerRight,
      outerTop: outerTop,
      outerBottom: outerBottom,
    );
  }

  /// Apply [CardScanResult] guide rects to front or back border fields.
  Future<void> seedBordersFromScanResult(
    CardScanResult scanResult, {
    required bool isFront,
  }) async {
    if (!scanResult.hasDetectedCardRect) return;
    final borders = await calculateInitialBorderValuesFromCardRect(
      File(scanResult.imagePath),
      scanResult.cardInnerRect!,
      scanResult.imageSize!,
      cardOuterRect: scanResult.cardOuterRect,
    );
    void assignFront() {
      left = borders['initialLeft'] ?? left;
      right = borders['initialRight'] ?? right;
      top = borders['initialTop'] ?? top;
      bottom = borders['initialBottom'] ?? bottom;
      outerLeft = borders['initialOuterLeft'] ?? outerLeft;
      outerRight = borders['initialOuterRight'] ?? outerRight;
      outerTop = borders['initialOuterTop'] ?? outerTop;
      outerBottom = borders['initialOuterBottom'] ?? outerBottom;
      realTimeFrontBorderChange();
      final result = calculateGradingScore(
        innerLeft: left,
        innerRight: right,
        innerTop: top,
        innerBottom: bottom,
        outerLeft: outerLeft,
        outerRight: outerRight,
        outerTop: outerTop,
        outerBottom: outerBottom,
      );
      horizontalCentering = result['horizontalCentering'];
      verticalCentering = result['verticalCentering'];
      grading = result['grading'];
      centeringScore = calculateFrontCentering();
    }

    void assignBack() {
      leftBack = borders['initialLeft'] ?? leftBack;
      rightBack = borders['initialRight'] ?? rightBack;
      topBack = borders['initialTop'] ?? topBack;
      bottomBack = borders['initialBottom'] ?? bottomBack;
      outerLeftBack = borders['initialOuterLeft'] ?? outerLeftBack;
      outerRightBack = borders['initialOuterRight'] ?? outerRightBack;
      outerTopBack = borders['initialOuterTop'] ?? outerTopBack;
      outerBottomBack = borders['initialOuterBottom'] ?? outerBottomBack;
      realTimeBackBorderChange();
      final result = calculateGradingScore(
        innerLeft: leftBack,
        innerRight: rightBack,
        innerTop: topBack,
        innerBottom: bottomBack,
        outerLeft: outerLeftBack,
        outerRight: outerRightBack,
        outerTop: outerTopBack,
        outerBottom: outerBottomBack,
      );
      horizontalCenteringBack = result['horizontalCentering'];
      verticalCenteringBack = result['verticalCentering'];
      gradingBack = result['grading'];
      centeringScoreBack = calculateBackCentering();
    }

    if (isFront) {
      assignFront();
    } else {
      assignBack();
    }
    update();
  }

  // Calculate and store front border ratios
  void calculateFrontBorderRatios(double imageWidth, double imageHeight) {
    leftRatio = left / imageWidth;
    rightRatio = right / imageWidth;
    topRatio = top / imageHeight;
    bottomRatio = bottom / imageHeight;

    outerLeftRatio = outerLeft / imageWidth;
    outerRightRatio = outerRight / imageWidth;
    outerTopRatio = outerTop / imageHeight;
    outerBottomRatio = outerBottom / imageHeight;
  }

  // Calculate and store back border ratios
  void calculateBackBorderRatios(double imageWidth, double imageHeight) {
    leftRatioBack = leftBack / imageWidth;
    rightRatioBack = rightBack / imageWidth;
    topRatioBack = topBack / imageHeight;
    bottomRatioBack = bottomBack / imageHeight;

    outerLeftRatioBack = outerLeftBack / imageWidth;
    outerRightRatioBack = outerRightBack / imageWidth;
    outerTopRatioBack = outerTopBack / imageHeight;
    outerBottomRatioBack = outerBottomBack / imageHeight;
  }

  // Get front border values for preview (scaled to preview image size)
  Map<String, double> getFrontBorderValuesForPreview(
    double previewWidth,
    double previewHeight,
  ) {
    // If ratios are 0 (no borders set yet), scale the default pixel values to preview size
    if (leftRatio == 0.0) {
      // Use a default scaling factor based on typical full screen vs preview size ratio
      final fullScreenWidth = 380.0; // Approximate full screen width
      final fullScreenHeight = 560.0; // Approximate full screen height
      final scaleX = previewWidth / fullScreenWidth;
      final scaleY = previewHeight / fullScreenHeight;

      return {
        'left': left * scaleX,
        'right': right * scaleX,
        'top': top * scaleY,
        'bottom': bottom * scaleY,
        'outerLeft': outerLeft * scaleX,
        'outerRight': outerRight * scaleX,
        'outerTop': outerTop * scaleY,
        'outerBottom': outerBottom * scaleY,
      };
    }

    return {
      'left': leftRatio * previewWidth,
      'right': rightRatio * previewWidth,
      'top': topRatio * previewHeight,
      'bottom': bottomRatio * previewHeight,
      'outerLeft': outerLeftRatio * previewWidth,
      'outerRight': outerRightRatio * previewWidth,
      'outerTop': outerTopRatio * previewHeight,
      'outerBottom': outerBottomRatio * previewHeight,
    };
  }

  // Get back border values for preview (scaled to preview image size)
  Map<String, double> getBackBorderValuesForPreview(
    double previewWidth,
    double previewHeight,
  ) {
    // If ratios are 0 (no borders set yet), scale the default pixel values to preview size
    if (leftRatioBack == 0.0) {
      // Use a default scaling factor based on typical full screen vs preview size ratio
      final fullScreenWidth = 380.0; // Approximate full screen width
      final fullScreenHeight = 560.0; // Approximate full screen height
      final scaleX = previewWidth / fullScreenWidth;
      final scaleY = previewHeight / fullScreenHeight;

      return {
        'left': leftBack * scaleX,
        'right': rightBack * scaleX,
        'top': topBack * scaleY,
        'bottom': bottomBack * scaleY,
        'outerLeft': outerLeftBack * scaleX,
        'outerRight': outerRightBack * scaleX,
        'outerTop': outerTopBack * scaleY,
        'outerBottom': outerBottomBack * scaleY,
      };
    }

    return {
      'left': leftRatioBack * previewWidth,
      'right': rightRatioBack * previewWidth,
      'top': topRatioBack * previewHeight,
      'bottom': bottomRatioBack * previewHeight,
      'outerLeft': outerLeftRatioBack * previewWidth,
      'outerRight': outerRightRatioBack * previewWidth,
      'outerTop': outerTopRatioBack * previewHeight,
      'outerBottom': outerBottomRatioBack * previewHeight,
    };
  }

  // Calculate actual displayed image dimensions for a given container size
  Map<String, double> calculateDisplayedImageDimensions(
    double containerWidth,
    double containerHeight,
    File imageFile,
  ) {
    // For now, return the container dimensions as the actual image dimensions
    // This assumes the image fills the container with BoxFit.contain
    return {'width': containerWidth, 'height': containerHeight};
  }

  // Debug method to print border ratios
  void printBorderRatios() {
    debugPrint('=== Front Border Ratios ===');
    debugPrint('leftRatio: $leftRatio');
    debugPrint('rightRatio: $rightRatio');
    debugPrint('topRatio: $topRatio');
    debugPrint('bottomRatio: $bottomRatio');
    debugPrint('outerLeftRatio: $outerLeftRatio');
    debugPrint('outerRightRatio: $outerRightRatio');
    debugPrint('outerTopRatio: $outerTopRatio');
    debugPrint('outerBottomRatio: $outerBottomRatio');
    debugPrint('=== Back Border Ratios ===');
    debugPrint('leftRatioBack: $leftRatioBack');
    debugPrint('rightRatioBack: $rightRatioBack');
    debugPrint('topRatioBack: $topRatioBack');
    debugPrint('bottomRatioBack: $bottomRatioBack');
    debugPrint('outerLeftRatioBack: $outerLeftRatioBack');
    debugPrint('outerRightRatioBack: $outerRightRatioBack');
    debugPrint('outerTopRatioBack: $outerTopRatioBack');
    debugPrint('outerBottomRatioBack: $outerBottomRatioBack');
  }

  Future<void> deleteCardApi() async {
    setLoader(true);
    try {
      ResponseModel response = await ApiService.deleteCardApi(
        cardId: createCardData?.id ?? '',
      );
      debugPrint("Delete Card Response: ${response.body}");
      if (response.status == true) {
        showToast(message: response.message);

        update();

        onFrontChange(false);
        onBackChange(false);
      } else {
        setLoader(false);
        debugPrint("Delete Card Error: ${response.message}");
        showToast(message: response.message);
      }
    } catch (e) {
      setLoader(false);
      showToast(message: someThingWentWrong.tr);
      debugPrint("Catch Error: $e");
    }
  }

  void clearCardData() {
    backImage = null;
    frontImage = null;
    frontPasGrade = null;
    frontTagGrade = null;
    frontCGCGrade = null;
    frontBeckettGrade = null;
    frontSgcGrade = null;
    backSgcGrade = null;
    backBeckettGrade = null;
    backPasGrade = null;
    backTagGrade = null;
    backCGCGrade = null;

    isShowLoader.value = false;

    update();
  }
}
