import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/widgets/common_appbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:marquee/marquee.dart';

import '../../../../apptheme/app_colors.dart';
import '../../../../apptheme/app_constants.dart';
import '../../../../apptheme/app_textstyle.dart';

class DetailView extends StatelessWidget {
  final String grade;

  const DetailView({super.key, required this.grade});

  @override
  Widget build(BuildContext context) {
    List<String> psaList =
        [
          "GEM-MT",
          "MINT",
          "NM-MT",
          "NM",
          "EX-MT",
          "EX",
          "VG-EX",
          "VG",
          "GOOD",
          "FR",
          "PR",
        ].reversed.toList();

    List<String> psaCountList =
        [
          "PSA 10.0",
          "PSA 9.0",
          "PSA 8.0",
          "PSA 7.0",
          "PSA 6.0",
          "PSA 5.0",
          "PSA 4.0",
          "PSA 3.0",
          "PSA 2.0",
          "PSA 1.5",
          "PSA 1.0",
        ].reversed.toList();

    List<String> beckettList =
        [
          "Pristine",
          "Gem Mint",
          "Mint",
          "Near Mint/Mint",
          "Near Mint",
          "Excellent Mint",
          "Excellent",
          "Very Good/Excellent",
          "Very Good",
          "Good",
          "Poor",
        ].reversed.toList();

    List<String> beckettCountList =
        [
          "BGS 10.0",
          "BGS 9.5",
          "BGS 9.0",
          "BGS 8.0",
          "BGS 7.0",
          "BGS 6.0",
          "BGS 5.0",
          "BGS 4.0",
          "BGS 3.0",
          "BGS 2.0",
          "BGS 1.0",
        ].reversed.toList();

    List<String> cgcList =
        [
          "Pristine",
          "Gem Mint",
          "Mint+",
          "Mint",
          "NM/Mint",
          "NM/Mint",
          "Near Mint",
          "Near Mint",
          "Ex/NM",
          "Ex/NM",
          "Excellent",
          "Excellent",
          "VG/Ex",
          "VG/Ex",
          "Very Good",
          "Very Good",
          "Good",
          "Good",
          "Poor",
          "Poor",
        ].reversed.toList();

    List<String> cgcCountList =
        [
          "CGC 10.0",
          "CGC 10.0",
          "CGC 9.5",
          "CGC 9.0",
          "CGC 8.5",
          "CGC 8.0",
          "CGC 7.5",
          "CGC 7.0",
          "CGC 6.5",
          "CGC 6.0",
          "CGC 5.5",
          "CGC 5.0",
          "CGC 4.5",
          "CGC 4.0",
          "CGC 3.5",
          "CGC 3.0",
          "CGC 2.5",
          "CGC 2.0",
          "CGC 1.5",
          "CGC 1.0",
        ].reversed.toList();

    List<String> sgcList =
        [
          "Pristine",
          "GEM",
          "MINT+",
          "MINT",
          "NM/MT+",
          "NM/MT",
          "NM+",
          "NRMT",
          "EX/NM+",
          "Ex/NM",
          "EX+",
          "EX",
          "VG/EX+",
          "VG/EX",
          "VG+",
          "VG",
          "GOOD+",
          "GOOD",
          "FAIR",
          "POOR",
        ].reversed.toList();

    List<String> sgcCountList =
        [
          "SGC 10.0",
          "SGC 10.0",
          "SGC 9.5",
          "SGC 9.0",
          "SGC 8.5",
          "SGC 8.0",
          "SGC 7.5",
          "SGC 7.0",
          "SGC 6.5",
          "SGC 6.0",
          "SGC 5.5",
          "SGC 5.0",
          "SGC 4.5",
          "SGC 4.0",
          "SGC 3.5",
          "SGC 3.0",
          "SGC 2.5",
          "SGC 2.0",
          "SGC 1.5",
          "SGC 1.0",
        ].reversed.toList();

    List<String> tagList =
        [
          "TAG PRISTINE",
          "GEM MINT",
          "MINT",
          "NEAR MINT - MINT+",
          "NEAR MINT - MINT",
          "NEAR MINT+",
          "NEAR MINT",
          "EXCELLENT - MINT+",
          "EXCELLENT - MINT",
          "EXCELLENT+",
          "EXCELLENT",
          "VERY GOOD - EXCELLENT+",
          "VERY GOOD - EXCELLENT",
          "VERY GOOD+",
          "VERY GOOD",
          "GOOD+",
          "GOOD",
          "FAIR",
          "POOR",
        ].reversed.toList();

    List<String> tagCountList =
        [
          "TAG 10.0",
          "TAG 10.0",
          "TAG 9.0",
          "TAG 8.5",
          "TAG 8.0",
          "TAG 7.5",
          "TAG 7.0",
          "TAG 6.5",
          "TAG 6.0",
          "TAG 5.5",
          "TAG 5.0",
          "TAG 4.5",
          "TAG 4.0",
          "TAG 3.5",
          "TAG 3.0",
          "TAG 2.5",
          "TAG 2.0",
          "TAG 1.5",
          "TAG 1.0",
        ].reversed.toList();

    List<Map<String, String>> psaGradeList =
        [
          {'front': "55/45", 'back': "75/25"},
          {'front': "60/40", 'back': "90/10"},
          {'front': "65/35", 'back': "90/10"},
          {'front': "70/10", 'back': "90/10"},
          {'front': "80/20", 'back': "90/10"},
          {'front': "85/15", 'back': "90/10"},
          {'front': "85/15", 'back': "90/10"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "N/A", 'back': "N/A"},
        ].reversed.toList();

    List<Map<String, String>> beckettGradeList =
        [
          {'front': "50/50", 'back': "60/40"},
          {'front': "50/50, 55/45", 'back': "60/40"},
          {'front': "55/45", 'back': "70/30"},
          {'front': "60/40", 'back': "80/20"},
          {'front': "65/35", 'back': "90/10"},
          {'front': "70/30", 'back': "95/5"},
          {'front': "75/25", 'back': "95/5"},
          {'front': "80/20", 'back': "100/0"},
          {'front': "85/15", 'back': "100/0"},
          {'front': "90/10", 'back': "Offcut"},
          {'front': "Offcut", 'back': "Offcut"},
        ].reversed.toList();

    List<Map<String, String>> cgcGradeList =
        [
          {'front': "50/50", 'back': "50/50"},
          {'front': "55/45", 'back': "75/25"},
          {'front': "60/40", 'back': "90/10"},
          {'front': "60/40", 'back': "90/10"},
          {'front': "65/35", 'back': "90/10"},
          {'front': "65/35", 'back': "90/10"},
          {'front': "70/30", 'back': "90/10"},
          {'front': "70/30", 'back': "90/10"},
          {'front': "75/25", 'back': "90/10"},
          {'front': "75/25", 'back': "90/10"},
          {'front': "80/20", 'back': "90/10"},
          {'front': "80/20", 'back': "90/10"},
          {'front': "85/15", 'back': "90/10"},
          {'front': "85/15", 'back': "90/10"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "100/0", 'back': "100/0"},
          {'front': "100/0", 'back': "100/0"},
          {'front': "Miscut", 'back': "Miscut"},
          {'front': "Miscut", 'back': "Miscut"},
        ].reversed.toList();

    List<Map<String, String>> sgcGradeList =
        [
          {'front': "50/50", 'back': "50/50"},
          {'front': "55/45", 'back': "55/45"},
          {'front': "55/45", 'back': "55/45"},
          {'front': "60/40", 'back': "60/40"},
          {'front': "65/35", 'back': "65/35"},
          {'front': "65/35", 'back': "65/35"},
          {'front': "70/30", 'back': "70/30"},
          {'front': "70/30", 'back': "70/30"},
          {'front': "75/25", 'back': "75/25"},
          {'front': "75/25", 'back': "75/25"},
          {'front': "80/20", 'back': "80/20"},
          {'front': "80/20", 'back': "80/20"},
          {'front': "85/15", 'back': "85/15"},
          {'front': "85/15", 'back': "85/15"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "90/10", 'back': "90/10"},
          {'front': "Miscut", 'back': "Miscut"},
        ].reversed.toList();

    List<Map<String, String>> tagGradeList =
        [
          {'front': "51/49", 'back': "52/48"},
          {'front': "55/45", 'back': "65/35"},
          {'front': "60/40", 'back': "75/25"},
          {'front': "62.5/37.5", 'back': "85/15"},
          {'front': "65/35", 'back': "95/5"},
          {'front': "67.5/32.5", 'back': "100/0"},
          {'front': "70/30", 'back': "100/0"},
          {'front': "72.5/27.5", 'back': "100/0"},
          {'front': "75/25", 'back': "100/0"},
          {'front': "77.5/22.5", 'back': "100/0"},
          {'front': "80/20", 'back': "100/0"},
          {'front': "82.5/17.5", 'back': "100/0"},
          {'front': "85/15", 'back': "100/0"},
          {'front': "87.5/12.5", 'back': "100/0"},
          {'front': "90/10", 'back': "100/0"},
          {'front': "92.5/7.5", 'back': "100/0"},
          {'front': "95/5", 'back': "100/0"},
          {'front': "98.33/1.67", 'back': "100/0"},
          {'front': "N/A", 'back': "100/0"},
        ].reversed.toList();

    return Scaffold(
      appBar: commonAppbar(title: "$grade ${gradingScale.tr}"),
      body: Padding(
        padding: EdgeInsets.only(bottom: 20.h),
        child: ListView.separated(
          itemCount:
              grade == psa.tr
                  ? psaGradeList.length
                  : grade == beckett.tr
                  ? beckettGradeList.length
                  : grade == cgc.tr
                  ? cgcGradeList.length
                  : grade == sgc.tr
                  ? sgcGradeList.length
                  : tagGradeList.length,
          reverse: true,
          separatorBuilder:
              (context, index) =>
                  isDarkMode() ? SizedBox(height: 10.h) : SizedBox.shrink(),
          itemBuilder: (context, index) {
            return Container(
              margin: EdgeInsets.symmetric(horizontal: 20.w),
              padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 12.h),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(isDarkMode() ? 10.r : 0),
                border:
                    isDarkMode()
                        ? Border()
                        : Border(
                          bottom: BorderSide(color: AppColors.greyEBEBEB),
                        ),
                color:
                    isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          grade == psa.tr
                              ? psaCountList[index]
                              : grade == beckett.tr
                              ? beckettCountList[index]
                              : grade == cgc.tr
                              ? cgcCountList[index]
                              : grade == sgc.tr
                              ? sgcCountList[index]
                              : tagCountList[index],
                          style: AppTextStyle.medium20(
                            color:
                                isDarkMode()
                                    ? AppColors.whiteColor
                                    : AppColors.black0D0C0C,
                          ).copyWith(height: 1),
                        ),
                        SizedBox(height: 5.h),
                        Text(
                          grade == psa.tr
                              ? psaList[index]
                              : grade == beckett.tr
                              ? beckettList[index]
                              : grade == cgc.tr
                              ? cgcList[index]
                              : grade == sgc.tr
                              ? sgcList[index]
                              : tagList[index],
                          style: AppTextStyle.medium17(
                            color: AppColors.grey9B9B9B,
                          ).copyWith(height: 1),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    flex: 3,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        GradingTag(
                          label: 'Front:',
                          grade: SizedBox(
                            height: 28.h,
                            child: Marquee(
                              blankSpace: 20.0,
                              startPadding: 0.0,
                              pauseAfterRound: Duration(seconds: 1),
                              velocity: 8,
                              text:
                                  grade == psa.tr
                                      ? psaGradeList[index]['front'].toString()
                                      : grade == beckett.tr
                                      ? beckettGradeList[index]['front']
                                          .toString()
                                      : grade == cgc.tr
                                      ? cgcGradeList[index]['front'].toString()
                                      : grade == sgc.tr
                                      ? sgcGradeList[index]['front'].toString()
                                      : tagGradeList[index]['front'].toString(),
                              style: AppTextStyle.medium20(
                                color:
                                    isDarkMode()
                                        ? AppColors.whiteColor
                                        : AppColors.black0D0C0C,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        BackGradingTag(
                          label: 'Back:',
                          grade: SizedBox(
                            height: 28.h,
                            child: Marquee(
                              velocity: 8,
                              blankSpace: 20.0,
                              startPadding: 0.0,
                              pauseAfterRound: Duration(seconds: 1),
                              text:
                                  grade == psa.tr
                                      ? psaGradeList[index]['back'].toString()
                                      : grade == beckett.tr
                                      ? beckettGradeList[index]['back']
                                          .toString()
                                      : grade == cgc.tr
                                      ? cgcGradeList[index]['back'].toString()
                                      : grade == sgc.tr
                                      ? sgcGradeList[index]['back'].toString()
                                      : tagGradeList[index]['back'].toString(),
                              style: AppTextStyle.medium20(
                                color:
                                    isDarkMode()
                                        ? AppColors.whiteColor
                                        : AppColors.black0D0C0C,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class GradingTag extends StatelessWidget {
  final String label;
  final Widget grade;

  const GradingTag({super.key, required this.label, required this.grade});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        width: Get.width * 0.3,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyF5F5F5,
          // color: Colors.red,
          borderRadius: BorderRadius.circular(7.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.medium17(color: AppColors.grey9B9B9B),
              ),
            ),
            Expanded(child: grade),
          ],
        ),
      ),
    );
  }
}

class BackGradingTag extends StatelessWidget {
  final String label;
  final Widget grade;

  const BackGradingTag({super.key, required this.label, required this.grade});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        width: Get.width * 0.3,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyF5F5F5,
          // color: Colors.red,
          borderRadius: BorderRadius.circular(7.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.medium17(color: AppColors.grey9B9B9B),
              ),
            ),
            Expanded(child: grade),
          ],
        ),
      ),
    );
  }
}
