import 'package:card_centering/apptheme/app_colors.dart';
import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/widgets/common_appbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../apptheme/app_constants.dart';
import '../../../../apptheme/app_textstyle.dart';

class ContactUsScreen extends StatelessWidget {
  const ContactUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: commonAppbar(title: contactUs.tr),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header section
            Text(
              getInTouch.tr,
              style: AppTextStyle.bold24(
                color:
                    isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              contactUsDescription.tr,
              style: AppTextStyle.regular16(
                color:
                    isDarkMode() ? AppColors.greyCCCCCC : AppColors.grey9B9B9B,
              ),
            ),
            SizedBox(height: 32.h),

            // Contact methods section
            GestureDetector(
              onTap: () async {
                final Uri emailUri = Uri(
                  scheme: 'mailto',
                  path: 'support@centergrade.com',
                );
                await launchUrl(emailUri);
              },
              behavior: HitTestBehavior.translucent,
              child: Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color:
                      isDarkMode()
                          ? AppColors.black121212
                          : AppColors.whiteColor,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Email section
                    Row(
                      children: [
                        Container(
                          width: 40.w,
                          height: 40.h,
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor.withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Icon(
                            Icons.email_outlined,
                            color: AppColors.primaryColor,
                            size: 20.sp,
                          ),
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                emailLabel.tr,
                                style: AppTextStyle.semiBold16(
                                  color:
                                      isDarkMode()
                                          ? AppColors.whiteColor
                                          : AppColors.black0D0C0C,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              GestureDetector(
                                onTap: () async {
                                  final Uri emailUri = Uri(
                                    scheme: 'mailto',
                                    path: 'support@centergrade.com',
                                  );

                                  await launchUrl(emailUri);
                                },
                                child: Text(
                                  'support@centergrade.com',
                                  style: AppTextStyle.regular14(
                                    color: AppColors.primaryColor,
                                  ).copyWith(
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20.h),

                    // Response time info
                    Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color:
                            isDarkMode()
                                ? AppColors.grey2A2A2A
                                : AppColors.bgColor,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: AppColors.primaryColor,
                            size: 16.sp,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              responseTimeInfo.tr,
                              style: AppTextStyle.regular12(
                                color:
                                    isDarkMode()
                                        ? AppColors.greyCCCCCC
                                        : AppColors.grey9B9B9B,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24.h),

            // Additional contact info
            Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color:
                    isDarkMode() ? AppColors.black121212 : AppColors.whiteColor,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    otherWaysToConnect.tr,
                    style: AppTextStyle.semiBold16(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),
                  SizedBox(height: 16.h),

                  // FAQ link
                  GestureDetector(
                    onTap: () {
                      Get.back();
                      Get.toNamed('/faq');
                    },
                    child: Row(
                      children: [
                        Icon(
                          Icons.help_outline,
                          color: AppColors.primaryColor,
                          size: 20.sp,
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Text(
                            checkFaqForAnswers.tr,
                            style: AppTextStyle.regular14(
                              color: AppColors.primaryColor,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          color: AppColors.primaryColor,
                          size: 16.sp,
                        ),
                      ],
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
}
