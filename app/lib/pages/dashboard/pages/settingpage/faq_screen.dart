import 'package:card_centering/apptheme/app_colors.dart';
import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/widgets/common_appbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/utils.dart';
import '../../../../apptheme/app_constants.dart';
import '../../../../apptheme/app_textstyle.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: commonAppbar(title: faq.tr),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 0.h),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              faqWidget(
                question: whatIsCenterGrade.tr,
                answer: whatIsCenterGradeAnswer.tr,
              ),
              SizedBox(height: 10.h),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),
              SizedBox(height: 10.h),
              faqWidget(
                question: howAccurateIsCenterGrade.tr,
                answer: howAccurateIsCenterGradeAnswer.tr,
              ),
              SizedBox(height: 10.h),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),
              SizedBox(height: 10.h),
              faqWidget(
                question: whatTypesOfCards.tr,
                answer: whatTypesOfCardsAnswer.tr,
              ),
              SizedBox(height: 10.h),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),
              SizedBox(height: 10.h),
              faqWidget(
                question: whatGradingStandards.tr,
                answer: whatGradingStandardsAnswer.tr,
              ),
              SizedBox(height: 10.h),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),
              SizedBox(height: 10.h),
              faqWidget(
                question: isCenterGradeAffiliated.tr,
                answer: isCenterGradeAffiliatedAnswer.tr,
              ),
              SizedBox(height: 10.h),
              Divider(
                color:
                    isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
              ),
              SizedBox(height: 10.h),
              faqWidget(
                question: whoIsCenterGradeBuiltFor.tr,
                answer: whoIsCenterGradeBuiltForAnswer.tr,
              ),
              SizedBox(height: 20.h),
            ],
          ),
        ),
      ),
    );
  }

  Column faqWidget({required String question, required String answer}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question,
          style: AppTextStyle.semiBold20(
            color: isDarkMode() ? AppColors.whiteColor : AppColors.black0D0C0C,
          ),
        ),
        SizedBox(height: 8.h),
        Text(answer, style: AppTextStyle.medium16(color: AppColors.grey9B9B9B)),
      ],
    );
  }
}
