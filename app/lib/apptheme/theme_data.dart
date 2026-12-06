import 'package:flutter/material.dart';
import 'app_colors.dart';

final ThemeData darkTheme = ThemeData(
  pageTransitionsTheme: PageTransitionsTheme(
    builders: Map<TargetPlatform, PageTransitionsBuilder>.fromIterable(
      TargetPlatform.values,
      value: (_) => const FadeForwardsPageTransitionsBuilder(),
    ),
  ),
  fontFamily: "IBMPlexSans",
  brightness: Brightness.dark,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.primaryColor,
    primary: AppColors.primaryColor,
    surface: AppColors.black1E1E1E,
    brightness: Brightness.dark,
  ),
  hoverColor: AppColors.transparent,
  splashColor: AppColors.transparent,
  highlightColor: AppColors.transparent,
  focusColor: AppColors.transparent,
  scaffoldBackgroundColor: AppColors.black121212,
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.black121212,
    scrolledUnderElevation: 0.0,
  ),
  textSelectionTheme: const TextSelectionThemeData(
    selectionHandleColor: AppColors.black121212,
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: AppColors.primaryPurple,
  ),
  dialogTheme: const DialogThemeData(backgroundColor: AppColors.black121212),
);

final ThemeData lightTheme = ThemeData(
  pageTransitionsTheme: PageTransitionsTheme(
    builders: Map<TargetPlatform, PageTransitionsBuilder>.fromIterable(
      TargetPlatform.values,
      value: (_) => const FadeForwardsPageTransitionsBuilder(),
    ),
  ),
  fontFamily: "IBMPlexSans",
  brightness: Brightness.light,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.primaryColor,
    primary: AppColors.primaryColor,
    surface: AppColors.whiteColor,
    brightness: Brightness.light,
  ),
  hoverColor: AppColors.transparent,
  splashColor: AppColors.transparent,
  highlightColor: AppColors.transparent,
  focusColor: AppColors.transparent,
  scaffoldBackgroundColor: AppColors.canvas,
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.whiteColor,
    scrolledUnderElevation: 0.0,
  ),
  textSelectionTheme: const TextSelectionThemeData(
    selectionHandleColor: AppColors.black121212,
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: AppColors.primaryColor,
  ),
  dialogTheme: const DialogThemeData(backgroundColor: AppColors.whiteColor),
  tabBarTheme: TabBarThemeData(
    overlayColor: WidgetStatePropertyAll(AppColors.transparent),
    labelPadding: EdgeInsets.all(10),
  ),
);
