import 'dart:io';

import 'package:card_centering/apptheme/app_assets.dart';
import 'package:card_centering/apptheme/app_colors.dart';
import 'package:card_centering/apptheme/app_constants.dart';
import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/apptheme/app_textstyle.dart';
import 'package:card_centering/apptheme/app_utils.dart';
import 'package:card_centering/controllers/authcontroller/auth_controller.dart';
import 'package:card_centering/controllers/dashboardcontrollers/dashboard_controller.dart';
import 'package:card_centering/controllers/dashboardcontrollers/home_controller.dart';
import 'package:card_centering/controllers/dashboardcontrollers/manual_grade_controller.dart';
import 'package:card_centering/controllers/dashboardcontrollers/setting_controller.dart';
import 'package:card_centering/pages/authscreens/auth_screen.dart';
import 'package:card_centering/pages/dashboard/pages/collectionmodule/collection_screen.dart';
import 'package:card_centering/pages/dashboard/pages/home_page.dart';
import 'package:card_centering/pages/dashboard/pages/paywallscreen/paywall_screen.dart';
import 'package:card_centering/pages/dashboard/pages/setting_screen.dart';
import 'package:card_centering/pages/dashboard/pages/settingpage/edit_profile.dart';
import 'package:card_centering/pages/dashboard/pages/settingpage/faq_screen.dart';
import 'package:card_centering/pages/dashboard/pages/settingpage/language_page.dart';
import 'package:card_centering/pages/onboardscreen/card_scanning_guide_page.dart';
import 'package:card_centering/prefmanage/pref_manage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shimmer/shimmer.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../controllers/profilecontroller/profile_controller.dart';
import '../../main.dart';
import '../../widgets/common_button.dart';
import '../../widgets/youtube_video_dialog.dart';
import 'pages/drawerscreen/favorite_screen.dart';
import 'pages/price_checker_page.dart';
import 'pages/searchcard/search_card_page.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AuthController authController = Get.put(AuthController());
  final ManualGradeController manualGradeController = Get.put(
    ManualGradeController(),
  );
  List<Widget> pages = [
    const HomePage(),
    const CollectionScreen(),
    const SearchCardPage(),
    const SettingScreen(),
  ];

  final scaffoldKey = GlobalKey<ScaffoldState>();

  List<TargetFocus> targets = [];
  List<TargetFocus> manualTargets = [];
  GlobalKey keyAutoScan = GlobalKey();
  GlobalKey keyCollection = GlobalKey();
  GlobalKey keyDrawer = GlobalKey();
  GlobalKey keyManualGrading = GlobalKey();

  TutorialCoachMark? tutorialCoachMark;
  TutorialCoachMark? manualGradingTutorialCoachMark;

  bool isShow = false;

  void showTutorial() {
    initTargets();

    tutorialCoachMark = TutorialCoachMark(
      targets: targets,
      colorShadow: Colors.white,
      textSkip: "SKIP",
      textStyleSkip: AppTextStyle.medium20(color: AppColors.black0D0C0C),
      paddingFocus: 10,
      opacityShadow: 0.8,
      onFinish: () async {
        PrefManager().setBoolData(key: homeAppTutorial, value: true);
        // isShow = await PrefManager().getBoolData(key: homeAppTutorial);
        // setState(() {});
        //
        // Future.delayed()

        // scaffoldKey.currentState!.openDrawer();
        // WidgetsBinding.instance.addPostFrameCallback((_) async {
        //   bool isManualShow = await PrefManager().getBoolData(
        //     key: manualTutorial,
        //   );
        //   setState(() {});
        //
        //   if (isManualShow == false) {
        //     showManualGradingTutorial();
        //   }
        // });
        debugPrint("Tutorial finished");
      },
      onSkip: () {
        PrefManager().setBoolData(key: homeAppTutorial, value: true);
        debugPrint("Tutorial skipped");
        return true;
      },
    )..show(context: context);
  }

  void initTargets() {
    targets.add(
      TargetFocus(
        alignSkip: Alignment.topRight,
        keyTarget: keyAutoScan,
        enableOverlayTab: true,
        contents: [
          TargetContent(
            align: ContentAlign.top,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Scan Card',
                  style: AppTextStyle.medium24(
                    color:
                        isDarkMode()
                            ? AppColors.black0D0C0C
                            : AppColors.whiteColor,
                  ),
                ),
                Text(
                  'Tap Here to Scan your card and get Card\'s Info',
                  style: AppTextStyle.medium18(
                    color:
                        isDarkMode()
                            ? AppColors.black0D0C0C
                            : AppColors.whiteColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    targets.add(
      TargetFocus(
        keyTarget: keyCollection,
        alignSkip: Alignment.topRight,
        enableOverlayTab: true,
        contents: [
          TargetContent(
            align: ContentAlign.top,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Collections',
                  style: AppTextStyle.medium24(
                    color:
                        isDarkMode()
                            ? AppColors.black0D0C0C
                            : AppColors.whiteColor,
                  ),
                ),
                Text(
                  'Create Your Card\'s Collection to get easy access of your cards',
                  style: AppTextStyle.medium18(
                    color:
                        isDarkMode()
                            ? AppColors.black0D0C0C
                            : AppColors.whiteColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    targets.add(
      TargetFocus(
        enableOverlayTab: true,
        keyTarget: keyDrawer,
        alignSkip: Alignment.topRight,
        contents: [
          TargetContent(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Lottie.asset('assets/animation/left_swipe.json',
                //     height: 70, width: 70, fit: BoxFit.cover),
                Text(
                  'Menu',
                  style: AppTextStyle.medium24(
                    color:
                        isDarkMode()
                            ? AppColors.black0D0C0C
                            : AppColors.whiteColor,
                  ),
                ),
                // Text(
                //   'Create Your Card\'s Collection to get easy access of your cards',
                //    style: AppTextStyle.medium18(color: isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C ),
                // )
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool isManualShow = false;

  Future<void> isShowTutorial() async {
    bool isShow = await PrefManager().getBoolData(key: homeAppTutorial);
    isManualShow = await PrefManager().getBoolData(key: manualTutorial);
    setState(() {});
    if (isShow == false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showTutorial();
      });
    }
    // if (isManualShow == false) {
    //   showManualGradingTutorial();
    // }

    debugPrint("isShowTutorial ==== $isShow ======== $isManualShow");
  }

  void initManualTutorial() {
    manualTargets.add(
      TargetFocus(
        shape: ShapeLightFocus.RRect,
        radius: 8,
        paddingFocus: 30,
        // targetPosition: TargetPosition(Size(200, 200), Offset(-100, 100)),
        alignSkip: Alignment.topRight,
        keyTarget: keyManualGrading,
        contents: [
          TargetContent(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Manual Card Grading',
                  style: AppTextStyle.medium24(
                    color:
                        isDarkMode()
                            ? AppColors.black0D0C0C
                            : AppColors.whiteColor,
                  ),
                ),
                Text(
                  'Grade Your Card Manually',
                  style: AppTextStyle.medium18(
                    color:
                        isDarkMode()
                            ? AppColors.black0D0C0C
                            : AppColors.whiteColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void showManualGradingTutorial() {
    initManualTutorial();
    manualGradingTutorialCoachMark = TutorialCoachMark(
      targets: manualTargets,
      colorShadow: Colors.white,
      textSkip: "SKIP",
      textStyleSkip: AppTextStyle.medium20(color: AppColors.black0D0C0C),
      paddingFocus: 10,
      opacityShadow: 0.8,
      onFinish: () {
        PrefManager().setBoolData(key: manualTutorial, value: true);
        debugPrint("Tutorial finished");
      },
      onSkip: () {
        PrefManager().setBoolData(key: manualTutorial, value: true);
        debugPrint("Tutorial skipped");
        return true;
      },
    )..show(context: context);
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      Future.delayed(1.seconds, () {
        isShowTutorial();
      });
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    Get.put(DashboardController());
    Get.put(ProfileController());
    Get.put(SettingController());
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (Get.find<DashboardController>().currentIndex == 0) {
          showDialog(
            context: context,
            builder: (context) {
              return exitSheet();
            },
          );
        } else {
          Get.find<DashboardController>().currentIndex = 0;
          Get.find<DashboardController>().update();
        }
      },
      child: GetBuilder<DashboardController>(
        builder:
            (controller) => Scaffold(
              key: scaffoldKey,
              backgroundColor:
                  isDarkMode() ? AppColors.black121212 : AppColors.canvas,
              drawer: drawerWidget(),
              appBar:
                  controller.currentIndex != 0
                      ? null
                      : controller.isScanned == true
                      ? null
                      : AppBar(
                        toolbarHeight: 80.h,
                        leading: Column(
                          key: keyDrawer,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            GestureDetector(
                              onTap: () async {
                                bool isLogin = await PrefManager().getBoolData(
                                  key: isLoginKey,
                                );
                                if (isLogin == true) {
                                  // bool isShow = await PrefManager().getBoolData(
                                  //   key: manualTutorial,
                                  // );
                                  Get.find<DashboardController>().onBottomNavBarTapped(3);
                                  // WidgetsBinding.instance.addPostFrameCallback((
                                  //   _,
                                  // ) {
                                  //   if (isShow == false) {
                                  //     showManualGradingTutorial();
                                  //   }
                                  // });
                                } else {
                                  authController.clearAll();
                                  showModalBottomSheet(
                                    context: context,
                                    builder: (context) {
                                      return LoginBottomSheet();
                                    },
                                  );
                                }
                              },
                              child: Container(
                                height: 45.h,
                                width: 45.w,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      isDarkMode()
                                          ? AppColors.black121212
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
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12.r),
                                      child: Image.asset(
                                        'assets/images/img_logo.png',
                                        width: 40.w,
                                        height: 40.w,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        systemOverlayStyle: SystemUiOverlayStyle(
                          statusBarIconBrightness:
                              isDarkMode() ? Brightness.light : Brightness.dark,
                        ),
                        actions: [
                          GestureDetector(
                            onTap: () {
                              showDialog(
                                context: context,
                                builder:
                                    (context) => YouTubeVideoDialog(
                                      videoUrl: controller.guideVideoUrl ?? "",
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
                          SizedBox(width: 10),
                          GestureDetector(
                            onTap: () {
                              Get.to(
                                () => CardScanningGuidePage(
                                  guidVideoUrl: controller.guideVideoUrl,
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
                                    CupertinoIcons.info_circle_fill,
                                    color: AppColors.primaryPurple,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (isPremium) ...[
                            SizedBox(width: 10),
                            if (subActive == false)
                              GestureDetector(
                                onTap: () {
                                  // Replace your current showModalBottomSheet call with this:
                                  showModalBottomSheet(
                                    isScrollControlled: true,
                                    context: context,
                                    backgroundColor: Colors.transparent,
                                    builder: (context) {
                                      return DraggableScrollableSheet(
                                        initialChildSize: 0.85,
                                        // Start at 60% of screen height
                                        minChildSize: 0.3,
                                        // Minimum 30% of screen height
                                        maxChildSize: 0.9,
                                        // Maximum 90% of screen height
                                        expand: false,
                                        builder: (context, scrollController) {
                                          return Container(
                                            decoration: BoxDecoration(
                                              color:
                                                  isDarkMode()
                                                      ? AppColors.black1E1E1E
                                                      : AppColors.whiteColor,
                                              borderRadius: BorderRadius.only(
                                                topRight: Radius.circular(20.r),
                                                topLeft: Radius.circular(20.r),
                                              ),
                                            ),
                                            child: PaywallScreen(),
                                          );
                                        },
                                      );
                                    },
                                  );
                                  // showModalBottomSheet(
                                  //   constraints: BoxConstraints(
                                  //     maxHeight:
                                  //         MediaQuery.of(context).size.height *
                                  //         0.8,
                                  //     minHeight:
                                  //         MediaQuery.of(context).size.height *
                                  //         0.8,
                                  //   ),
                                  //   isScrollControlled: true,
                                  //   context: context,
                                  //   builder: (context) {
                                  //     return PaywallScreen();
                                  //   },
                                  // );
                                },
                                child: SvgPicture.asset(
                                  AppAssets.imgPremium,
                                  width: 45.h,
                                  height: 45.h,
                                ),
                              ),
                          ],

                          SizedBox(width: 20.w),
                        ],
                      ),
              body: GetBuilder<DashboardController>(
                builder:
                    (dashboardController) => Center(
                      child: pages.elementAt(dashboardController.currentIndex),
                    ),
              ),
              floatingActionButton:
                  MediaQuery.of(context).viewInsets.bottom != 0
                      ? null
                      : (controller.isScanned == true)
                      ? SizedBox()
                      : FloatingActionButton(
                        key: keyAutoScan,
                        heroTag: null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        onPressed: () async {
                          bool isLogin = await PrefManager().getBoolData(
                            key: isLoginKey,
                          );
                          if (isLogin == true || await useGuestScan()) {
                            // showDialog(
                            //   context: context,
                            //   builder: (context) {
                            //     return scanCardDialog(controller);
                            //   },
                            // );

                            bool hasSeen = await PrefManager().getBoolData(
                              key: hasSeenScanGuide,
                            );
                            if (hasSeen == true) {
                              await manualGradeController.scanPhoto(
                                isFront: true,
                              );
                            } else {
                              Get.to(
                                () => CardScanningGuidePage(
                                  showVideoOnFirstVisit: true,
                                  guidVideoUrl: controller.guideVideoUrl,
                                  onStart: () async {
                                    await PrefManager().setBoolData(
                                      key: hasSeenScanGuide,
                                      value: true,
                                    );
                                    await manualGradeController.scanPhoto(
                                      isFront: true,
                                    );
                                  },
                                ),
                              );
                            }
                          } else {
                            authController.clearAll();
                            showModalBottomSheet(
                              context: context,
                              builder: (context) {
                                return LoginBottomSheet();
                              },
                            );
                          }
                        },
                        backgroundColor: AppColors.primaryColor,
                        elevation: 6,
                        child: const Icon(
                          Icons.center_focus_strong_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.centerDocked,
              bottomNavigationBar:
                  (controller.isScanned == true)
                      ? SizedBox()
                      : GetBuilder<DashboardController>(
                        builder:
                            (dashboardController) => Container(
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color:
                                        isDarkMode()
                                            ? AppColors.grey2A2A2A
                                            : AppColors.greyEBEBEB,
                                  ),
                                ),
                              ),
                              child: BottomAppBar(
                                padding: EdgeInsets.only(top: 15.h),
                                color:
                                    context.isDarkMode
                                        ? AppColors.black1E1E1E
                                        : AppColors.whiteColor,
                                child: Row(
                                  children: [
                                    // Left side icons
                                    Expanded(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        onTap: () async {
                                          dashboardController
                                              .onBottomNavBarTapped(0);
                                        },
                                        child: _ccgTab(0, Icons.home_outlined, Icons.home_rounded, home.tr),
                                      ),
                                    ),

                                    Expanded(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        key: keyCollection,
                                        onTap: () async {
                                          bool isLogin = await PrefManager()
                                              .getBoolData(key: isLoginKey);
                                          if (isLogin == true) {
                                            dashboardController
                                                .onBottomNavBarTapped(1);
                                          } else {
                                            authController.clearAll();
                                            showModalBottomSheet(
                                              context: context,
                                              builder: (context) {
                                                return LoginBottomSheet();
                                              },
                                            );
                                          }
                                        },
                                        child: _ccgTab(1, Icons.layers_outlined, Icons.layers_rounded, collection.tr),
                                      ),
                                    ),

                                    Expanded(
                                      child: Visibility(
                                        visible: false,
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.translucent,
                                          onTap: () {
                                            dashboardController
                                                .onBottomNavBarTapped(1);
                                          },
                                          child: Column(
                                            children: [
                                              dashboardController
                                                          .currentIndex ==
                                                      1
                                                  ? SvgPicture.asset(
                                                    AppAssets
                                                        .icCollectionSelected,
                                                    width: 24,
                                                    height: 24,
                                                  )
                                                  : SvgPicture.asset(
                                                    AppAssets.icCollection,
                                                    width: 24,
                                                    height: 24,
                                                  ),
                                              SizedBox(height: 5.h),

                                              Text(
                                                collection.tr,
                                                style: AppTextStyle.medium16(
                                                  color:
                                                      dashboardController
                                                                  .currentIndex ==
                                                              1
                                                          ? isDarkMode()
                                                              ? AppColors
                                                                  .whiteColor
                                                              : AppColors
                                                                  .black0D0C0C
                                                          : isDarkMode()
                                                          ? AppColors.grey888888
                                                          : AppColors
                                                              .grey9B9B9B,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ), // Right side icons
                                    Expanded(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        onTap: () async {
                                          bool isLogin = await PrefManager()
                                              .getBoolData(key: isLoginKey);
                                          if (isLogin == true) {
                                            if (isPremium) {
                                              // Check if user has free access
                                              final hasAccess =
                                                  await hasFreeAccess();
                                              if (!hasAccess) {
                                                showModalBottomSheet(
                                                  isScrollControlled: true,
                                                  context: context,
                                                  backgroundColor:
                                                      Colors.transparent,
                                                  builder: (context) {
                                                    return DraggableScrollableSheet(
                                                      initialChildSize: 0.85,
                                                      // Start at 60% of screen height
                                                      minChildSize: 0.3,
                                                      // Minimum 30% of screen height
                                                      maxChildSize: 0.9,
                                                      // Maximum 90% of screen height
                                                      expand: false,
                                                      builder: (
                                                        context,
                                                        scrollController,
                                                      ) {
                                                        return Container(
                                                          decoration: BoxDecoration(
                                                            color:
                                                                isDarkMode()
                                                                    ? AppColors
                                                                        .black1E1E1E
                                                                    : AppColors
                                                                        .whiteColor,
                                                            borderRadius:
                                                                BorderRadius.only(
                                                                  topRight:
                                                                      Radius.circular(
                                                                        20.r,
                                                                      ),
                                                                  topLeft:
                                                                      Radius.circular(
                                                                        20.r,
                                                                      ),
                                                                ),
                                                          ),
                                                          child:
                                                              PaywallScreen(),
                                                        );
                                                      },
                                                    );
                                                  },
                                                );
                                                return;
                                              }
                                            }
                                            dashboardController
                                                .onBottomNavBarTapped(2);
                                          } else {
                                            authController.clearAll();
                                            showModalBottomSheet(
                                              context: context,
                                              builder: (context) {
                                                return LoginBottomSheet();
                                              },
                                            );
                                          }
                                        },
                                        child: _ccgTab(2, Icons.sell_outlined, Icons.sell_rounded, 'Prices'.tr),
                                      ),
                                    ),

                                    Expanded(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        onTap: () async {
                                          bool isLogin = await PrefManager()
                                              .getBoolData(key: isLoginKey);
                                          if (isLogin == true) {
                                            dashboardController
                                                .onBottomNavBarTapped(3);
                                          } else {
                                            authController.clearAll();
                                            showModalBottomSheet(
                                              context: context,
                                              builder: (context) {
                                                return LoginBottomSheet();
                                              },
                                            );
                                          }
                                        },
                                        child: _ccgTab(3, Icons.person_outline_rounded, Icons.person_rounded, 'Profile'.tr),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ),
            ),
      ),
    );
  }

  /// CCG bottom-menu tab: line icon + label, blue when active, small bar indicator.
  Widget _ccgTab(int index, IconData icon, IconData activeIcon, String label) {
    final active = Get.find<DashboardController>().currentIndex == index;
    final color = active
        ? (isDarkMode() ? const Color(0xFF8EAEFF) : AppColors.primaryColor)
        : (isDarkMode() ? const Color(0xFF9AA6BD) : AppColors.slate);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedScale(
          scale: active ? 1.08 : 1.0,
          duration: const Duration(milliseconds: 180),
          child: Icon(active ? activeIcon : icon, size: 24, color: color),
        ),
        SizedBox(height: 4.h),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'IBMPlexSans',
            fontSize: 12.sp,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: color,
          ),
        ),
        SizedBox(height: 4.h),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          height: 3,
          width: active ? 16 : 0,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
      ],
    );
  }

  Drawer drawerWidget() {
    return Drawer(
      backgroundColor:
          isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      shape: RoundedRectangleBorder(),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  SizedBox(height: 50.h),
                  Row(
                    children: [
                      Image.asset(
                        // isDarkMode() ? AppAssets.icLogoDark : AppAssets.icLogo,
                        isDarkMode()
                            ? AppAssets.imgWhiteLogo
                            : AppAssets.imgLogo,
                        height: 50,
                        width: 50,
                      ),
                      SizedBox(width: 15.w),
                      Expanded(
                        child: Text.rich(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          TextSpan(
                            children: [
                              TextSpan(
                                text: center.tr,
                                style: AppTextStyle.bold36(
                                  color: AppColors.primaryPurple,
                                ),
                              ),
                              TextSpan(
                                text: grade.tr,
                                style: AppTextStyle.medium30(
                                  color:
                                      isDarkMode()
                                          ? AppColors.whiteColor
                                          : AppColors.black0D0C0C,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 25.h),
                  Text(
                    general.tr.toUpperCase(),
                    style: AppTextStyle.medium18(color: AppColors.grey9B9B9B),
                  ),
                  SizedBox(height: 30.h),
                  GestureDetector(
                    // key: keyManualGrading,
                    onTap: () async {
                      scaffoldKey.currentState!.closeDrawer();
                      // Future.delayed(200.milliseconds, () {
                      //   Get.to(() => PreviewManualGradingPage(), transition: Transition.rightToLeftWithFade);
                      // });
                      await Get.find<HomeController>().getImageFromCamera(true);
                    },

                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                      child: Row(
                        children: [
                          SvgPicture.asset(
                            AppAssets.icMagicWand,
                            width: 20,
                            height: 20,
                            colorFilter: ColorFilter.mode(
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.primaryPurple,
                              BlendMode.srcIn,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Text(
                              predictiveScan.tr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyle.medium20(
                                color:
                                    isDarkMode()
                                        ? AppColors.grey9B9B9B
                                        : AppColors.black0D0C0C,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 30.h),
                  drawerTile(
                    icon: AppAssets.icFavorite,
                    title: favorites.tr,
                    onTap: () {
                      scaffoldKey.currentState!.closeDrawer();
                      Future.delayed(200.milliseconds, () {
                        Get.to(
                          () => FavoriteScreen(),
                          transition: Transition.rightToLeftWithFade,
                        );
                      });
                    },
                  ),
                  // SizedBox(height: 30.h),
                  // drawerTile(
                  //   icon: AppAssets.icTutorial,
                  //   title: appTutorial.tr,
                  //   onTap: () {
                  //     scaffoldKey.currentState!.closeDrawer();
                  //     Future.delayed(200.milliseconds, () {
                  //       if (isShow == false) {
                  //         showTutorial();
                  //       }
                  //     });
                  //   },
                  // ),
                  SizedBox(height: 30.h),
                  drawerTile(
                    icon: AppAssets.icLanguage,
                    title: language.tr,
                    onTap: () {
                      scaffoldKey.currentState!.closeDrawer();
                      Future.delayed(200.milliseconds, () {
                        Get.to(
                          () => LanguagePage(),
                          transition: Transition.rightToLeftWithFade,
                        );
                      });
                    },
                  ),
                  SizedBox(height: 30.h),
                  drawerTile(
                    icon: AppAssets.icPriceChecker,
                    title: priceChecker.tr,
                    onTap: () async {
                      scaffoldKey.currentState!.closeDrawer();
                      // If subscription flow is disabled, skip access check
                      if (isPremium) {
                        final hasAccess = await hasFreeAccess();
                        if (!hasAccess) {
                          showModalBottomSheet(
                            isScrollControlled: true,
                            context: context,
                            backgroundColor: Colors.transparent,
                            builder: (context) {
                              return DraggableScrollableSheet(
                                initialChildSize: 0.85,
                                // Start at 60% of screen height
                                minChildSize: 0.3,
                                // Minimum 30% of screen height
                                maxChildSize: 0.9,
                                // Maximum 90% of screen height
                                expand: false,
                                builder: (context, scrollController) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      color:
                                          isDarkMode()
                                              ? AppColors.black1E1E1E
                                              : AppColors.whiteColor,
                                      borderRadius: BorderRadius.only(
                                        topRight: Radius.circular(20.r),
                                        topLeft: Radius.circular(20.r),
                                      ),
                                    ),
                                    child: PaywallScreen(),
                                  );
                                },
                              );
                            },
                          );
                          return;
                        }
                      }
                      Future.delayed(200.milliseconds, () {
                        Get.to(
                          () => PriceCheckerPage(),
                          transition: Transition.rightToLeftWithFade,
                        );
                      });
                    },
                  ),
                  SizedBox(height: 25.h),
                  Text(
                    aboutUs.tr.toUpperCase(),
                    style: AppTextStyle.medium18(color: AppColors.grey9B9B9B),
                  ),

                  SizedBox(height: 30.h),
                  drawerTile(
                    icon: AppAssets.icPrivacy,
                    title: privacyPolicy.tr,
                    onTap: () async {
                      scaffoldKey.currentState!.closeDrawer();
                      await launchUrl(
                        Uri.parse(
                          'https://center-grade.blogspot.com/2025/05/privacy-policy.html',
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 30.h),
                  drawerTile(
                    icon: AppAssets.icFaq,
                    title: faq.tr,
                    onTap: () {
                      scaffoldKey.currentState!.closeDrawer();
                      Future.delayed(200.milliseconds, () {
                        Get.to(
                          () => FaqScreen(),
                          transition: Transition.rightToLeftWithFade,
                        );
                      });
                    },
                  ),
                  SizedBox(height: 30.h),
                  drawerTile(
                    icon: AppAssets.icLogout,
                    title: logout.tr,
                    onTap: () {
                      scaffoldKey.currentState!.closeDrawer();
                      showDialog(
                        context: context,
                        builder: (context) {
                          return showLogOutDialog(
                            onLogoutTap: () async {
                              Get.back();
                              // google_sign_in v7.x removed `isSignedIn()` and
                              // the unnamed constructor. Use the singleton
                              // instance + `signOut()`, which is a no-op when
                              // the user wasn't signed in.
                              try {
                                await GoogleSignIn.instance.signOut();
                              } catch (_) {
                                // ignore — user may not have signed in via Google
                              }
                              await FirebaseAuth.instance.signOut();
                              final appleUser =
                                  FirebaseAuth.instance.currentUser;
                              if (appleUser != null &&
                                  appleUser.providerData.any(
                                    (provider) =>
                                        provider.providerId == 'apple.com',
                                  )) {
                                await FirebaseAuth.instance.signOut();
                              }
                              PrefManager().setBoolData(
                                key: isLoginKey,
                                value: false,
                              );
                              PrefManager().setBoolData(
                                key: isFirst,
                                value: true,
                              );
                              await PrefManager().clearPref();
                              // Also clear subscription flags to avoid stale state between accounts
                              await PrefManager().setBoolData(
                                key: iapStatusKey,
                                value: false,
                              );
                              // Reset any in-memory states related to trial/subscription
                              if (Get.isRegistered<HomeController>()) {
                                try {
                                  Get.delete<HomeController>(force: true);
                                } catch (_) {}
                              }
                              PrefManager().setBoolData(
                                key: homeAppTutorial,
                                value: true,
                              );
                              PrefManager().setBoolData(
                                key: manualTutorial,
                                value: true,
                              );
                              Get.find<SettingController>().setThemeMode(
                                value: context.isDarkMode ? false : true,
                              );
                              Get.offAll(() => AuthScreen());
                              Get.find<DashboardController>().update();
                            },
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),

            GetBuilder<ProfileController>(
              builder:
                  (controller) => Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          controller.userProfileImage.isNotEmpty
                              ? ClipRRect(
                                borderRadius: BorderRadius.circular(25.r),
                                child: CircleAvatar(
                                  radius: 25.r,
                                  backgroundColor:
                                      isDarkMode()
                                          ? AppColors.grey2A2A2A
                                          : AppColors.greyEBEBEB,
                                  child: ClipOval(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        // border: Border.all(
                                        //   color: AppColors.greyEBEBEB,
                                        // ),
                                      ),
                                      child: Image.network(
                                        controller.userProfileImage,
                                        fit: BoxFit.cover,
                                        height: 50.r,
                                        width: 50.r,
                                        loadingBuilder: (
                                          context,
                                          child,
                                          loadingProgress,
                                        ) {
                                          if (loadingProgress == null) {
                                            return child;
                                          }
                                          return Shimmer.fromColors(
                                            baseColor:
                                                isDarkMode()
                                                    ? AppColors.grey2A2A2A
                                                    : Colors.grey[300]!,
                                            highlightColor:
                                                isDarkMode()
                                                    ? AppColors.grey9B9B9B
                                                    : Colors.grey[100]!,
                                            child: Container(
                                              height: 50.r,
                                              width: 50.r,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          );
                                        },
                                        errorBuilder: (
                                          context,
                                          error,
                                          stackTrace,
                                        ) {
                                          return SvgPicture.asset(
                                            AppAssets.icProfile,
                                            height: 50.r,
                                            width: 50.r,
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              : CircleAvatar(
                                radius: 25.r,
                                backgroundColor: AppColors.grey9B9B9B,
                                child: SvgPicture.asset(
                                  AppAssets.icProfile,
                                  height: 25,
                                  width: 25,
                                ),
                              ),
                          SizedBox(width: 10.w),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 180.w,
                                child: Text(
                                  controller.userFullName.isEmpty
                                      ? user.tr
                                      : controller.userFullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyle.medium20(
                                    color:
                                        isDarkMode()
                                            ? AppColors.whiteColor
                                            : AppColors.black0D0C0C,
                                  ),
                                ),
                              ),
                              controller.userEmailId.isEmpty
                                  ? const SizedBox.shrink()
                                  : SizedBox(
                                    width: 180.w,
                                    child: Text(
                                      controller.userEmailId,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 2,
                                      style: AppTextStyle.medium16(
                                        color: AppColors.grey9B9B9B,
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          scaffoldKey.currentState!.closeDrawer();
                          Future.delayed(200.milliseconds, () {
                            Get.to(
                              () => EditProfile(
                                userImage: controller.userProfileImage,
                                userName: controller.userFullName,
                                userBirthday:
                                    controller.userProfile?.dateOfBirth ??
                                    DateTime.now(),
                              ),
                              transition: Transition.rightToLeftWithFade,
                            );
                          });
                        },
                        child: SvgPicture.asset(AppAssets.icEdit),
                      ),
                    ],
                  ),
            ),
            SizedBox(height: Platform.isIOS ? 40.h : 25.h),
          ],
        ),
      ),
    );
  }

  AlertDialog showLogOutDialog({required VoidCallback onLogoutTap}) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
      backgroundColor:
          isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            logoutText.tr,
            style: AppTextStyle.bold24(
              color:
                  isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
            ),
          ),
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyF6F6F6,
              ),
              padding: EdgeInsets.all(8.r),
              child: SvgPicture.asset(
                AppAssets.icClose,
                colorFilter: ColorFilter.mode(
                  isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
                  BlendMode.srcIn,
                ),
                height: 12,
                width: 12,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        logOutWarning.tr,
        style: AppTextStyle.medium20(
          color: isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: CommonButton(
                buttonColor:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEFEFEF,
                onPressed: () {
                  Get.back();
                },
                child: Text(
                  cancel.tr,
                  style: AppTextStyle.medium20(
                    color:
                        isDarkMode()
                            ? AppColors.whiteColor
                            : AppColors.black0D0C0C,
                  ),
                ),
              ),
            ),
            SizedBox(width: 15.w),
            Expanded(
              child: CommonButton(
                buttonColor: AppColors.primaryPurple,
                onPressed: onLogoutTap,
                child: Text(
                  logout.tr,
                  style: AppTextStyle.medium20(color: AppColors.whiteColor),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  GestureDetector drawerTile({
    required String icon,
    required String title,
    Key? key,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        child: Row(
          key: key,
          children: [
            SvgPicture.asset(
              icon,
              colorFilter: ColorFilter.mode(
                isDarkMode() ? AppColors.whiteColor : AppColors.primaryPurple,
                BlendMode.srcIn,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.medium20(
                  color:
                      isDarkMode()
                          ? AppColors.grey9B9B9B
                          : AppColors.black0D0C0C,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  AlertDialog exitSheet() {
    return AlertDialog(
      contentPadding: EdgeInsets.zero,
      insetPadding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      backgroundColor:
          isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      content: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 5.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    exitText.tr,
                    style: AppTextStyle.semiBold24(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            isDarkMode()
                                ? AppColors.grey2A2A2A
                                : AppColors.greyF6F6F6,
                      ),
                      padding: EdgeInsets.all(8.r),
                      child: SvgPicture.asset(
                        AppAssets.icClose,
                        colorFilter: ColorFilter.mode(
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                          BlendMode.srcIn,
                        ),
                        height: 12,
                        width: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 15.h),
            Text(
              doYouReally.tr,
              style: AppTextStyle.semiBold22(
                color:
                    isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
              ),
            ),
            // SizedBox(height: 5.h),
            // Text(exitWarning.tr, style: AppTextStyle.regular18()),
            SizedBox(height: 15.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                CommonButton(
                  buttonWidth: Get.width / 2.5,
                  buttonHeight: 55.h,
                  buttonColor: AppColors.primaryPurple,
                  onPressed: () async {
                    Get.back();
                    await SystemNavigator.pop();
                    Future.delayed(Duration(milliseconds: 300), () {
                      exit(0);
                    });
                  },
                  child: Text(
                    yes.tr,
                    style: AppTextStyle.medium20(color: AppColors.whiteColor),
                  ),
                ),
                SizedBox(width: 15.w),
                CommonButton(
                  buttonWidth: Get.width / 2.5,
                  buttonHeight: 55.h,
                  buttonColor: AppColors.greyCBCBCF,
                  onPressed: () {
                    Get.back();
                  },
                  child: Text(
                    no.tr,
                    style: AppTextStyle.medium20(color: AppColors.blackColor),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Dialog scanCardDialog(controller) {
    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      backgroundColor:
          isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Scan Card",
              style: AppTextStyle.semiBold24(
                color:
                    isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              "Choose how you want to scan your card",
              textAlign: TextAlign.center,
              style: AppTextStyle.medium18(
                color:
                    isDarkMode() ? AppColors.grey9B9B9B : AppColors.grey9B9B9B,
              ),
            ),
            SizedBox(height: 25.h),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      Get.back();
                      final pref = PrefManager();
                      bool hasSeen = await pref.getBoolData(
                        key: hasSeenScanGuide,
                      );
                      if (hasSeen == true) {
                        // Direct scan logic
                        // If subscription flow is disabled, skip access check
                        if (isPremium) {
                          final hasAccess = await hasFreeAccess();
                          if (!hasAccess) {
                            showModalBottomSheet(
                              isScrollControlled: true,
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (context) {
                                return DraggableScrollableSheet(
                                  initialChildSize: 0.85,
                                  // Start at 60% of screen height
                                  minChildSize: 0.3,
                                  // Minimum 30% of screen height
                                  maxChildSize: 0.9,
                                  // Maximum 90% of screen height
                                  expand: false,
                                  builder: (context, scrollController) {
                                    return Container(
                                      decoration: BoxDecoration(
                                        color:
                                            isDarkMode()
                                                ? AppColors.black1E1E1E
                                                : AppColors.whiteColor,
                                        borderRadius: BorderRadius.only(
                                          topRight: Radius.circular(20.r),
                                          topLeft: Radius.circular(20.r),
                                        ),
                                      ),
                                      child: PaywallScreen(),
                                    );
                                  },
                                );
                              },
                            );
                            return;
                          }
                        }
                        Get.find<HomeController>().getImageFromCamera(true);
                      } else {
                        // Show guide first time
                        Get.to(
                          () => CardScanningGuidePage(
                            showVideoOnFirstVisit: true,
                            guidVideoUrl: controller.guideVideoUrl,
                            onStart: () async {
                              await pref.setBoolData(
                                key: hasSeenScanGuide,
                                value: true,
                              );
                              // If subscription flow is disabled, skip access check
                              if (isPremium) {
                                final hasAccess = await hasFreeAccess();
                                if (!hasAccess) {
                                  showModalBottomSheet(
                                    isScrollControlled: true,
                                    context: context,
                                    backgroundColor: Colors.transparent,
                                    builder: (context) {
                                      return DraggableScrollableSheet(
                                        initialChildSize: 0.85,
                                        // Start at 60% of screen height
                                        minChildSize: 0.3,
                                        // Minimum 30% of screen height
                                        maxChildSize: 0.9,
                                        // Maximum 90% of screen height
                                        expand: false,
                                        builder: (context, scrollController) {
                                          return Container(
                                            decoration: BoxDecoration(
                                              color:
                                                  isDarkMode()
                                                      ? AppColors.black1E1E1E
                                                      : AppColors.whiteColor,
                                              borderRadius: BorderRadius.only(
                                                topRight: Radius.circular(20.r),
                                                topLeft: Radius.circular(20.r),
                                              ),
                                            ),
                                            child: PaywallScreen(),
                                          );
                                        },
                                      );
                                    },
                                  );
                                  return;
                                }
                              }
                              Get.find<HomeController>().getImageFromCamera(
                                true,
                              );
                            },
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 15.h),
                      decoration: BoxDecoration(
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
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Column(
                        children: [
                          SvgPicture.asset(
                            AppAssets.icCamera,
                            colorFilter: ColorFilter.mode(
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.black0D0C0C,
                              BlendMode.srcIn,
                            ),
                            height: 30.h,
                            width: 30.w,
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            "Auto Scan",
                            style: AppTextStyle.medium18(
                              color:
                                  isDarkMode()
                                      ? AppColors.whiteColor
                                      : AppColors.black0D0C0C,
                            ),
                          ),
                          SizedBox(height: 5.h),
                          Text(
                            "Use camera to scan",
                            style: AppTextStyle.medium14(
                              color:
                                  isDarkMode()
                                      ? AppColors.grey9B9B9B
                                      : AppColors.grey9B9B9B,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 15.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      Get.back();
                      Future.delayed(200.milliseconds, () async {
                        await manualGradeController.scanPhoto(isFront: true);
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 15.h),
                      decoration: BoxDecoration(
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
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Column(
                        children: [
                          SvgPicture.asset(
                            AppAssets.icGallery,
                            colorFilter: ColorFilter.mode(
                              isDarkMode()
                                  ? AppColors.whiteColor
                                  : AppColors.black0D0C0C,
                              BlendMode.srcIn,
                            ),
                            height: 30.h,
                            width: 30.w,
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            "Manual Scan",
                            style: AppTextStyle.medium18(
                              color:
                                  isDarkMode()
                                      ? AppColors.whiteColor
                                      : AppColors.black0D0C0C,
                            ),
                          ),
                          SizedBox(height: 5.h),
                          Text(
                            "Upload from gallery",
                            style: AppTextStyle.medium14(
                              color:
                                  isDarkMode()
                                      ? AppColors.grey9B9B9B
                                      : AppColors.grey9B9B9B,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),
            GestureDetector(
              onTap: () => Get.back(),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                child: Text(
                  "Cancel",
                  style: AppTextStyle.medium18(
                    color:
                        isDarkMode()
                            ? AppColors.grey9B9B9B
                            : AppColors.grey9B9B9B,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
