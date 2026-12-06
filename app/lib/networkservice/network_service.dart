import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';

class NetworkConnectionService {
  static late StreamSubscription connectivitySubscription;
  static bool isNetworkConnected = false;

  Future<void> init() async {
    initConnectivity();
    await checkConnectivity();
  }

  void initConnectivity() {
    connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      event,
    ) async {
      // await checkConnectivity();
    });
  }

  Future checkConnectivity({VoidCallback? onYesTap}) async {
    isNetworkConnected = await InternetConnectionChecker.instance.hasConnection;
    debugPrint('isNetworkConnected: $isNetworkConnected');
    if (!isNetworkConnected) {
    } else {
      if (onYesTap != null) {
        onYesTap.call();
      }
    }
  }
}
