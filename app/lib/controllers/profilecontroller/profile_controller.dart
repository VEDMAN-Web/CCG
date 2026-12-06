import 'dart:io';

import 'package:card_centering/apiservice/api_service.dart';
import 'package:card_centering/apptheme/app_extension.dart';
import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/prefmanage/pref_manage.dart';
import 'package:card_centering/model/profilemodel/profile_model.dart';
import 'package:card_centering/model/response_model.dart';
import 'package:card_centering/widgets/common_widgets.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../pages/dashboard/dashboard_screen.dart';

class ProfileController extends GetxController {
  final nameController = TextEditingController();
  final dayController = TextEditingController();
  final monthController = TextEditingController();
  final yearController = TextEditingController();

  File? profileImage;
  bool shouldRemoveProfileImage = false;
  bool shouldRemoveNetworkImage = false;

  String userProfileImage = '';
  String userEmailId = '';
  String userFullName = '';

  RxBool isButtonDisabled = false.obs;
  RxBool isShowLoader = false.obs;
  UserProfile? userProfile;

  Future<void> pickUserProfile({
    required ImageSource source,
    bool? isSetting,
  }) async {
    final pickedImage = await ImagePicker().pickImage(source: source);
    if (pickedImage == null) return;
    profileImage = File(pickedImage.path);
    shouldRemoveNetworkImage =
        false; // Reset network image removal flag when new image is picked
    if (isSetting == true) {
      await updateProfile(isEdit: true, isSetting: isSetting);
    }
    update();
  }

  void removeProfileImage({bool isCallAPI = false}) {
    profileImage = null;
    shouldRemoveProfileImage = true;
    shouldRemoveNetworkImage = true;
    if (isCallAPI) {
      updateProfile(isEdit: true, isSetting: true);
    }
    update();
  }

  void checkButtonStatus() {
    nameController.addListener(() {
      if (nameController.text.isEmpty) {
        isButtonDisabled.value = true;
      } else {
        isButtonDisabled.value = false;
      }
    });
    dayController.addListener(() {
      if (dayController.text.isEmpty) {
        isButtonDisabled.value = true;
      } else {
        isButtonDisabled.value = false;
      }
    });
    monthController.addListener(() {
      if (monthController.text.isEmpty) {
        isButtonDisabled.value = true;
      } else {
        isButtonDisabled.value = false;
      }
    });
    yearController.addListener(() {
      if (yearController.text.isEmpty) {
        isButtonDisabled.value = true;
      } else {
        isButtonDisabled.value = false;
      }
    });
  }

  Future<void> userSkipProfile() async {
    isShowLoader.value = true;

    // Handle profile image
    // - Send MultipartFile when user picks a new image
    // - Send empty string '' when user wants to remove image (both local and network)
    // - Send empty string '' to keep existing image unchanged
    dynamic profileImageData;
    if (shouldRemoveProfileImage || shouldRemoveNetworkImage) {
      profileImageData =
          ''; // Send empty string to remove the profile image from API
    } else if (profileImage != null) {
      profileImageData = await dio.MultipartFile.fromFile(profileImage!.path);
    } else {
      profileImageData = ''; // Keep existing image
    }

    try {
      ResponseModel response = await ApiService.userProfileApi(
        body: {
          "fullname": nameController.text,
          "profileImage": profileImageData,
          "dateOfBirth": DateTime(
            int.parse(yearController.text),
            int.parse(monthController.text),
            int.parse(dayController.text),
          ),
        },
      );

      debugPrint("Profile Image Data Type: ${profileImageData.runtimeType}");
      if (profileImageData is String) {
        debugPrint("Profile Image Data: '$profileImageData'");
      } else if (profileImageData is dio.MultipartFile) {
        debugPrint(
          "Profile Image Data: MultipartFile (${profileImageData.filename})",
        );
      } else {
        debugPrint("Profile Image Data: $profileImageData");
      }
      debugPrint("Profile Response == ${response.body}");
      if (response.status == true) {
        isShowLoader.value = false;
        showToast(message: response.message);

        Get.offAll(() => DashboardScreen());
      } else {
        isShowLoader.value = false;
        showToast(message: response.message);
      }
    } catch (error) {
      isShowLoader.value = false;
      debugPrint("Profile Catch Error == $error");
      showToast(message: someThingWentWrong.tr);
    }
  }

