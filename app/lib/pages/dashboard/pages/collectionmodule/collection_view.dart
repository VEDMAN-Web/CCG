import 'package:card_centering/apptheme/app_assets.dart';
import 'package:card_centering/apptheme/app_colors.dart';
import 'package:card_centering/apptheme/app_constants.dart';
import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/apptheme/app_textstyle.dart';
import 'package:card_centering/apptheme/app_utils.dart';
import 'package:card_centering/controllers/dashboardcontrollers/collection_controller.dart';
import 'package:card_centering/controllers/dashboardcontrollers/dashboard_controller.dart';
import 'package:card_centering/controllers/dashboardcontrollers/manual_grade_controller.dart';
import 'package:card_centering/widgets/common_appbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../controllers/dashboardcontrollers/home_controller.dart';
import '../../../../prefmanage/pref_manage.dart';
import '../../../../widgets/shimmer_widget.dart';
import '../../../onboardscreen/card_scanning_guide_page.dart';
import '../drawerscreen/preview_manual_grading_page.dart';
import '../paywallscreen/paywall_screen.dart';
import 'card_details_view.dart';

class CollectionView extends StatefulWidget {
  final String collectionName;
  final String collectionId;

  const CollectionView({
    super.key,
    required this.collectionName,
    required this.collectionId,
  });

  @override
  State<CollectionView> createState() => _CollectionViewState();
}

