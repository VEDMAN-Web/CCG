import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:card_centering/apptheme/app_assets.dart';
import 'package:card_centering/apptheme/app_colors.dart';
import 'package:card_centering/apptheme/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

class ImagePreviewScreen extends StatelessWidget {
  final String imagePath;
  final String type;

  const ImagePreviewScreen({super.key, required this.imagePath, required this.type});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        title: Text('Preview', style: TextStyle(color: isDarkMode() ? AppColors.whiteColor : AppColors.black)),
        leading: GestureDetector(
          onTap: () {
            Get.back();
          },
          child: Container(
            margin: EdgeInsets.only(top: 10, left: 10),
            height: 45.h,
            width: 45.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteFAFAFA,
              border: Border.all(color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  isDarkMode() ? AppAssets.icArrowBackDark : AppAssets.icArrowBack,
                  width: 18,
                  height: 18,
                ),
              ],
            ),
          ),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          minScale: 1,
          maxScale: 4,
          child: Container(
            height: Get.height,
            width: Get.width,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              image: DecorationImage(
                image: type == 'file' ? FileImage(File(imagePath)) : CachedNetworkImageProvider(imagePath),
                fit: BoxFit.contain,
              ),
            ),
            clipBehavior: Clip.antiAlias,
          ),
        ),
      ),
    );
  }
}
