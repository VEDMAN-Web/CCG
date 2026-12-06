import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:card_centering/apptheme/app_assets.dart';
import 'package:card_centering/pages/authscreens/auth_screen.dart';
import 'package:card_centering/pages/dashboard/dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../apptheme/app_colors.dart';
import '../apptheme/app_strings.dart';
import '../apptheme/app_textstyle.dart';

class SplashScreen extends StatefulWidget {
  final bool isLogin;
  const SplashScreen({super.key, required this.isLogin});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    Future.delayed(3.seconds, () {
      if (Platform.isIOS) {
        requestATTPermission();
      }
      Get.offAll(
        () => widget.isLogin ? const DashboardScreen() : const AuthScreen(),
        transition: Transition.rightToLeftWithFade,
      );
    });
    super.initState();
  }

  Future<void> requestATTPermission() async {
    final trackingStatus = await AppTrackingTransparency.trackingAuthorizationStatus;

    if (trackingStatus == TrackingStatus.notDetermined) {
      final status = await AppTrackingTransparency.requestTrackingAuthorization();
      debugPrint('Tracking permission: $status');
    }

    final idfa = await AppTrackingTransparency.getAdvertisingIdentifier();
    debugPrint('Advertising Identifier: $idfa');

    Future.delayed(Duration(seconds: 1), () async {
      await requestPermission();
    });
  }

  Future<void> requestPermission() async {
    PermissionStatus status = await Permission.notification.request();

    try {
      if (status.isGranted) {
        debugPrint('✅ Notification permission already granted.');
        return;
      }

      if (status.isDenied || status.isRestricted) {
        debugPrint("🛑 Notification permission denied, requesting again...");
        final newStatus = await Permission.notification.request();

        if (newStatus.isGranted) {
          debugPrint("✅ Notification permission granted after request.");
        } else if (newStatus.isDenied) {
          debugPrint("❌ User denied notification permission.");
        } else if (newStatus.isPermanentlyDenied) {
          debugPrint("⚠️ Notification permission permanently denied. Redirecting to settings...");
          // Open settings to manually enable notifications
        }
      }
    } catch (e) {
      debugPrint("===$e");
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: Size(double.infinity, 0),
        child: AppBar(elevation: 0, systemOverlayStyle: SystemUiOverlayStyle.light),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(AppAssets.imgLogo, height: 150, width: 150),
            Text.rich(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              TextSpan(
                children: [
                  TextSpan(text: center.tr, style: AppTextStyle.bold36(color: AppColors.primaryPurple)),
                  TextSpan(text: grade.tr, style: AppTextStyle.medium30(color: AppColors.black0D0C0C)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