class _CollectionViewState extends State<CollectionView>
    with AutomaticKeepAliveClientMixin {
  final ManualGradeController manualGradeController = Get.find();

  @override
  void initState() {
    Get.find<CollectionController>().fetchCollectionCardsList(
      collectionId: widget.collectionId,
    );
    super.initState();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    Get.find<CollectionController>();
    return Scaffold(
      appBar: commonAppbar(
        title: widget.collectionName,
        action: [
          TextButton(
            onPressed: () async {
              // showDialog(
              //   context: context,
              //   builder: (context) {
              //     return scanCardDialog();
              //   },
              // );

              await manualGradeController
                  .scanPhoto(isFront: true)
                  .then((value) {});
            },
            child: Text("Scan Card"),
          ),
        ],
      ),
      body: GetBuilder<CollectionController>(
        builder:
            (controller) => Obx(
              () =>
                  controller.isCardsCollectionLoader.value
                      ? showCardsCollectionShimmer()
                      : controller.collectionCardsList.isEmpty
                      ? Center(
                        child: Text(
                          noCardsAvailable.tr,
                          textAlign: TextAlign.center,
                          style: AppTextStyle.semiBold20(
                            color:
                                isDarkMode()
                                    ? AppColors.whiteColor
                                    : AppColors.black0D0C0C,
                          ),
                        ),
                      )
                      : GridView.builder(
                        padding: EdgeInsets.only(
                          left: 20.w,
                          right: 20.w,
                          top: 10.h,
                          bottom: 30.h,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                          childAspectRatio: 3 / 3,
                        ),
                        itemCount: controller.collectionCardsList.length + 1,
                        itemBuilder: (context, index) {
                          // Custom grid at index 0
                          if (index == 0) {
                            return GestureDetector(
                              onTap: () async {
                                // showDialog(
                                //   context: context,
                                //   builder: (context) {
                                //     return scanCardDialog();
                                //   },
                                // );
                                await manualGradeController
                                    .scanPhoto(isFront: true)
                                    .then((value) {});
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15.r),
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
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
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
                                      padding: EdgeInsets.all(20.r),
                                      child: SvgPicture.asset(
                                        AppAssets.icAddWhite,
                                        colorFilter: ColorFilter.mode(
                                          isDarkMode()
                                              ? AppColors.whiteColor
                                              : AppColors.black0D0C0C,
                                          BlendMode.srcIn,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 12.h),
                                    Text(
                                      "Scan Card",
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
                            );
                          }
                          // Regular card items (index - 1 because we added custom item at index 0)
                          final collectionCardData =
                              controller.collectionCardsList[index - 1];
                          return Container(
                            key: ValueKey('card_${collectionCardData.id}'),
                            child: GestureDetector(
                              onTap: () {
                                Get.to(
                                  () => CardDetailsView(
                                    cardId: collectionCardData.id ?? '',
                                  ),
                                  transition: Transition.rightToLeftWithFade,
                                );
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15.r),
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
                                ),
                                // padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 15.h),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(height: 20.h),
                                    Center(
                                      child: CachedNetworkImage(
                                        key: ValueKey(
                                          'card_image_${collectionCardData.id}',
                                        ),
                                        imageUrl:
                                            collectionCardData.frontImageUrl ??
                                            '',
                                        height: 100.h,
                                        width: 100.w,
                                        fit: BoxFit.cover,
                                        placeholder:
                                            (context, url) =>
                                                Shimmer.fromColors(
                                                  baseColor:
                                                      isDarkMode()
                                                          ? AppColors.grey2A2A2A
                                                          : Colors.grey[300]!,
                                                  highlightColor:
                                                      isDarkMode()
                                                          ? AppColors.grey9B9B9B
                                                          : Colors.grey[100]!,
                                                  child: Container(
                                                    height: 100.h,
                                                    width: 100.w,
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            10.r,
                                                          ),
                                                      color:
                                                          isDarkMode()
                                                              ? AppColors
                                                                  .grey2A2A2A
                                                              : AppColors
                                                                  .whiteColor,
                                                    ),
                                                  ),
                                                ),
                                        errorWidget:
                                            (context, url, error) =>
                                                Image.asset(
                                                  AppAssets.imgPlaceHolder,
                                                  height: 100.h,
                                                  width: 100.w,
                                                ),
                                        memCacheWidth: 200,
                                        memCacheHeight: 200,
                                        maxWidthDiskCache: 200,
                                        maxHeightDiskCache: 200,
                                        cacheKey:
                                            'card_image_${collectionCardData.id}',
                                        useOldImageOnUrlChange: true,
                                      ),
                                    ),

                                    // SizedBox(height: 15.h),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                              left: 15.w,
                                            ),
                                            child: Text(
                                              (collectionCardData
                                                          .priceCheckerDetails
                                                          ?.name
                                                          ?.isEmpty ??
                                                      true)
                                                  ? "My Card"
                                                  : collectionCardData
                                                          .priceCheckerDetails
                                                          ?.name ??
                                                      'My Card',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyle.medium18(
                                                color:
                                                    isDarkMode()
                                                        ? AppColors.whiteColor
                                                        : AppColors.black0D0C0C,
                                              ),
                                            ),
                                          ),
                                        ),
                                        moreMenuWidget(
                                          collectionId: widget.collectionId,
                                          cardId: collectionCardData.id ?? '',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
            ),
      ),
    );
  }

  PopupMenuButton<int> moreMenuWidget({
    required String collectionId,
    required String cardId,
  }) {
    return PopupMenuButton<int>(
      color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.whiteColor,
      icon: SvgPicture.asset(
        AppAssets.icMore,
        colorFilter: ColorFilter.mode(
          isDarkMode() ? AppColors.greyCCCCCC : AppColors.black,
          BlendMode.srcIn,
        ),
      ),
      padding: EdgeInsets.zero,
      menuPadding: EdgeInsets.zero,
      itemBuilder: (context) {
        return [
          PopupMenuItem(
            onTap: () async {
              await Get.find<CollectionController>().removeCardApi(
                collectionId: collectionId,
                cardId: cardId,
              );
              await Get.find<CollectionController>().fetchCollectionList();
            },
            child: Row(
              children: [
                SvgPicture.asset(
                  AppAssets.icDelete,
                  colorFilter: ColorFilter.mode(
                    isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
                    BlendMode.srcIn,
                  ),
                ),
                SizedBox(width: 10.w),
                Text(
                  delete.tr,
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
        ];
      },
    );
  }

  Dialog scanCardDialog() {
    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      backgroundColor:
          isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Scan Card",
              style: AppTextStyle.semiBold24(
                color:
                    isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              "Choose how you want to scan your card",
              textAlign: TextAlign.center,
              style: AppTextStyle.medium18(
                color:
                    isDarkMode() ? AppColors.grey9B9B9B : AppColors.grey9B9B9B,
              ),
            ),
            SizedBox(height: 25.h),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      // Get.back();
                      Get.back();
                      Get.back();
                      final pref = PrefManager();
                      bool hasSeen = await pref.getBoolData(
                        key: hasSeenScanGuide,
                      );
                      if (hasSeen == true) {
                        // Direct scan logic
                        // If subscription flow is disabled, skip access check
                        if (isPremium) {
                          final hasAccess = await hasFreeAccess();
                          if (!hasAccess) {
                            showModalBottomSheet(
                              constraints: BoxConstraints(
                                maxHeight:
                                    MediaQuery.of(context).size.height * 0.8,
                                minHeight:
                                    MediaQuery.of(context).size.height * 0.8,
                              ),
                              isScrollControlled: true,
                              context: context,
                              builder: (context) {
                                return PaywallScreen();
                              },
                            );
                            return;
                          }
                        }
                        Get.find<HomeController>().getImageFromCamera(true);
                      } else {
                        // Show guide first time
                        Get.to(
                          () => CardScanningGuidePage(
                            showVideoOnFirstVisit: true,
                            guidVideoUrl:
                                Get.find<DashboardController>().guideVideoUrl,
                            onStart: () async {
                              await pref.setBoolData(
                                key: hasSeenScanGuide,
                                value: true,
                              );
                              // If subscription flow is disabled, skip access check
                              if (isPremium) {
                                final hasAccess = await hasFreeAccess();
                                if (!hasAccess) {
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
                                  return;
                                }
                              }
                              Get.find<HomeController>().getImageFromCamera(
                                true,
                              );
                            },
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 15.h),
                      decoration: BoxDecoration(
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
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Column(
                        children: [
                          SvgPicture.asset(
                            AppAssets.icCamera,
                            colorFilter: ColorFilter.mode(
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.black0D0C0C,
                              BlendMode.srcIn,
                            ),
                            height: 30.h,
                            width: 30.w,
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            "Auto Scan",
                            style: AppTextStyle.medium18(
                              color:
                                  isDarkMode()
                                      ? AppColors.whiteColor
                                      : AppColors.black0D0C0C,
                            ),
                          ),
                          SizedBox(height: 5.h),
                          Text(
                            "Use camera to scan",
                            style: AppTextStyle.medium14(
                              color:
                                  isDarkMode()
                                      ? AppColors.grey9B9B9B
                                      : AppColors.grey9B9B9B,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 15.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      Get.back();
                      Future.delayed(200.milliseconds, () {
                        Get.to(
                          () => PreviewManualGradingPage(),
                          transition: Transition.rightToLeftWithFade,
                        );
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 15.h),
                      decoration: BoxDecoration(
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
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Column(
                        children: [
                          SvgPicture.asset(
                            AppAssets.icGallery,
                            colorFilter: ColorFilter.mode(
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.black0D0C0C,
                              BlendMode.srcIn,
                            ),
                            height: 30.h,
                            width: 30.w,
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            "Manual Scan",
                            style: AppTextStyle.medium18(
                              color:
                                  isDarkMode()
                                      ? AppColors.whiteColor
                                      : AppColors.black0D0C0C,
                            ),
                          ),
                          SizedBox(height: 5.h),
                          Text(
                            "Upload from gallery",
                            style: AppTextStyle.medium14(
                              color:
                                  isDarkMode()
                                      ? AppColors.grey9B9B9B
                                      : AppColors.grey9B9B9B,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),
            GestureDetector(
              onTap: () => Get.back(),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                child: Text(
                  "Cancel",
                  style: AppTextStyle.medium18(
                    color:
                        isDarkMode()
                            ? AppColors.grey9B9B9B
                            : AppColors.grey9B9B9B,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
