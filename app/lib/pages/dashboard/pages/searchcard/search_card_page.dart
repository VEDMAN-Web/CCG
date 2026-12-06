import 'dart:async';

import 'package:card_centering/apptheme/app_assets.dart';
import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/apptheme/app_textstyle.dart';
import 'package:card_centering/apptheme/app_utils.dart';
import 'package:card_centering/widgets/common_appbar.dart';
import 'package:card_centering/widgets/common_textfield.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../apptheme/app_colors.dart';
import '../../../../apptheme/app_constants.dart';
import '../../../../controllers/dashboardcontrollers/manual_grade_controller.dart';
import '../../../../controllers/dashboardcontrollers/search_controller.dart';
import '../../../../widgets/common_widgets.dart';
import '../../../../widgets/shimmer_widget.dart';
import 'card_info_screen.dart';
import '../paywallscreen/paywall_screen.dart';

class SearchCardPage extends StatefulWidget {
  const SearchCardPage({super.key});

  @override
  State<SearchCardPage> createState() => _SearchCardPageState();
}

class _SearchCardPageState extends State<SearchCardPage> {
  final searchController = Get.put(SearchCardController());
  Timer? _debounce;

  @override
  void initState() {
    searchController.searchController.clear();
    super.initState();
  }

  Widget _buildDetailedSubtitle(productData) {
    List<Widget> widgets = [];

    // Add measurements in smaller text and different colors
    List<String> measurements = [];

    // Front side measurements
    if (productData.frontDetails?.leftRight != null &&
        productData.frontDetails!.leftRight!.isNotEmpty) {
      measurements.add('F-LR: ${productData.frontDetails!.leftRight}');
    }
    if (productData.frontDetails?.bottomTop != null &&
        productData.frontDetails!.bottomTop!.isNotEmpty) {
      measurements.add('F-BT: ${productData.frontDetails!.bottomTop}');
    }

    // Back side measurements
    if (productData.backDetails?.leftRight != null &&
        productData.backDetails!.leftRight!.isNotEmpty) {
      measurements.add('B-LR: ${productData.backDetails!.leftRight}');
    }
    if (productData.backDetails?.bottomTop != null &&
        productData.backDetails!.bottomTop!.isNotEmpty) {
      measurements.add('B-BT: ${productData.backDetails!.bottomTop}');
    }

    if (measurements.isNotEmpty) {
      // widgets.add(SizedBox(height: 4.h));
      widgets.add(
        Text(
          measurements.join(' | '),
          style: AppTextStyle.medium15(
            color:
                isDarkMode()
                    ? AppColors.grey9B9B9B.withValues(alpha: 0.7)
                    : AppColors.grey9B9B9B,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor:
            isDarkMode() ? AppColors.black121212 : AppColors.canvas,
        appBar: commonAppbar(title: 'Prices'.tr, isShowBackButton: false),
        body: GetBuilder<SearchCardController>(
          builder:
              (searchController) => Stack(
                children: [
                  Obx(
                    () =>
                        Get.put(ManualGradeController()).isShowLoader.value
                            ? showLoader()
                            : Padding(
                              padding: EdgeInsets.symmetric(horizontal: 20.w),
                              child: Column(
                                children: [
                                  GetBuilder<SearchCardController>(
                                    builder:
                                        (controller) => commonTextfield(
                                          controller:
                                              controller.searchController,
                                          hintText: searchCard.tr,
                                          onChanged: (value) async {
                                            if (_debounce?.isActive ?? false) {
                                              _debounce?.cancel();
                                            }
                                            _debounce = Timer(
                                              500.milliseconds,
                                              () async {
                                                await controller
                                                    .allDetectedCardsApi();
                                              },
                                            );
                                          },
                                          prefixWidget: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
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
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Obx(
                                                () =>
                                                    controller
                                                            .isShowClosed
                                                            .value
                                                        ? GestureDetector(
                                                          onTap: () async {
                                                            controller
                                                                .searchController
                                                                .clear();
                                                            controller
                                                                .detectedCardsList
                                                                .clear();
                                                            setState(() {});
                                                          },
                                                          child: SvgPicture.asset(
                                                            AppAssets.icClose,
                                                            colorFilter: ColorFilter.mode(
                                                              isDarkMode()
                                                                  ? AppColors
                                                                      .whiteColor
                                                                  : AppColors
                                                                      .black0D0C0C,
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
                                          searchController.isSearchLoader.value
                                              ? showSearchShimmer()
                                              :
                                              // ignore: prefer_is_empty
                                              searchController
                                                  .detectedCardsList
                                                  .isEmpty
                                              ? Center(
                                                child: Text(
                                                  noCard.tr,
                                                  style: AppTextStyle.semiBold22(
                                                    color:
                                                        isDarkMode()
                                                            ? AppColors
                                                                .whiteColor
                                                            : AppColors
                                                                .black0D0C0C,
                                                  ),
                                                ),
                                              )
                                              : ListView.separated(
                                                itemCount:
                                                    searchController
                                                        .detectedCardsList
                                                        .length,
                                                itemBuilder: (context, index) {
                                                  final productData =
                                                      searchController
                                                          .detectedCardsList[index];
                                                  return Container(
                                                    decoration: BoxDecoration(
                                                      border: Border(
                                                        bottom: BorderSide(
                                                          color:
                                                              isDarkMode()
                                                                  ? AppColors
                                                                      .grey2A2A2A
                                                                  : AppColors
                                                                      .greyEBEBEB,
                                                        ),
                                                      ),
                                                    ),

                                                    child: ListTile(
                                                      onTap: () async {
                                                        // If subscription flow is disabled, skip access check
                                                        if (isPremium) {
                                                          // Check if user has free access
                                                          final hasAccess =
                                                              await hasFreeAccess();
                                                          if (!hasAccess) {
                                                            // Show paywall or restriction message
                                                            Get.to(
                                                              () =>
                                                                  PaywallScreen(),
                                                              transition:
                                                                  Transition
                                                                      .rightToLeftWithFade,
                                                            );
                                                            return;
                                                          }
                                                        }

                                                        Get.to(
                                                          () => CardInfoScreen(
                                                            cardId:
                                                                productData
                                                                    .id ??
                                                                '',
                                                          ),
                                                          transition:
                                                              Transition
                                                                  .rightToLeftWithFade,
                                                        );
                                                      },
                                                      contentPadding:
                                                          EdgeInsets.symmetric(
                                                            horizontal: 15.w,
                                                          ),
                                                      leading: Container(
                                                        height: 50.h,
                                                        width: 40.w,
                                                        decoration: BoxDecoration(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                12.r,
                                                              ),
                                                          color:
                                                              AppColors
                                                                  .transparent,
                                                        ),
                                                        child: ClipRRect(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                12.r,
                                                              ),
                                                          child: CachedNetworkImage(
                                                            imageUrl:
                                                                productData
                                                                    .frontImageUrl ??
                                                                '',
                                                            height: 50.h,
                                                            width: 40.w,
                                                            fit: BoxFit.cover,
                                                            placeholder:
                                                                (
                                                                  context,
                                                                  url,
                                                                ) => Shimmer.fromColors(
                                                                  baseColor:
                                                                      isDarkMode()
                                                                          ? AppColors
                                                                              .grey2A2A2A
                                                                          : Colors
                                                                              .grey[300]!,
                                                                  highlightColor:
                                                                      isDarkMode()
                                                                          ? AppColors
                                                                              .grey9B9B9B
                                                                          : Colors
                                                                              .grey[100]!,
                                                                  child: Container(
                                                                    height:
                                                                        50.h,
                                                                    width: 40.w,
                                                                    decoration: BoxDecoration(
                                                                      color:
                                                                          Colors
                                                                              .grey,
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                            12.r,
                                                                          ),
                                                                    ),
                                                                  ),
                                                                ),
                                                            errorWidget:
                                                                (
                                                                  context,
                                                                  url,
                                                                  error,
                                                                ) => Image.asset(
                                                                  AppAssets
                                                                      .imgPlaceHolder,
                                                                  height: 50.h,
                                                                  width: 40.w,
                                                                  fit:
                                                                      BoxFit
                                                                          .cover,
                                                                ),
                                                            memCacheWidth: 80,
                                                            memCacheHeight: 100,
                                                            maxWidthDiskCache:
                                                                80,
                                                            maxHeightDiskCache:
                                                                100,
                                                          ),
                                                        ),
                                                      ),
                                                      dense: true,
                                                      trailing: Text(
                                                        productData
                                                                .priceCheckerDetails
                                                                ?.ungradedPrice ??
                                                            '',
                                                        style: AppTextStyle.medium17(
                                                          color:
                                                              isDarkMode()
                                                                  ? AppColors
                                                                      .grey9B9B9B
                                                                  : AppColors
                                                                      .primaryPurple,
                                                        ),
                                                      ),
                                                      subtitle:
                                                          _buildDetailedSubtitle(
                                                            productData,
                                                          ),
                                                      title: Text(
                                                        productData
                                                                .priceCheckerDetails
                                                                ?.name ??
                                                            "",
                                                        style: AppTextStyle.medium20(
                                                          color:
                                                              isDarkMode()
                                                                  ? AppColors
                                                                      .whiteColor
                                                                  : AppColors
                                                                      .black0D0C0C,
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                                separatorBuilder: (
                                                  context,
                                                  index,
                                                ) {
                                                  return SizedBox(height: 10.h);
                                                },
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
      ),
    );
  }

  @override
  void dispose() {
    searchController.searchController.clear();
    super.dispose();
  }
}
