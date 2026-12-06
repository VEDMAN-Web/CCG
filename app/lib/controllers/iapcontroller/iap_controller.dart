import 'package:card_centering/prefmanage/pref_manage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../apptheme/app_strings.dart';
import '../../apptheme/app_constants.dart';
import '../../inapppurchase/revenue_cat_purchase_service.dart';
import '../dashboardcontrollers/home_controller.dart';

class IapController extends GetxController {
  // List<IapModel> iapPlanList = [
  //   IapModel(
  //     planName: 'Basic Plan',
  //     planDesc: '20 scans/mo. Great for casual \ncollectors.',
  //     planPrice: '400',
  //     planId: monthlyBaseKey,
  //   ),
  //   IapModel(
  //     planName: 'Pro Plan',
  //     planDesc: '100 scans/mo. Best for regular \ngrading.',
  //     planPrice: '1000',
  //     planId: monthlyProKey,
  //   ),
  //   IapModel(
  //     planName: 'Elite Plan',
  //     planDesc: '250 scans/mo. Built for power \nusers.',
  //     planPrice: '1500',
  //     planId: monthlyEliteKey,
  //   ),
  // ];
  List<StoreProduct> iapProductsList = [];
  final _isLoading = false.obs;
  final _isPurchasing = false.obs;

  bool get isLoading => _isLoading.value;
  bool get isPurchasing => _isPurchasing.value;

  Future<void> loadOfferings() async {
    _isLoading.value = true;
    try {
      await RevenueCatService.getOfferings();
    } finally {
      _isLoading.value = false;
      update();
    }
  }

  PrefManager prefmanage = PrefManager();
  final RxBool _isSubscribed = false.obs;
  RxBool get isSubscribedObservable => _isSubscribed;
  bool get isSubscribed {
    // If subscription flow is disabled, always return true (no restrictions)
    if (!isPremium) {
      return true;
    }
    return _isSubscribed.value;
  }

  String selectedPlanName = "Pro Plan";
  String selectedPlanPrice = "1000.00";

  void onPlanSelect({required StoreProduct planData}) {
    selectedPlanName = planData.title;
    selectedPlanPrice = "${planData.currencyCode}${planData.priceString}";
    update();
  }

  Future<void> getIAPStatus() async {
    _isSubscribed.value = await PrefManager().getBoolData(key: iapStatusKey);
    debugPrint("isSubscribed ====== ${_isSubscribed.value}");

    // Update free access status when IAP status changes
    try {
      final homeController = Get.put(HomeController());
      await homeController.updateFreeAccessStatus();
    } catch (e) {
      debugPrint("Error updating free access status: $e");
    }
    update();
  }

  @override
  void onInit() {
    super.onInit();
    getIAPStatus();
  }

  void updateSubscriptionStatus(bool isSubscribed) {
    _isSubscribed.value = isSubscribed;
    update();
  }
}
