import 'dart:io';

import 'package:card_centering/apptheme/app_strings.dart'
    show revenueCatAndroidKey, revenueCatAppleKey, entitlementIdentifierAndroid, entitlementIdentifierIos;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'session.dart';

/// CCG Pro subscription (RevenueCat).
class Pro {
  Pro._();
  static bool _ready = false;

  static String get _entitlement => Platform.isIOS ? entitlementIdentifierIos : entitlementIdentifierAndroid;

  static Future<void> init() async {
    try {
      await Purchases.configure(PurchasesConfiguration(Platform.isIOS ? revenueCatAppleKey : revenueCatAndroidKey));
      _ready = true;
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
    } catch (e) {
      debugPrint('Purchases init failed: $e');
    }
  }

  static void _apply(CustomerInfo info) => Session.setPro(info.entitlements.all[_entitlement]?.isActive == true);

  /// Plans to show, cheapest period first.
  static Future<List<Package>> plans() async {
    if (!_ready) return [];
    try {
      final current = (await Purchases.getOfferings()).current;
      if (current == null) return [];
      return [
        if (current.monthly != null) current.monthly!,
        if (current.annual != null) current.annual!,
        ...current.availablePackages.where((p) => p != current.monthly && p != current.annual),
      ];
    } catch (_) {
      return [];
    }
  }

  /// Returns true when Pro is active afterwards. Throws a readable message on failure.
  static Future<bool> buy(Package p) async {
    try {
      final result = await Purchases.purchase(PurchaseParams.package(p));
      _apply(result.customerInfo);
      return Session.isPro;
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) == PurchasesErrorCode.purchaseCancelledError) return false;
      throw e.message ?? 'Purchase failed. Please try again.';
    }
  }

  static Future<bool> restore() async {
    try {
      _apply(await Purchases.restorePurchases());
    } catch (_) {}
    return Session.isPro;
  }
}