  //Profile API
  Future<void> updateProfile({required bool isEdit, bool? isSetting}) async {
    isShowLoader.value = true;

    // Handle profile image
    // - Send MultipartFile when user picks a new image
    // - Send empty string '' when user wants to remove image (both local and network)
    // - Send empty string '' to keep existing image unchanged
    dio.MultipartFile? profileImageData;
    if (shouldRemoveProfileImage || shouldRemoveNetworkImage) {
      profileImageData =
          null; // Send empty string to remove the profile image from API
    } else if (profileImage != null) {
      profileImageData = await dio.MultipartFile.fromFile(profileImage!.path);
    } else {
      profileImageData = null; // Keep existing image
    }
    DateTime? selectedDob;

    if (yearController.text.isNotEmpty &&
        monthController.text.isNotEmpty &&
        dayController.text.isNotEmpty) {
      selectedDob = DateTime(
        int.parse(yearController.text),
        int.parse(monthController.text),
        int.parse(dayController.text),
      );

      // Check future date
      if (selectedDob.isAfter(DateTime.now())) {
        isShowLoader.value = false;

        showToast(message: "Date of birth cannot be greater than today");

        return;
      }
    }
    final profileBody = {
      "fullname": nameController.text,
      "profileImage": profileImageData,
      if (yearController.text != "" &&
          monthController.text != "" &&
          dayController.text != "")
        "dateOfBirth": selectedDob?.toLocal(),
    };

    debugPrint("Profile Request == $profileBody");
    debugPrint("Profile Image Data Type: ${profileImageData.runtimeType}");
    if (profileImageData is String) {
      debugPrint("Profile Image Data: '$profileImageData'");
    } else if (profileImageData is dio.MultipartFile) {
      debugPrint(
        "Profile Image Data: MultipartFile (${profileImageData.filename})",
      );
    } else {
      debugPrint("Profile Image Data: $profileImageData");
    }
    try {
      ResponseModel response = await ApiService.userProfileApi(
        body:
            isSetting == true
                ? {"profileImage": profileImageData}
                : profileBody,
      );

      debugPrint("Profile Response == ${response.body}");
      if (response.status == true && response.body != null) {
        userProfile = UserProfile.fromJson(response.body);
        userFullName = userProfile?.fullname ?? '';
        userEmailId = userProfile?.email ?? '';
        userProfileImage = userProfile?.profileImage ?? '';
        shouldRemoveProfileImage =
            false; // Reset the flag after successful update
        shouldRemoveNetworkImage =
            false; // Reset the flag after successful update
        update();
        isShowLoader.value = false;
        showToast(message: response.message);
        if (isEdit == true) {
          if (isSetting == true) {
            return;
          } else {
            Get.back();
          }
        } else {
          Get.offAll(() => DashboardScreen());
        }
      } else {
        isShowLoader.value = false;
        showToast(message: response.message);
      }
    } catch (error) {
      isShowLoader.value = false;
      final errorMessage = getCatchFinalErrorMsg(error);
      debugPrint("Profile Catch Error == $error");
      showToast(message: errorMessage);
    }
  }

  //Fetch User Profile
  Future<void> fetchUserProfileApi() async {
    if (!await PrefManager().getBoolData(key: isLoginKey)) return; // guest
    isShowLoader.value = true;
    try {
      ResponseModel response = await ApiService.getUerProfileApi();

      debugPrint("Fetch Profile Response == ${response.body}");
      if (response.status == true && response.body != null) {
        userProfile = UserProfile.fromJson(response.body);
        userFullName = userProfile?.fullname ?? '';
        userEmailId = userProfile?.email ?? '';
        userProfileImage = userProfile?.profileImage ?? '';
        nameController.text = userFullName;
        dayController.text =
            userProfile?.dateOfBirth?.day.toString().toDoubleDigit() ?? '';
        monthController.text =
            userProfile?.dateOfBirth?.month.toString().toDoubleDigit() ?? '';
        yearController.text = userProfile?.dateOfBirth?.year.toString() ?? '';
        update();
        isShowLoader.value = false;
        // showToast(message: response.message);
      } else {
        isShowLoader.value = false;
        showToast(message: response.message);
      }
    } catch (error) {
      isShowLoader.value = false;
      debugPrint("Fetch Profile Catch Error == $error");
      // showToast(message: someThingWentWrong.tr);
    }
  }

  @override
  void onInit() {
    fetchUserProfileApi();
    super.onInit();
  }
}
