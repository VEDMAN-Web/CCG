import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:get/get.dart';

import '../widgets/common_button.dart';
import 'app_colors.dart';
import 'app_textstyle.dart';
import '../prefmanage/pref_manage.dart';
import 'app_strings.dart';
import 'app_constants.dart';
import '../widgets/common_widgets.dart' show showToast;

Future<bool> askPermission(PermissionStatus status, String type, {bool? isHome}) async {
  switch (status) {
    case PermissionStatus.denied:
      if (type == "Photos" && isHome == true) {
        // Get.find<HomeController>().pickQrImage();
      } else if (type == "Photos" && isHome == false) {
        // Get.find<AddManualController>().pickImage();
      }
      return false;
    case PermissionStatus.granted:
      return true;
    case PermissionStatus.restricted:
      return false;
    case PermissionStatus.limited:
      return true;
    case PermissionStatus.permanentlyDenied:
      Get.dialog(
        transitionCurve: Curves.ease,
        barrierDismissible: false,
        Dialog(
          backgroundColor: AppColors.whiteColor,
          insetAnimationCurve: Curves.linear,
          insetPadding: EdgeInsets.symmetric(horizontal: Get.width * .05),
          child: PopScope(
            // ignore: deprecated_member_use
            onPopInvoked: (val) async => true,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Need Access", style: AppTextStyle.semiBold22()),
                  SizedBox(height: Get.height * .02),
                  Text(
                    "The app has been denied $type access. You can allow it in app settings.",
                    textAlign: TextAlign.center,
                    style: AppTextStyle.semiBold16(color: AppColors.hintColor),
                  ),
                  SizedBox(height: Get.height * .05),
                  Row(
                    children: [
                      Expanded(
                        child: CommonButton(
                          buttonColor: AppColors.primaryColor,
                          borderColor: Colors.transparent,
                          onPressed: () async {
                            Get.back();
                            openAppSettings();
                          },
                          buttonHeight: Get.height * 0.06,
                          buttonWidth: Get.width,
                          child: Text("Go Settings", style: AppTextStyle.semiBold16(color: AppColors.whiteColor)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CommonButton(
                          buttonColor: AppColors.whiteColor,
                          borderColor: AppColors.hintColor,
                          onPressed: () {
                            Get.back();
                          },
                          buttonHeight: Get.height * 0.06,
                          buttonWidth: Get.width,
                          child: Text("Cancel", style: AppTextStyle.semiBold16(color: AppColors.hintColor)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      return false;
    case PermissionStatus.provisional:
      return false;
  }
}

/// Check if user has free access (either in free trial period or has active subscription)
Future<bool> hasFreeAccess() async {
  // If subscription flow is disabled, always return true (no restrictions)
  if (!isPremium) {
    return true;
  }

  // CCG guest mode: guests are limited by their free-scan count instead.
  if (!await isLoggedIn()) {
    return true;
  }

  final prefManager = PrefManager();

  // Check if user has active subscription/purchase
  final isSubActive = await prefManager.getBoolData(key: iapStatusKey);
  if (isSubActive) {
    return true; // User has purchased, no restrictions
  }

  // If no active subscription, check if user is in free trial period (1 week from registration)
  final registrationDateStr = await prefManager.getStringData(key: userRegistrationDate);
  if (registrationDateStr == null || registrationDateStr.isEmpty) {
    return false; // No registration date found
  }

  try {
    final registrationDate = DateTime.parse(registrationDateStr);
    final currentDate = DateTime.now();
    final difference = currentDate.difference(registrationDate).inDays;

    // Free trial is 7 days (1 week)
    // Even if user unsubscribed, they still get access if within trial period
    return difference <= 7;
  } catch (e) {
    return false; // Invalid date format
  }
}


// ---- CCG guest mode -------------------------------------------------------
// Guests can scan a few cards before signing up. Saving needs an account.

const guestScanCountKey = "guest_scan_count";
const guestFreeScans = 3;

Future<bool> isLoggedIn() async => await PrefManager().getBoolData(key: isLoginKey);

/// True while the guest still has free scans; explains why once they are used up.
/// Opening the camera does not use a scan: only a finished result does.
Future<bool> useGuestScan() async {
  final used = int.tryParse(await PrefManager().getStringData(key: guestScanCountKey) ?? '') ?? 0;
  if (used >= guestFreeScans) {
    showToast(message: "You've used your $guestFreeScans free scans. Sign in free to keep scanning.");
    return false;
  }
  return true;
}

/// Counts one finished guest scan.
Future<void> countGuestScan() async {
  final pref = PrefManager();
  final used = int.tryParse(await pref.getStringData(key: guestScanCountKey) ?? '') ?? 0;
  await pref.setStringData(key: guestScanCountKey, value: '${used + 1}');
}
