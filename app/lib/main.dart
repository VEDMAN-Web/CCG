import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'ccg/core/purchases.dart';
import 'ccg/core/session.dart';
import 'ccg/core/theme.dart';
import 'ccg/ui/start.dart';
import 'firebase_options.dart';
import 'localization/localization.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };
  await Session.init();
  Pro.init(); // no need to wait: it updates the Pro flag in the background
  runApp(const CcgApp());
}

class CcgApp extends StatelessWidget {
  const CcgApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ScreenUtil + translations are kept for the camera screens, which use them.
    return ScreenUtilInit(
      designSize: const Size(430, 932),
      minTextAdapt: true,
      child: GetMaterialApp(
        title: 'CCG',
        debugShowCheckedModeBanner: false,
        theme: ccgTheme(),
        themeMode: ThemeMode.light,
        translations: Localization(),
        locale: const Locale('en', 'US'),
        fallbackLocale: const Locale('en', 'US'),
        home: const StartGate(),
      ),
    );
  }
}
