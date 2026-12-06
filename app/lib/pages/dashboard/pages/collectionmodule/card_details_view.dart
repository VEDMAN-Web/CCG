import 'package:card_centering/controllers/dashboardcontrollers/collection_controller.dart';
import 'package:card_centering/pages/dashboard/pages/standardmodule/preview_card_image.dart';
import 'package:card_centering/widgets/common_appbar.dart';
import 'package:card_centering/widgets/shimmer_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sliding_up_panel_custom/sliding_up_panel_custom.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../apptheme/app_assets.dart';
import '../../../../apptheme/app_colors.dart';
import '../../../../apptheme/app_constants.dart';
import '../../../../apptheme/app_strings.dart';
import '../../../../apptheme/app_textstyle.dart';
import '../../../../utils/grade_chart_utils.dart';
import '../../../../widgets/common_widgets.dart';

class CardDetailsView extends StatefulWidget {
  final String cardId;

  const CardDetailsView({super.key, required this.cardId});

  @override
  State<CardDetailsView> createState() => _CardDetailsViewState();
}

class _CardDetailsViewState extends State<CardDetailsView>
    with TickerProviderStateMixin {
  PanelController panelController = PanelController();
  late TabController _tabController;
  int _currentTabIndex = 0;
  bool isBarChartSelected = true; // Track chart type selection
  @override
  void initState() {
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _currentTabIndex = _tabController.index;
      });
    });

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      // Clear all variables first, then load new data
      final controller = Get.find<CollectionController>();
      controller.clearAllVariables();
      controller.singleCardDetailsApi(cardId: widget.cardId);
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    Get.find<CollectionController>();
    return GetBuilder<CollectionController>(
      builder: (controller) {
        return Scaffold(
          backgroundColor:
              isDarkMode() ? AppColors.black121212 : AppColors.whiteColor,
          appBar: commonAppbar(
            title: cardDetails.tr,
            action: [_buildRegradeButton(context, controller)],
          ),
          body: Obx(
            () =>
                controller.isShowLoader.value
                    ? showScanCardShimmer()
                    : Stack(
                      children: [
                        SlidingUpPanel(
                          key: const ValueKey("slidingPanel"),
                          controller: panelController,
                          panelBuilder: (sc) => _panel(sc, controller),
                          options: SlidingUpPanelOptions(
                            parallaxEnabled: true,
                            parallaxOffset: 0.5,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(18.0),
                              topRight: Radius.circular(18.0),
                            ),
                            initialMinHeight: 380.h,
                            initialMaxHeight:
                                MediaQuery.of(context).size.height * 0.85,
                            isDraggable: true,
                            backdropEnabled: false,
                            backdropOpacity: 0.0,
                            slideDirection: SlideDirection.UP,
                          ),
                          body: Center(
                            child: Column(
                              children: [
                                SizedBox(height: 20.h),
                                Container(
                                  height: 400.h,
                                  width: 250.w,
                                  decoration: BoxDecoration(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8.r),
                                    child:
                                        _currentTabIndex == 0
                                            ? _buildImageWithLoadingState(
                                              imageUrl:
                                                  controller
                                                      .singleCardDetails
                                                      ?.frontImageUrl ??
                                                  '',
                                              placeholder:
                                                  AppAssets.imgPlaceHolder,
                                            )
                                            : controller
                                                    .singleCardDetails
                                                    ?.backImageUrl !=
                                                null
                                            ? _buildImageWithLoadingState(
                                              imageUrl:
                                                  controller
                                                      .singleCardDetails
                                                      ?.backImageUrl ??
                                                  '',
                                              placeholder:
                                                  AppAssets.imgPlaceHolder,
                                            )
                                            : Container(
                                              decoration: BoxDecoration(
                                                color:
                                                    isDarkMode()
                                                        ? AppColors.black1E1E1E
                                                        : AppColors.greyF5F5F5,
                                                borderRadius:
                                                    BorderRadius.circular(8.r),
                                                border: Border.all(
                                                  color:
                                                      isDarkMode()
                                                          ? AppColors.grey2A2A2A
                                                          : AppColors
                                                              .greyEBEBEB,
                                                ),
                                              ),
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    Icons.image,
                                                    color: AppColors.grey9B9B9B,
                                                    size: 48,
                                                  ),
                                                  SizedBox(height: 12.h),
                                                  Text(
                                                    "Back image not available",
                                                    style:
                                                        AppTextStyle.medium16(
                                                          color:
                                                              AppColors
                                                                  .grey9B9B9B,
                                                        ),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ],
                                              ),
                                            ),
                                  ),
                                ),
                                if (controller
                                        .singleCardDetails
                                        ?.frontImageUrl !=
                                    null) ...[
                                  SizedBox(height: 15.h),
                                  Text(
                                    controller
                                                .singleCardDetails
                                                ?.priceCheckerDetails
                                                ?.name
                                                ?.isEmpty ==
                                            true
                                        ? 'Card 1'
                                        : controller
                                                .singleCardDetails
                                                ?.priceCheckerDetails
                                                ?.name ??
                                            'Card 1',
                                    textAlign: TextAlign.center,
                                    style: AppTextStyle.medium20(
                                      color:
                                          isDarkMode()
                                              ? AppColors.whiteColor
                                              : AppColors.black0D0C0C,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (controller.isShowLoader.value) showLoader(),
                      ],
                    ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();

    // Clear all variables when leaving the screen
    final controller = Get.find<CollectionController>();
    controller.clearAllVariables();

    super.dispose();
  }

  LayoutBuilder _panel(ScrollController sc, CollectionController controller) {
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
                    controller: _tabController,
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
                    indicator: BoxDecoration(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.primaryPurple,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    tabs: [Tab(text: frontDetail.tr), Tab(text: backDetail.tr)],
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              SizedBox(
                height:
                    constraints.maxHeight -
                    120.h, // Dynamic height based on available space
                child: TabBarView(
                  controller: _tabController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildScrollableTabContent(
                      child: _buildFrontDetails(controller),
                      scrollController: sc,
                    ),
                    _buildScrollableTabContent(
                      child: _buildBackDetails(controller),
                      scrollController: sc,
                    ),
                  ],
                ),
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

  Widget _buildFrontDetails(CollectionController controller) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 15.w),
        color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
              ],
            ),
            SizedBox(height: 15.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Container(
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
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          lrText.tr,
                          style: AppTextStyle.medium17(
                            color: AppColors.grey9B9B9B,
                          ),
                        ),
                        Text(
                          controller.singleCardDetails?.frontDetails?.leftRight
                                  ?.toString() ??
                              '-',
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
                SizedBox(width: 10.w),
                Expanded(
                  child: Container(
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
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tbText.tr,
                          style: AppTextStyle.medium17(
                            color: AppColors.grey9B9B9B,
                          ),
                        ),
                        Text(
                          controller.singleCardDetails?.frontDetails?.bottomTop
                                  ?.toString() ??
                              '-',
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
              ],
            ),
            SizedBox(height: 15.h),
            infoWidget(
              title: centering.tr,
              value:
                  controller.singleCardDetails?.frontDetails?.centering
                      ?.toString() ??
                  '-',
            ),
            // Divider(color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB),
            // infoWidget(title: aiGrade.tr, value: controller.singleCardDetails?.frontDetails?.aiGrade ?? '-'),
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
            ),
            infoWidget(
              title: cardSide.tr,
              value:
                  controller.singleCardDetails?.frontDetails?.cardSide ?? '-',
            ),
            Divider(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
            ),
            infoWidget(
              title: category.tr,
              value:
                  controller.singleCardDetails?.frontDetails?.category ?? '-',
            ),

            if (controller.frontPasGrade != null) ...[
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
              if (controller.frontBeckettGrade != null) ...[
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
              if (controller.frontSgcGrade != null) ...[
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
              if (controller.frontCGCGrade != null) ...[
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
              if (controller.frontTagGrade != null) ...[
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
            _buildGradeComparisonSection(controller, false),
            _buildDetailedGradeAnalysis(controller, false),
            SizedBox(height: 20.h),

            if (controller.singleCardDetails?.priceCheckerDetails?.name != "" &&
                controller.singleCardDetails?.priceCheckerDetails?.name != null)
              _buildPriceSection(controller),
            SizedBox(height: 20.h), // false for front
            // Grade Comparison Chart Section
          ],
        ),
      ),
    );
  }

  Widget _buildBackDetails(CollectionController controller) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 15.w),
        color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
              ],
            ),
            SizedBox(height: 15.h),
            // Check if back details are available
            if (controller.singleCardDetails?.backDetails != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Container(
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
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            lrText.tr,
                            style: AppTextStyle.medium17(
                              color: AppColors.grey9B9B9B,
                            ),
                          ),
                          Text(
                            controller.singleCardDetails?.backDetails?.leftRight
                                    ?.toString() ??
                                '-',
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
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Container(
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
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tbText.tr,
                            style: AppTextStyle.medium17(
                              color: AppColors.grey9B9B9B,
                            ),
                          ),
                          Text(
                            controller.singleCardDetails?.backDetails?.bottomTop
                                    ?.toString() ??
                                '-',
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
                ],
              ),
              SizedBox(height: 15.h),
              infoWidget(
                title: centering.tr,
                value:
                    controller.singleCardDetails?.backDetails?.centering
                        ?.toString() ??
                    '-',
              ),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),
              infoWidget(
                title: aiGrade.tr,
                value:
                    controller.singleCardDetails?.backDetails?.aiGrade ?? '-',
              ),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),
              infoWidget(
                title: cardSide.tr,
                value:
                    controller.singleCardDetails?.backDetails?.cardSide ?? '-',
              ),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),
              infoWidget(
                title: category.tr,
                value:
                    controller.singleCardDetails?.backDetails?.category ?? '-',
              ),

              if (controller.backPasGrade != null) ...[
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
                if (controller.backBeckettGrade != null) ...[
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
                if (controller.backSgcGrade != null) ...[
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
                    value: controller.backSgcGrade!,
                  ),
                ],
                if (controller.backCGCGrade != null) ...[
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
                if (controller.backTagGrade != null) ...[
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
            ] else ...[
              // Show placeholder when back details are not available
              Center(
                child: Column(
                  children: [
                    Icon(Icons.image, color: AppColors.grey9B9B9B, size: 48),
                    SizedBox(height: 12.h),
                    Text(
                      "Back details not available",
                      style: AppTextStyle.medium16(color: AppColors.grey9B9B9B),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      "Back image data will be displayed here",
                      style: AppTextStyle.regular14(
                        color: AppColors.grey9B9B9B,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 20.h), // Add bottom padding for scroll
            // Grade Comparison Chart Section
            _buildGradeComparisonSection(controller, true), // true for back
            _buildDetailedGradeAnalysis(controller, true),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceSection(CollectionController controller) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            priceWidget(
              title: ungraded.tr,
              value:
                  controller
                      .singleCardDetails
                      ?.priceCheckerDetails
                      ?.ungradedPrice ??
                  '-',
            ),
            SizedBox(width: 12.w),
            priceWidget(
              title: "${grade.tr} 7",
              value:
                  controller
                      .singleCardDetails
                      ?.priceCheckerDetails
                      ?.grade7Price ??
                  '-',
            ),
            SizedBox(width: 12.w),
            priceWidget(
              title: "${grade.tr} 8",
              value:
                  controller
                      .singleCardDetails
                      ?.priceCheckerDetails
                      ?.grade8Price ??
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
                  controller
                      .singleCardDetails
                      ?.priceCheckerDetails
                      ?.grade9Price ??
                  '-',
            ),
            SizedBox(width: 12.w),
            priceWidget(
              title: "${grade.tr} 9.5",
              value:
                  controller
                      .singleCardDetails
                      ?.priceCheckerDetails
                      ?.grade95Price ??
                  '-',
            ),
            SizedBox(width: 12.w),
            priceWidget(
              title: "PSA 10",
              value:
                  controller
                      .singleCardDetails
                      ?.priceCheckerDetails
                      ?.psa10Price ??
                  '-',
            ),
          ],
        ),
      ],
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

  Widget _buildImageWithLoadingState({
    required String imageUrl,
    required String placeholder,
  }) {
    if (imageUrl.isEmpty) {
      return Image.asset(placeholder, fit: BoxFit.contain);
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        Get.to(() => ImagePreviewScreen(type: 'network', imagePath: imageUrl));
      },
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.contain,
        placeholder:
            (context, url) => Container(
              height: 400.h,
              width: 250.w,
              decoration: BoxDecoration(
                color:
                    isDarkMode() ? AppColors.black1E1E1E : AppColors.greyF5F5F5,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Shimmer.fromColors(
                baseColor:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
                highlightColor:
                    isDarkMode() ? AppColors.grey888888 : AppColors.greyF5F5F5,
                child: Container(
                  height: 400.h,
                  width: 250.w,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
              ),
            ),
        errorWidget:
            (context, url, error) =>
                Image.asset(placeholder, fit: BoxFit.contain),
        memCacheWidth: 500, // Optimize memory usage
        memCacheHeight: 700,
        maxWidthDiskCache: 500,
        maxHeightDiskCache: 700,
      ),
    );
  }

  Container infoWidget({required String title, required String value}) {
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

  // Grade Comparison Section
  Widget _buildGradeComparisonSection(
    CollectionController controller,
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
                      "Grade Comparison Chart",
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

          SizedBox(height: 16.h),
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
                maxY: 11, // Increased to provide buffer for overflow prevention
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
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 11, // Increased to provide buffer for overflow prevention
                minY: 0,
                groupsSpace: 20.w,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) {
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
                      final companyName = companyNames[group.x.toInt()];
                      final gradeValue =
                          grades[group.x.toInt()]['grade'] as String;
                      return BarTooltipItem(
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
                    },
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
    CollectionController controller,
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
    CollectionController controller,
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

  // Regrade Button
  Widget _buildRegradeButton(
    BuildContext context,
    CollectionController controller,
  ) {
    return Container(
      margin: EdgeInsets.only(right: 15.w),
      child: GestureDetector(
        onTap: () => _showRegradeDialog(context, controller),
        child: Container(
          height: 45.h,
          width: 45.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteFAFAFA,
            border: Border.all(
              color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    isDarkMode()
                        ? Colors.black.withValues(alpha: 0.1)
                        : Colors.grey.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.refresh_rounded,
                color: AppColors.primaryPurple,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Show Regrade Dialog
  void _showRegradeDialog(
    BuildContext context,
    CollectionController controller,
  ) {
    // Determine which tab is currently selected
    bool isFrontTab = _currentTabIndex == 0;
    String tabName = isFrontTab ? "front" : "back";
    String tabDisplayName = isFrontTab ? "Front" : "Back";

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        backgroundColor:
            isDarkMode() ? AppColors.blackColor : AppColors.whiteColor,
        contentPadding: EdgeInsets.zero,
        content: Container(
          width: double.maxFinite,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color:
                    isDarkMode()
                        ? Colors.black.withValues(alpha: 0.3)
                        : Colors.grey.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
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
                    colors:
                        isDarkMode()
                            ? [
                              AppColors.primaryPurple,
                              AppColors.primaryPurple.withValues(alpha: 0.7),
                            ]
                            : [
                              AppColors.primaryPurple,
                              AppColors.primaryPurple.withValues(alpha: 0.9),
                            ],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16.r),
                    topRight: Radius.circular(16.r),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        color:
                            isDarkMode()
                                ? Colors.white.withValues(alpha: 0.15)
                                : Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            regradeCard.tr,
                            style: AppTextStyle.bold20(color: Colors.white),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            "$tabDisplayName side only",
                            style: AppTextStyle.regular14(
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Container(
                padding: EdgeInsets.all(20.r),
                decoration: BoxDecoration(
                  color:
                      isDarkMode()
                          ? AppColors.blackColor
                          : AppColors.whiteColor,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(16.r),
                    bottomRight: Radius.circular(16.r),
                  ),
                ),
                child: Column(
                  children: [
                    // Info text
                    Container(
                      padding: EdgeInsets.all(16.r),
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
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(6.r),
                            decoration: BoxDecoration(
                              color: AppColors.primaryPurple.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.primaryPurple,
                              size: 18,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Text(
                              "This will recalculate the $tabName side grades based on the current centering data. Only the $tabDisplayName side will be processed.",
                              style: AppTextStyle.medium14(
                                color:
                                    isDarkMode()
                                        ? AppColors.whiteColor
                                        : AppColors.black0D0C0C,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 24.h),

                    // Action buttons
                    Row(
                      children: [
                        // Cancel button
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Get.back(),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 14.h),
                              backgroundColor:
                                  isDarkMode()
                                      ? AppColors.black1E1E1E
                                      : AppColors.greyF5F5F5,
                              side: BorderSide(
                                color:
                                    isDarkMode()
                                        ? AppColors.grey2A2A2A
                                        : AppColors.greyEBEBEB,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                            ),
                            child: Text(
                              "Cancel",
                              style: AppTextStyle.medium14(
                                color:
                                    isDarkMode()
                                        ? AppColors.grey9B9B9B
                                        : AppColors.grey6D6D6D,
                              ),
                            ),
                          ),
                        ),

                        SizedBox(width: 12.w),

                        // Regrade button
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryPurple,
                              foregroundColor: AppColors.whiteColor,
                              padding: EdgeInsets.symmetric(vertical: 14.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              elevation: 2,
                              shadowColor: AppColors.primaryPurple.withValues(
                                alpha: 0.4,
                              ),
                            ),
                            onPressed: () {
                              Get.back();
                              _performRegrade(controller);
                            },
                            child: Text(
                              "Regrade $tabDisplayName",
                              style: AppTextStyle.medium14(
                                color: AppColors.whiteColor,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  // Perform regrade
  void _performRegrade(CollectionController controller) {
    bool isFrontTab = _currentTabIndex == 0;
    String tabName = isFrontTab ? "front" : "back";

    // Reset progress and completion state before starting
    controller.percentage.value = 0;
    controller.isApiCompleted.value = false;
    controller.update();

    // Show progress dialog with progress indicator
    Get.dialog(
      _buildProgressDialog(tabName, controller),
      barrierDismissible: false,
    );

    String? imageUrl;
    // Get the appropriate image URL based on selected tab
    if (isFrontTab) {
      imageUrl = controller.singleCardDetails?.frontImageUrl;
    } else {
      imageUrl = controller.singleCardDetails?.backImageUrl;
    }

    // Check if image is available for the selected tab
    if (imageUrl == null || imageUrl.isEmpty) {
      Get.back(); // Close dialog
      showToast(message: "No $tabName image available for regrading.");
      return;
    }

    // Perform regrade calculation for the selected tab only
    controller.regradeCard(
      widget.cardId,
      imageUrl,
      isFrontTab, // isFront based on current tab
    );
  }

  // Build progress dialog with progress indicator
  Widget _buildProgressDialog(String tabName, CollectionController controller) {
    return Obx(() {
      return Dialog(
        child: Container(
          width: 300.w,
          padding: EdgeInsets.all(24.r),
          decoration: BoxDecoration(
            color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: [
              BoxShadow(
                color:
                    isDarkMode()
                        ? Colors.black.withValues(alpha: 0.3)
                        : Colors.grey.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Progress indicator
              SizedBox(
                width: 80.w,
                height: 80.h,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Background circle
                    Container(
                      width: 80.w,
                      height: 80.h,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            isDarkMode()
                                ? AppColors.grey2A2A2A
                                : AppColors.greyF5F5F5,
                      ),
                    ),
                    // Progress circle
                    SizedBox(
                      width: 80.w,
                      height: 80.h,
                      child: CircularProgressIndicator(
                        value: controller.percentage.value / 100,
                        strokeWidth: 6,
                        backgroundColor:
                            isDarkMode()
                                ? AppColors.grey2A2A2A
                                : AppColors.greyF5F5F5,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primaryPurple,
                        ),
                      ),
                    ),
                    // Percentage text
                    Text(
                      "${controller.percentage.value}%",
                      style: AppTextStyle.bold16(
                        color: AppColors.primaryPurple,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              // Main message
              Text(
                "Regrading $tabName side...",
                style: AppTextStyle.bold18(
                  color:
                      isDarkMode()
                          ? AppColors.whiteColor
                          : AppColors.black0D0C0C,
                ),
                textAlign: TextAlign.center,
              ),

              SizedBox(height: 12.h),

              // Sub message
              Text(
                controller.isApiCompleted.value
                    ? "Processing completed!"
                    : "Please wait while we analyze the image",
                style: AppTextStyle.regular14(color: AppColors.grey9B9B9B),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    });
  }
}
