import 'package:card_centering/apptheme/app_constants.dart';
import 'package:card_centering/widgets/youtube_video_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../apptheme/app_assets.dart';
import '../../apptheme/app_colors.dart';
import '../../apptheme/app_strings.dart';
import '../../apptheme/app_textstyle.dart';
import '../../prefmanage/pref_manage.dart';
import '../../widgets/common_button.dart';

class CardScanningGuidePage extends StatefulWidget {
  final VoidCallback? onStart;
  final String? guidVideoUrl;
  final bool showVideoOnFirstVisit;
  const CardScanningGuidePage({
    this.onStart,
    this.showVideoOnFirstVisit = false,
    super.key,
    this.guidVideoUrl,
  });

  @override
  State<CardScanningGuidePage> createState() => _CardScanningGuidePageState();
}

class _CardScanningGuidePageState extends State<CardScanningGuidePage> {
  @override
  void initState() {
    super.initState();
    // Show video dialog automatically on first visit
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowVideoDialog();
    });
  }

  void _checkAndShowVideoDialog() async {
    // Only show video dialog if showVideoOnFirstVisit is true
    if (!widget.showVideoOnFirstVisit) return;
    if ((widget.guidVideoUrl ?? "").trim().isEmpty) return; // no video set

    final pref = PrefManager();
    bool hasSeenVideo = await pref.getBoolData(key: hasSeenVideoDialog);

    if (!hasSeenVideo) {
      // Show video dialog for first time
      showDialog(
        context: context,
        builder:
            (context) =>
                YouTubeVideoDialog(videoUrl: widget.guidVideoUrl ?? ""),
      );

      // Mark as seen
      await pref.setBoolData(key: hasSeenVideoDialog, value: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkMode();
    return Scaffold(
      backgroundColor: isDark ? AppColors.black121212 : AppColors.whiteColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 80.h,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: GestureDetector(
            onTap: () {
              Get.back();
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
        ),
        title: Text(
          cardScanningGuideTitle.tr,
          style: AppTextStyle.semiBold20(
            color: isDark ? AppColors.whiteColor : AppColors.black0D0C0C,
          ),
        ),
        centerTitle: true,

        actions: [
          if ((widget.guidVideoUrl ?? "").trim().isNotEmpty)
            GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder:
                      (context) => YouTubeVideoDialog(
                        videoUrl: widget.guidVideoUrl ?? "",
                      ),
                );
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
                    Icon(
                      CupertinoIcons.videocam_fill,
                      color: AppColors.primaryPurple,
                      size: 28,
                    ),
                  ],
                ),
              ),
            ),
          SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: widget.onStart != null ? 80.h : 20.h,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _GuideSection(
                  index: 1,
                  title: cardCropping.tr,
                  wrongText: doNotCrop.tr,
                  rightText: cropTheCard.tr,
                  wrongImage:
                      isDark
                          ? AppAssets.imgScanGuild12
                          : AppAssets.imgScanGuideLight11,
                  rightImage:
                      isDark
                          ? AppAssets.imgScanGuild11
                          : AppAssets.imgScanGuideLight12,
                ),
                SizedBox(height: 16.h),
                _GuideSection(
                  index: 2,
                  title: cardPositioning.tr,
                  wrongText: doNotLetCard.tr,
                  rightText: keepCardFullyVisible.tr,
                  wrongImage:
                      isDark
                          ? AppAssets.imgScanGuild1
                          : AppAssets.imgScanGuideLight1,
                  rightImage:
                      isDark
                          ? AppAssets.imgScanGuild2
                          : AppAssets.imgScanGuideLight2,
                ),
                SizedBox(height: 16.h),
                _GuideSection(
                  title: lightingQuality.tr,
                  index: 3,
                  wrongText: doNotTakePhoto.tr,
                  rightText: useGoodLight.tr,
                  wrongImage:
                      isDark
                          ? AppAssets.imgScanGuild3
                          : AppAssets.imgScanGuideLight3,
                  rightImage:
                      isDark
                          ? AppAssets.imgScanGuild4
                          : AppAssets.imgScanGuideLight4,
                ),
                SizedBox(height: 16.h),
                _GuideSection(
                  title: cardAngle.tr,
                  index: 4,
                  wrongText: doNotTilt.tr,
                  rightText: keepTheCard.tr,
                  wrongImage:
                      isDark
                          ? AppAssets.imgScanGuild5
                          : AppAssets.imgScanGuideLight5,
                  rightImage:
                      isDark
                          ? AppAssets.imgScanGuild6
                          : AppAssets.imgScanGuideLight6,
                ),
                SizedBox(height: 16.h),
                _GuideSection(
                  index: 5,
                  title: imageQuality.tr,
                  wrongText: doNotCapture.tr,
                  rightText: captureClear.tr,
                  wrongImage:
                      isDark
                          ? AppAssets.imgScanGuild7
                          : AppAssets.imgScanGuideLight7,
                  rightImage:
                      isDark
                          ? AppAssets.imgScanGuild8
                          : AppAssets.imgScanGuideLight8,
                ),
                SizedBox(height: 16.h),
                _GuideSection(
                  index: 6,
                  title: cardCount.tr,
                  wrongText: doNotPlace.tr,
                  rightText: placeOnlyOneClear.tr,
                  wrongImage:
                      isDark
                          ? AppAssets.imgScanGuild9
                          : AppAssets.imgScanGuideLight9,
                  rightImage:
                      isDark
                          ? AppAssets.imgScanGuild10
                          : AppAssets.imgScanGuideLight10,
                ),
                SizedBox(height: 24.h),
                _ProTipsSection(),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton:
          widget.onStart != null
              ? Padding(
                padding: const EdgeInsets.only(left: 18, right: 18),
                child: CommonButton(
                  buttonWidth: double.infinity,
                  buttonColor: AppColors.primaryPurple,
                  onPressed: () {
                    if (widget.onStart != null) {
                      Get.back();
                      widget.onStart!();
                    }
                  },
                  child: Text(
                    startScanning.tr,
                    style: AppTextStyle.medium20(color: AppColors.whiteColor),
                  ),
                ),
              )
              : SizedBox(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

class _GuideSection extends StatelessWidget {
  final int index;

  final String wrongText;
  final String title;
  final String rightText;
  final String wrongImage;
  final String rightImage;

  const _GuideSection({
    required this.index,
    required this.wrongText,
    required this.rightText,
    required this.wrongImage,
    required this.rightImage,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkMode();
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.black1E1E1E : AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isDark ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
        ),
      ),
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                alignment: Alignment.center,
                child: Text(
                  index.toString().padLeft(2, '0'),
                  style: AppTextStyle.bold16(color: AppColors.whiteColor),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyle.semiBold18(
                    color:
                        isDark ? AppColors.whiteColor : AppColors.black0D0C0C,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: EdgeInsets.all(10),
                  child: Column(
                    children: [
                      Container(
                        height: 24,
                        width: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.redColor,
                        ),
                        child: Icon(Icons.close, color: Colors.white, size: 17),
                      ),

                      SizedBox(height: 10.h),
                      Image.asset(wrongImage, fit: BoxFit.fill),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: EdgeInsets.all(10),
                  child: Column(
                    children: [
                      Container(
                        height: 24,
                        width: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.green,
                        ),
                        child: Icon(Icons.check, color: Colors.white, size: 17),
                      ),

                      SizedBox(height: 10.h),
                      Image.asset(rightImage, fit: BoxFit.fill),
                    ],
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 10.w),
          Row(
            children: [
              Expanded(
                child: Text(
                  wrongText,
                  style: AppTextStyle.medium16(
                    color: isDark ? AppColors.whiteColor : AppColors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  rightText,
                  style: AppTextStyle.medium16(
                    color: isDark ? AppColors.whiteColor : AppColors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProTipsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = isDarkMode();
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.black1E1E1E : AppColors.greyF5F5F5,
        borderRadius: BorderRadius.circular(12.r),
      ),
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(AppAssets.imgTips, scale: 3),
              SizedBox(width: 20.w),
              Text(
                proTips.tr,
                style: AppTextStyle.semiBold20(
                  color: isDark ? AppColors.whiteColor : AppColors.black,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Padding(
            padding: EdgeInsets.only(bottom: 6.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    SizedBox(height: 5),
                    Icon(Icons.circle, size: 7, color: AppColors.grey9B9B9B),
                  ],
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      text: useA.tr,
                      style: AppTextStyle.semiBold17(
                        color: AppColors.grey9B9B9B,
                      ),
                      children: <TextSpan>[
                        TextSpan(
                          text: plainBg.tr,
                          style: AppTextStyle.semiBold17(
                            color:
                                isDark ? AppColors.whiteColor : AppColors.black,
                          ),
                        ),
                        TextSpan(text: whiteOrBlack.tr),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: 6.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    SizedBox(height: 5),
                    Icon(Icons.circle, size: 7, color: AppColors.grey9B9B9B),
                  ],
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      text: ifUsing.tr,
                      style: AppTextStyle.semiBold17(
                        color: AppColors.grey9B9B9B,
                      ),
                      children: <TextSpan>[
                        TextSpan(
                          text: autoScan.tr,
                          style: AppTextStyle.semiBold17(
                            color:
                                isDark ? AppColors.whiteColor : AppColors.black,
                          ),
                        ),
                        TextSpan(text: holdSteady.tr),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: EdgeInsets.only(bottom: 6.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    SizedBox(height: 5),
                    Icon(Icons.circle, size: 7, color: AppColors.grey9B9B9B),
                  ],
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      text: proTip3.tr,
                      style: AppTextStyle.semiBold17(
                        color: AppColors.grey9B9B9B,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: 6.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    SizedBox(height: 5),
                    Icon(Icons.circle, size: 7, color: AppColors.grey9B9B9B),
                  ],
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      text: proTip4.tr,
                      style: AppTextStyle.semiBold17(
                        color: AppColors.grey9B9B9B,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
