import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../apptheme/app_strings.dart';
import '../../prefmanage/pref_manage.dart';

class DashboardController extends GetxController {
  int currentIndex = 0;
  bool isScanned = false;

  RxInt searchCount = 0.obs;
  String? guideVideoUrl;

  void onBottomNavBarTapped(int index) {
    currentIndex = index;
    update();
  }

  Future<void> getSearchCount() async {
    searchCount.value = await PrefManager().getIntData(key: userSearchCount);

    debugPrint("search Count ==== ${searchCount.value}");
  }

  void setScanStatus(bool value) {
    isScanned = value;
    update();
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
          debugPrint(
            "⚠️ Notification permission permanently denied. Redirecting to settings...",
          );
          // Open settings to manually enable notifications
        }
      }
    } catch (e) {
      debugPrint("===$e");
    }
  }

  @override
  void onInit() {
    getSearchCount();
    Future.delayed(Duration(seconds: 1)).then((value) {
      requestPermission();
    });
    super.onInit();
  }
}
