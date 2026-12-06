import 'dart:io';

import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/apptheme/app_textstyle.dart';
import 'package:card_centering/controllers/dashboardcontrollers/setting_controller.dart';
import 'package:card_centering/widgets/common_appbar.dart';
import 'package:card_centering/widgets/common_textfield.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../apptheme/app_assets.dart';
import '../../../../../apptheme/app_colors.dart';
import '../../../../../apptheme/app_constants.dart';
import '../../../../../widgets/common_button.dart';

class CreateSupportScreen extends StatefulWidget {
  const CreateSupportScreen({super.key});

  @override
  State<CreateSupportScreen> createState() => _CreateSupportScreenState();
}

class _CreateSupportScreenState extends State<CreateSupportScreen> {
  final SettingController _controller = Get.find<SettingController>();
  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _emailController;
  late final TextEditingController _subjectController;
  late final TextEditingController _descriptionController;

  String? _attachmentPath;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
      text: _controller.userEmailId,
    );
    _subjectController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment(ImageSource source) async {
    final pickedImage = await _imagePicker.pickImage(source: source);
    if (pickedImage == null || !mounted) return;

    setState(() {
      _attachmentPath = pickedImage.path;
    });
  }

  Future<void> _showImageSourceSheet() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor:
          isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
            child: Row(
              children: [
                Expanded(
                  child: _ImageSourceTile(
                    icon: AppAssets.icCamera,
                    label: takeAPhoto.tr,
                    onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
                  ),
                ),
                SizedBox(width: 20.w),
                Expanded(
                  child: _ImageSourceTile(
                    icon: AppAssets.icGallery,
                    label: selectPhoto.tr,
                    onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null || !mounted) return;
    await _pickAttachment(source);
  }

  Future<void> _handleSendRequest() async {
    FocusScope.of(context).unfocus();
    final success = await _controller.submitSupportRequest(
      email: _emailController.text.trim(),
      subject: _subjectController.text.trim(),
      description: _descriptionController.text.trim(),
      attachmentPath: _attachmentPath,
    );
    if (!mounted || !success) return;

    // Pop this screen first, then let the list screen refresh after the route
    // is fully removed — avoids GlobalKey conflicts during transition.
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final hasAttachment =
        _attachmentPath != null && _attachmentPath!.isNotEmpty;

    return PopScope(
      canPop: true,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          appBar: commonAppbar(title: getSupport.tr),
          bottomNavigationBar: Obx(
            () => Padding(
              padding: EdgeInsets.all(20.sp),
              child:
                  _controller.isCreateSupportLoading.value
                      ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: AppColors.primaryPurple,
                          ),
                        ],
                      )
                      : CommonButton(
                        onPressed: _handleSendRequest,
                        child: Text(
                          sendRequest.tr,
                          style: AppTextStyle.medium20(
                            color: AppColors.whiteColor,
                          ),
                        ),
                      ),
            ),
          ),
          body: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 15.h),
                  Text(
                    email.tr,
                    style: AppTextStyle.semiBold16(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  commonTextfield(
                    hintText: enterMail.tr,
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    subject.tr,
                    style: AppTextStyle.semiBold16(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  commonTextfield(
                    hintText: enterSubject.tr,
                    controller: _subjectController,
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    description.tr,
                    style: AppTextStyle.semiBold16(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  commonTextfield(
                    hintText: enterDesc.tr,
                    controller: _descriptionController,
                    maxLines: 5,
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    attachImage.tr,
                    style: AppTextStyle.semiBold16(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  GestureDetector(
                    onTap: _showImageSourceSheet,
                    child: Container(
                      padding: EdgeInsets.only(left: 20.sp, right: 5.sp),
                      height: 55.h,
                      width: Get.width,
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color:
                            isDarkMode()
                                ? AppColors.black1E1E1E
                                : AppColors.whiteColor,
                        border: Border.all(
                          width: 1,
                          color:
                              isDarkMode()
                                  ? AppColors.grey2A2A2A
                                  : const Color(0xffD8DDE3),
                        ),
                        borderRadius: BorderRadius.all(
                          Radius.circular(10.r),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.attachment_rounded,
                            color:
                                isDarkMode()
                                    ? AppColors.whiteColor
                                    : AppColors.black0D0C0C,
                          ),
                          SizedBox(width: 10.w),
                          if (!hasAttachment)
                            Text(
                              attachDoc.tr,
                              style: AppTextStyle.medium16(
                                color: AppColors.grey9B9B9B,
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.all(3),
                              child: SizedBox(
                                width: 80,
                                height: 49,
                                child: Image.file(
                                  File(_attachmentPath!),
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                ),
                              ),
                            ),
                          if (hasAttachment)
                            Padding(
                              padding: EdgeInsets.only(left: 10.w),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    _attachmentPath = null;
                                  });
                                },
                                child: Icon(
                                  Icons.cancel,
                                  color:
                                      isDarkMode()
                                          ? AppColors.whiteColor
                                          : AppColors.black0D0C0C,
                                  size: 20.sp,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageSourceTile extends StatelessWidget {
  const _ImageSourceTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.transparent,
          border: Border.all(
            color:
                isDarkMode() ? AppColors.grey2A2A2A : AppColors.borderColor,
          ),
          borderRadius: BorderRadius.circular(12.r),
        ),
        padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 15.w),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(icon),
              SizedBox(height: 10.h),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppTextStyle.medium20(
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
    );
  }
}
