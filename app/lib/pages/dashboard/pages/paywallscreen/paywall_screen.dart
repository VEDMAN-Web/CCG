import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/apptheme/app_textstyle.dart';
import 'package:card_centering/inapppurchase/revenue_cat_purchase_service.dart';
import 'package:card_centering/widgets/common_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../apptheme/app_assets.dart';
import '../../../../apptheme/app_colors.dart';
import '../../../../apptheme/app_constants.dart';
import '../../../../controllers/iapcontroller/iap_controller.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  late IapController iapController;

  @override
  void initState() {
    super.initState();
    iapController = Get.put(IapController());
    _initializeOfferings();
  }

  Future<void> _initializeOfferings() async {
    await RevenueCatService.getOfferings();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<IapController>(
      initState: (state) async {
        try {
          await RevenueCatService.getOfferings();
        } catch (e) {
          // Handle error gracefully
          debugPrint('Failed to load offerings: $e');
        }
      },
      builder: (iapController) {
        if (iapController.iapProductsList.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        return Container(
          decoration: BoxDecoration(
            color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(20.r),
              topLeft: Radius.circular(20.r),
            ),
          ),
          padding: EdgeInsets.only(
            left: 14.w,
            right: 14.w,
            top: 12.h,
            bottom: 12.h,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SvgPicture.asset(
                      AppAssets.imgPremium,
                      width: 45.h,
                      height: 45.h,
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
                                : AppColors.black,
                            BlendMode.srcIn,
                          ),
                          height: 12,
                          width: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20.h),
                Text(
                  gradeSmarter1.tr,
                  style: AppTextStyle.semiBold30(
                    color:
                        isDarkMode()
                            ? AppColors.whiteColor
                            : AppColors.black0D0C0C,
                  ).copyWith(height: 0.9),
                ),
                SizedBox(height: 10.h),
                Text(
                  noCreditCard.tr,
                  style: AppTextStyle.regular16(
                    color:
                        isDarkMode()
                            ? AppColors.grey9B9B9B
                            : AppColors.grey878787,
                  ),
                ),
                SizedBox(height: 22.h),
                Text(
                  "WHAT'S INCLUDED",
                  style: AppTextStyle.semiBold16(
                    color: AppColors.primaryPurple,
                  ),
                ),
                SizedBox(height: 10.h),
                _IncludedItem(
                  text: 'Unlimited Scans',
                  subText:
                      'Analyze every card in your collection without limits.',
                ),
                SizedBox(height: 8.h),
                _IncludedItem(
                  text: 'Build Your Collection Smarter',
                  subText:
                      "Identify the best-centered cards for grading, trades, or sales.",
                ),
                SizedBox(height: 8.h),
                _IncludedItem(
                  text: 'Save Time & Money',
                  subText:
                      "Stop guessing which cards are worth sending to PSA, BGS, TAG or CGC know before you grade.",
                ),
                SizedBox(height: 40.h),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  separatorBuilder: (context, index) => SizedBox(height: 10.h),
                  itemCount: iapController.iapProductsList.length,
                  itemBuilder: (context, index) {
                    if (index >= iapController.iapProductsList.length) {
                      return const SizedBox.shrink(); // Safety check
                    }
                    final iapData = iapController.iapProductsList[index];
                    // CCG: honest labels: per year for yearly plans, and a
                    // saving badge only when it can be worked out from real prices.
                    final isYearly = iapData.subscriptionPeriod == 'P1Y';
                    final monthly = iapController.iapProductsList.firstWhereOrNull(
                      (p) => p.subscriptionPeriod == 'P1M',
                    );
                    String badge = '';
                    if (isYearly && monthly != null && monthly.price > 0) {
                      final pct = (100 * (1 - iapData.price / (monthly.price * 12))).round();
                      if (pct > 0) badge = 'Save $pct%';
                    }
                    return _PlanCard(
                      // key: ValueKey(iapData.title), // Add key for better performance
                      title: iapData.title,
                      description: iapData.description,
                      priceString: iapData.priceString,
                      monthLabel: isYearly ? 'year' : month.tr,
                      isSelected:
                          iapController.selectedPlanName == iapData.title,
                      saveBadge: badge,
                      onTap:
                          () => iapController.onPlanSelect(planData: iapData),
                    );
                  },
                ),
                SizedBox(height: 50.h),
                Center(
                  child: Column(
                    children: [
                      CommonButton(
                        buttonWidth: Get.size.width,
                        onPressed: () async {
                          if (iapController.isPurchasing) {
                            return;
                          } else {
                            await RevenueCatService.purchaseMonthlyBasePlan();
                          }
                        },
                        child:
                            iapController.isPurchasing
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : Text(
                                  'Continue',
                                  style: AppTextStyle.medium20(
                                    color: AppColors.whiteColor,
                                  ),
                                ),
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        'Renew automatically unless canceled. Cancel anytime.',
                        style: AppTextStyle.regular12(
                          color:
                              isDarkMode()
                                  ? AppColors.grey9B9B9B
                                  : AppColors.grey878787,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 12.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                launchUrl(
                                  Uri.parse(
                                    'https://center-grade.blogspot.com/2025/05/privacy-policy.html',
                                  ),
                                );
                              },
                              child: Text(
                                privacyPolicy,
                                textAlign: TextAlign.left,
                                style: AppTextStyle.medium14(
                                  color:
                                      isDarkMode()
                                          ? AppColors.greyCCCCCC
                                          : AppColors.grey6D6D6D,
                                ).copyWith(
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap:
                                  () async =>
                                      await RevenueCatService.restorePurchase(),
                              child: Text(
                                'Restore Purchase',
                                textAlign: TextAlign.center,
                                style: AppTextStyle.medium14(
                                  color: AppColors.primaryPurple,
                                ).copyWith(
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                launchUrl(
                                  Uri.parse(
                                    'https://center-grade.blogspot.com/2025/05/privacy-policy.html',
                                  ),
                                );
                              },
                              child: Text(
                                termsOfUse,
                                textAlign: TextAlign.right,
                                style: AppTextStyle.medium14(
                                  color:
                                      isDarkMode()
                                          ? AppColors.greyCCCCCC
                                          : AppColors.grey6D6D6D,
                                ).copyWith(
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      // Removed extra bottom padding under the Start Free button
                      //   padding: EdgeInsets.symmetric(horizontal: 10.w),
                      //   child: Text(
                      //     threeScanFree.tr,
                      //     textAlign: TextAlign.center,
                      //     style: AppTextStyle.medium16(color: AppColors.grey9B9B9B),
                      //   ),
                      // ),
                      // SizedBox(height: 12.h),
                      // Text(
                      //   otherPlan.tr,
                      //   style: AppTextStyle.medium18(
                      //     color: AppColors.primaryPurple,
                      //   ).copyWith(decoration: TextDecoration.underline),
                      // ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DescriptionBlock extends StatelessWidget {
  const _DescriptionBlock({required this.description, required this.color});

  final String description;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final String desc = (description).trim();
    if (desc.isEmpty) {
      return const SizedBox.shrink();
    }

    List<String> items;
    if (desc.contains('\n')) {
      items = desc.split(RegExp(r'\r?\n'));
    } else if (desc.contains('•')) {
      items = desc.split('•');
    } else if (desc.contains(';')) {
      items = desc.split(';');
    } else if (desc.contains('|')) {
      items = desc.split('|');
    } else {
      // Single line fallback
      return Text(
        desc,
        maxLines: 3,
        softWrap: true,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyle.regular16(
          color: color,
        ).copyWith(fontSize: 14.sp, height: 1.25),
      );
    }

    final List<String> cleaned =
        items.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    if (cleaned.isEmpty) {
      return const SizedBox.shrink();
    }

    // Limit to 3 bullet lines for compactness
    final display = cleaned.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final line in display) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: EdgeInsets.only(top: 6.h),
                width: 5.r,
                height: 5.r,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  line,
                  softWrap: true,
                  style: AppTextStyle.regular16(
                    color: color,
                  ).copyWith(fontSize: 14.sp, height: 1.25),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
        ],
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.description,
    required this.priceString,
    required this.monthLabel,
    required this.isSelected,
    required this.onTap,
    this.saveBadge,
  });

  final String title;
  final String description;
  final String priceString;
  final String monthLabel;
  final bool isSelected;
  final VoidCallback onTap;
  final String? saveBadge;

  @override
  Widget build(BuildContext context) {
    final bool dark = isDarkMode();
    final Color borderColor =
        isSelected
            ? AppColors.primaryPurple
            : dark
            ? AppColors.grey2A2A2A
            : AppColors.greyF6F6F6;

    final Color textPrimary =
        dark ? AppColors.whiteColor : AppColors.black0D0C0C;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: dark ? AppColors.black1E1E1E : AppColors.whiteColor,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(width: 2, color: borderColor),
              boxShadow:
                  dark
                      ? isSelected
                          ? [
                            BoxShadow(
                              color: AppColors.primaryPurple.withValues(
                                alpha: 0.25,
                              ),
                              blurRadius: 18,
                              spreadRadius: 0,
                              offset: const Offset(0, 8),
                            ),
                          ]
                          : [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: dark ? 0.18 : 0.06,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                      : [],
              gradient:
                  isSelected
                      ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primaryPurple.withValues(alpha: 0.08),
                          Colors.transparent,
                        ],
                      )
                      : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _SelectDot(selected: isSelected),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.medium20(
                          color: textPrimary,
                        ).copyWith(fontSize: 16.sp, height: 1.2),
                      ),
                      SizedBox(height: 4.h),
                      _DescriptionBlock(
                        description: description,
                        color:
                            dark ? AppColors.grey9B9B9B : AppColors.grey878787,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10.w),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: "$priceString/",
                            style: AppTextStyle.semiBold20(
                              color: textPrimary,
                            ).copyWith(fontSize: 18.sp),
                          ),
                          TextSpan(
                            text: monthLabel,
                            style: AppTextStyle.medium20(
                              color: textPrimary,
                            ).copyWith(fontSize: 14.sp),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.end,
                    ),
                    if ((saveBadge ?? '').isNotEmpty) ...[
                      SizedBox(height: 6.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryPurple.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          saveBadge!,
                          style: AppTextStyle.medium20(
                            color: AppColors.primaryPurple,
                          ).copyWith(fontSize: 12.sp, height: 1.0),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (isSelected)
            Positioned(
              top: -12.h,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPurple,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    mostPopular,
                    style: AppTextStyle.semiBold20(
                      color: AppColors.whiteColor,
                    ).copyWith(fontSize: 12.sp, height: 1.0),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IncludedItem extends StatelessWidget {
  const _IncludedItem({required this.text, required this.subText});

  final String text;
  final String subText;

  @override
  Widget build(BuildContext context) {
    final bool dark = isDarkMode();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 24.r,
          height: 24.r,
          decoration: BoxDecoration(
            color: AppColors.primaryPurple,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(Icons.check, color: AppColors.whiteColor, size: 16.r),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                style: AppTextStyle.semiBold16(
                  color: dark ? AppColors.whiteColor : AppColors.black0D0C0C,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                subText,
                style: AppTextStyle.regular14(
                  color: dark ? AppColors.grey9B9B9B : AppColors.grey878787,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectDot extends StatelessWidget {
  const _SelectDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final bool dark = isDarkMode();
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 22.r,
      height: 22.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color:
              selected
                  ? AppColors.primaryPurple
                  : (dark ? AppColors.grey2A2A2A : AppColors.greyF6F6F6),
          width: 2,
        ),
        color:
            selected
                ? AppColors.primaryPurple.withValues(alpha: 0.15)
                : (dark ? AppColors.black1E1E1E : Colors.white),
      ),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: selected ? 10.r : 0,
          height: selected ? 10.r : 0,
          decoration: BoxDecoration(
            color: AppColors.primaryPurple,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
