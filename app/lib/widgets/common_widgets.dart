import 'dart:developer';

import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/apptheme/app_textstyle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';

import '../apptheme/app_colors.dart';
import '../apptheme/app_constants.dart';

ScaffoldFeatureController<SnackBar, SnackBarClosedReason> commonSnackbar({
  required BuildContext context,
  required String message,
}) {
  return ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primaryPurple,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      content: Text(
        message,
        style: AppTextStyle.medium16(color: AppColors.whiteColor),
      ),
    ),
  );
}

Future<bool?> showToast({required String message}) {
  return Fluttertoast.showToast(
    msg: message,
    backgroundColor: AppColors.primaryPurple,
    textColor: AppColors.whiteColor,
    gravity: ToastGravity.TOP,
  );
}

String getCatchFinalErrorMsg(Object e) {
  log("Unknown Error === ${e.toString()}");

  String errorMessage = someThingWentWrong.tr;

  // Handle DioException and connection errors
  if (e.toString().contains('DioException') ||
      e.toString().contains('connection error') ||
      e.toString().contains('Connection failed')) {
    errorMessage = 'Please check your internet connection and try again.';
  }
  // Handle timeout errors
  else if (e.toString().contains('timeout') ||
      e.toString().contains('timed out')) {
    errorMessage = 'Request timed out. Please try again.';
  }
  // Handle server errors
  else if (e.toString().contains('500') ||
      e.toString().contains('Internal Server Error')) {
    errorMessage = 'Server error. Please try again later.';
  }
  // Handle network errors
  else if (e.toString().contains('network') ||
      e.toString().contains('NetworkException')) {
    errorMessage = 'Network error. Please check your connection.';
  }
  // Handle API response errors
  else if (e is Map &&
      e.containsKey('error') &&
      e['error'].containsKey('message')) {
    errorMessage = e['error']['message'];
  }
  // Handle other specific error messages
  else if (e.toString().contains('message:')) {
    final RegExp regex = RegExp(r'message:\s(.*?),');
    final match = regex.firstMatch(e.toString());
    if (match != null) {
      String extractedMessage = match.group(1)!;
      // Clean up the extracted message if it's too long
      if (extractedMessage.length > 100) {
        errorMessage = 'An error occurred. Please try again.';
      } else {
        errorMessage = extractedMessage;
      }
    }
  }
  // For any other unknown errors, return a generic message
  else if (e.toString().length > 100) {
    errorMessage = 'Something went wrong. Please try again.';
  }

  return errorMessage;
}

Container showLoader() {
  return Container(
    height: Get.height,
    width: Get.width,
    color: Colors.black38,
    alignment: Alignment.center,
    child: const Wrap(children: [CircularProgressIndicator.adaptive()]),
  );
}

/// Beautiful greeting dialog to show after successful subscription purchase
void showPremiumGreetingDialog({
  String? planName,
  String? planPrice,
  VoidCallback? onPrimary,
  VoidCallback? onSecondary,
}) {
  final dark = isDarkMode();

  Get.dialog(
    Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      backgroundColor: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.r),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors:
                dark
                    ? [const Color(0xFF1F1F1F), const Color(0xFF121212)]
                    : [Colors.white, const Color(0xFFF6F2FF)],
          ),
          boxShadow: [
            BoxShadow(
              color: (dark ? Colors.black : AppColors.primaryPurple).withValues(
                alpha: dark ? 0.5 : 0.15,
              ),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
          border: Border.all(
            color: AppColors.primaryPurple.withValues(alpha: 0.15),
            width: 1.2,
          ),
        ),
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header badge
            Container(
              width: 74.r,
              height: 74.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryPurple,
                    AppColors.primaryPurple.withValues(alpha: 0.7),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryPurple.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(
                Icons.verified_rounded,
                color: Colors.white,
                size: 40.r,
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              "You're Premium!",
              textAlign: TextAlign.center,
              style: AppTextStyle.semiBold30(
                color: dark ? Colors.white : AppColors.black0D0C0C,
              ).copyWith(fontSize: 22.sp, height: 1.2),
            ),
            SizedBox(height: 8.h),
            Text(
              'Thanks for subscribing enjoy unlimited scans and smart grading insights.',
              textAlign: TextAlign.center,
              style: AppTextStyle.regular16(
                color: dark ? AppColors.grey9B9B9B : AppColors.grey6D6D6D,
              ).copyWith(fontSize: 13.sp, height: 1.35),
            ),
            if (planName != null || planPrice != null) ...[
              SizedBox(height: 14.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color:
                      (dark
                          ? Colors.white.withValues(alpha: 0.05)
                          : AppColors.greyF6F6F6),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.primaryPurple.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.workspace_premium_rounded,
                      color: AppColors.primaryPurple,
                      size: 20.r,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        [
                          planName,
                          planPrice,
                        ].where((e) => (e ?? '').isNotEmpty).join(' • '),
                        style: AppTextStyle.medium16(
                          color: dark ? Colors.white : AppColors.black0D0C0C,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 18.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  elevation: 0,
                ),
                onPressed: () {
                  Get.back();
                  onPrimary?.call();
                },
                child: Text(
                  'Start Exploring',
                  style: AppTextStyle.medium18(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    barrierDismissible: true,
  );
}
