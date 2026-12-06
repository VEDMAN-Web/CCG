import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:developer';
import 'dart:io';
import 'dart:isolate';
import 'package:card_centering/adhelper/ad_service.dart';
import 'package:card_centering/apiservice/api_service.dart';
import 'package:card_centering/apptheme/app_extension.dart';
import 'package:card_centering/apptheme/app_strings.dart';
import 'package:card_centering/controllers/dashboardcontrollers/dashboard_controller.dart';
import 'package:card_centering/model/cardmodel/create_card_model.dart';
import 'package:card_centering/model/collectionmodel/collection_list_model.dart';
import 'package:card_centering/model/response_model.dart';
import 'package:card_centering/pages/dashboard/pages/cardscanning/card_scanner_page.dart';
import 'package:card_centering/pages/dashboard/pages/cardscanning/models/card_scan_result.dart';
import 'package:card_centering/pages/dashboard/pages/scan_card_details.dart';
import 'package:card_centering/widgets/common_widgets.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:logic_go_network/network.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../apptheme/app_colors.dart';
import '../../apptheme/app_constants.dart';

import '../../model/card_grading_model.dart';
import '../../model/card_info_model.dart';
import '../../model/cardmodel/fav_card_list_model.dart';
import '../../model/cardmodel/fav_card_model.dart';
import '../../model/search_card_model.dart';
import '../../pages/dashboard/pages/cardscanning/handlers/perspective_capture_pipeline.dart';
import '../../pages/dashboard/pages/cardscanning/perspective_correction_page.dart';
import '../../pages/dashboard/pages/drawerscreen/full_screen_manual_grading.dart';
import '../../pages/dashboard/pages/grade_calculate.dart';
import 'package:dio/dio.dart' as dio;

import '../../pages/dashboard/pages/paywallscreen/paywall_screen.dart';
import 'manual_grade_controller.dart';
import 'package:card_centering/apptheme/app_utils.dart' as app_utils;

void createCardInIsolate(Map<String, dynamic> message) async {
  SendPort mainSendPort = message['sendPort'];
  RootIsolateToken isoToken = message['token'];

  // ✅ Needed to use Flutter plugins in isolate
  BackgroundIsolateBinaryMessenger.ensureInitialized(isoToken);

  ReceivePort isolateReceivePort = ReceivePort();
  mainSendPort.send(isolateReceivePort.sendPort); // Send back isolate's port

  isolateReceivePort.listen((message) async {
    if (message is Map<String, dynamic>) {
      try {
        // Setup restClient if needed
        restClient = RestClient(
          baseUrl: baseUrl,
          token: token,
          connectionTO: 30000,
          receiveTO: 30000,
        );

        // ✅ Call the actual API
        ResponseModel response = await ApiService.createNewCardApi(
          body: message['body'],
          sendPort: mainSendPort,
        );

        mainSendPort.send({'status': true, 'data': response});
      } catch (e) {
        mainSendPort.send({'status': false, 'error': e.toString()});
      }
    }
  });
}

void cardGradingInIsolate(Map<String, dynamic> message) async {
  SendPort mainSendPort = message['sendPort'];
  RootIsolateToken isoToken = message['token'];
  String base64Image = message['base64Image'];

  // ✅ Needed to use Flutter plugins in isolate
  BackgroundIsolateBinaryMessenger.ensureInitialized(isoToken);

  ReceivePort isolateReceivePort = ReceivePort();
  mainSendPort.send(isolateReceivePort.sendPort); // Send back isolate's port

  isolateReceivePort.listen((message) async {
    if (message is Map<String, dynamic>) {
      try {
        // Setup restClient if needed
        restClient = RestClient(
          baseUrl: baseUrl,
          token: token,
          connectionTO: 30000,
          receiveTO: 30000,
        );

        // ✅ Call the actual API with timeout
        final response = await http
            .post(
              Uri.parse(gradingUrl),
              headers: <String, String>{
                'Content-Type': 'application/json',
                "Authorization": "Token $apiKey",
              },
              body: json.encode({
                "records": [
                  {"_base64": base64Image},
                ],
              }),
            )
            .timeout(
              Duration(seconds: 60), // 60 seconds timeout
              onTimeout: () {
                throw TimeoutException('Request timed out after 60 seconds');
              },
            );

        log("Grading Response ======== ${response.body}");

        // Check if response is successful
        if (response.statusCode == 200 || response.statusCode == 201) {
          try {
            Map<String, dynamic> responseData = json.decode(response.body);

            // Validate response data
            if (responseData.isNotEmpty) {
              mainSendPort.send({'status': true, 'data': responseData});
            } else {
              mainSendPort.send({
                'status': false,
                'error': 'No data received from our servers. Please try again.',
              });
            }
          } catch (jsonError) {
            mainSendPort.send({
              'status': false,
              'error':
                  'Received an invalid response from our servers. Please try again.',
            });
          }
        } else {
          mainSendPort.send({
            'status': false,
            'error':
                'HTTP Error: ${response.statusCode} - ${response.reasonPhrase}',
          });
        }
      } catch (e) {
        mainSendPort.send({
          'status': false,
          'error':
              'Unable to connect to our servers. Please check your internet connection.',
        });
      }
    }
  });
}
//
// void createCardInIsolate(SendPort mainSendPort) async {
//   ReceivePort isolateReceivePort = ReceivePort();
//   mainSendPort.send(isolateReceivePort.sendPort); // Send the new port back
//
//   isolateReceivePort.listen((message) async {
//     restClient = RestClient(
//       baseUrl: baseUrl,
//       token: token,
//       connectionTO: 30000,
//       receiveTO: 30000,
//     );
//     if (message is Map<String, dynamic>) {
//
//       try {
//         ResponseModel response = await ApiService.createNewCardApi(
//           body: message['body'],
//           sendPort: mainSendPort,
//         );
//
//         mainSendPort.send({'status': true, 'data': response});
//       } catch (e) {
//         mainSendPort.send({'status': false, 'error': e.toString()});
//       }
//     }
//   });
// }

class HomeController extends GetxController {
  final searchController = TextEditingController();
  final manualCardNameController = TextEditingController();
  RxBool isShowClosed = false.obs;

  String selectedCard = '';
  String scannedCardName = '';
  String selectedCardId = '';

  bool isFieldEmpty = true;

  SearchCardModel? searchCardData;
  CardInfoModel? cardInfoData;
  bool hasSearched = false; // Flag to track if user has performed a search

  RxBool isFront = false.obs;
  RxBool isBack = false.obs;
  bool showGradesFront = false;
  bool showGradesBack = false;
  List<String> images = [];

  File? frontImage;
  File? backImage;
  String? frontBase64Image;
  String? backBase64Image;
  bool isLocalImage = false;

  CardGradingModel? cardGradingData;
  CardGradingModel? backCardGradingData;

  RxBool isShowLoader = false.obs;
  RxBool isPriceLoader = false.obs;
  RxBool isSearchLoader = false.obs;

  // RxInt userAttempts = 3.obs;
  //   // RxInt userPurchased = 3.obs;
  //   // RxInt userScanCount = 3.obs; // Track remaining scans
  // bool hasUsedScanCountForCurrentCard = false; // Track if scan count used for current card
  RxBool hasFreeAccess = false.obs; // Track free trial access status

  // Inner boundaries
  double left = 22, right = 22, top = 22, bottom = 22;

  // Outer boundaries
  double outerLeft = 10, outerRight = 10, outerTop = 10, outerBottom = 10;

  final double maxValue = 100.0;
  final double minValue = 0.0;
  String horizontalCentering = '';
  String verticalCentering = '';
  String grading = "";

  double centeringScore = 0.0;
  final double gap = 0;

  double lrRatio = 0.0;
  double tbRatio = 0.0;
  double outerLrRatio = 0.0;
  double outerTbRatio = 0.0;
  double gapLeft = 0.0;
  double gapRight = 0.0;
  double gapTop = 0.0;
  double gapBottom = 0.0;

  String? frontPasGrade;
  String? frontTagGrade;
  String? frontCGCGrade;
  String? frontBeckettGrade;
  String? frontSgcGrade;
  String? backSgcGrade;
  String? backBeckettGrade;
  String? backPasGrade;
  String? backTagGrade;
  String? backCGCGrade;
  bool? isFrontShowAIGrads;
  bool? isBackShowAIGrads;

  // Manual Grading Toggle Variables - Front Image
  RxBool showManualGradingToggleFront = false.obs;
  RxBool useManualGradingFront = false.obs;

  // Manual Grading Toggle Variables - Back Image
  RxBool showManualGradingToggleBack = false.obs;
  RxBool useManualGradingBack = false.obs;

  void setImageStatus(bool value) {
    isLocalImage = value;
    update();
  }

  void setLoader(bool value) {
    isShowLoader.value = value;
  }

  void onFrontChange(bool isFrontSide) {
    isFront.value = isFrontSide;
    isBack.value = false;
  }

  void onBackChange(bool isBackSide) {
    isBack.value = isBackSide;
    isFront.value = false;
  }

  /// Copies scanner-detected inner/outer rects into [ManualGradeController] so
  /// back-side manual edit and fallback grading start from the crop, not defaults.
  Future<void> _seedManualBordersFromScan(
    CardScanResult scanResult, {
    required bool isFront,
  }) async {
    if (!scanResult.hasDetectedCardRect) return;
    try {
      final manual =
          Get.isRegistered<ManualGradeController>()
              ? Get.find<ManualGradeController>()
              : Get.put(ManualGradeController());
      await manual.seedBordersFromScanResult(scanResult, isFront: isFront);
    } catch (e) {
      debugPrint('_seedManualBordersFromScan error: $e');
    }
  }

  // Update free access status
  Future<void> updateFreeAccessStatus() async {
    final hasAccess = await app_utils.hasFreeAccess();
    hasFreeAccess.value = hasAccess;
    update();
  }

  // pickImage({required ImageSource source, required bool isFront}) async {
  //   final ImagePicker imagePicker = ImagePicker();
  //   final XFile? pickedFile = await imagePicker.pickImage(source: source);
  //   if (pickedFile != null) {
  //     if (isFront) {
  //       frontImage = File(pickedFile.path);
  //       frontBase64Image = await convertImageToBase64(frontImage!);
  //       if (frontBase64Image != null) {
  //         setImageStatus(true);
  //         onFrontChange(true);
  //         await cardGradingApi(frontBase64Image ?? '', true);
  //       }
  //     } else {
  //       backImage = File(pickedFile.path);
  //       backBase64Image = await convertImageToBase64(backImage!);
  //       if (backBase64Image != null) {
  //         setImageStatus(true);
  //         onBackChange(true);
  //
  //         await cardGradingApi(backBase64Image ?? '', false);
  //       }
  //     }
  //
  //     update();
  //   }
  // }

  String filePath = '';

  Future<void> getImageFromCamera(bool isFront) async {
    // If subscription flow is disabled, skip access check
    if (isPremium) {
      // Check if user has free access
      final hasAccess = await app_utils.hasFreeAccess();
      if (!hasAccess) {
        showModalBottomSheet(
          isScrollControlled: true,
          context: Get.context!,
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

    try {
      // Real-time card scanner with ML Kit, spirit-level guide & OpenCV crop.
      final scanResult = await Get.to<CardScanResult?>(
        () => const CardScannerPage(),
        transition: Transition.rightToLeftWithFade,
        fullscreenDialog: true,
      );

      debugPrint("Scanned image ==== ${scanResult?.imagePath}");
      if (scanResult == null || scanResult.imagePath.isEmpty) {
        return;
      }

      // NEW: Perspective Correction step (Manual Alignment)
      // This ensures the card is perfectly straightened before AI grading.
      final sourceFile = File(scanResult.imagePath);

      // Auto-detect + warp (same as PerspectiveCorrectionPage confirm) so premium
      // scan skips manual Done when OpenCV finds corners.
      setLoader(true);
      File? warpedFile;
      try {
        final auto = await PerspectiveCapturePipeline.autoWarpIfDetected(
          imageFile: sourceFile,
          cardOuterRect: scanResult.cardOuterRect,
          hintImageSize: scanResult.imageSize,
          detectedStreamRect: scanResult.detectedStreamRect,
          streamSize: scanResult.streamSize,
        );

        if (auto != null) {
          warpedFile = auto.warpedFile;
        } else {
          setLoader(false);
          warpedFile = await Get.to<File?>(
                () => PerspectiveCorrectionPage(
              imageFile: sourceFile,
              cardOuterRect: scanResult.cardOuterRect,
              hintImageSize: scanResult.imageSize,
              detectedStreamRect: scanResult.detectedStreamRect,
              streamSize: scanResult.streamSize,
              isFront: isFront,
            ),
            transition: Transition.fadeIn,
          );
        }
      } finally {
        setLoader(false);
      }

      if (warpedFile == null) return;

      final capturedPath = warpedFile.path;
      images = [capturedPath];
      await _seedManualBordersFromScan(
        CardScanResult(
          imagePath: capturedPath,
          cardInnerRect: scanResult.cardInnerRect,
          cardOuterRect: scanResult.cardOuterRect,
          imageSize: scanResult.imageSize,
        ),
        isFront: isFront,
      );
      update();

      if (isFront) {
        frontImage = File(capturedPath);
        frontBase64Image = await convertImageToBase64(frontImage!);
        if (frontBase64Image != null) {
          setImageStatus(true);
          onFrontChange(true);
          Get.find<DashboardController>().setScanStatus(true);
          Get.find<DashboardController>().currentIndex = 0;
          Get.find<DashboardController>().update();

          await cardGradingApi(frontBase64Image ?? '', isFront);
          AdService.showInterstitialAd(
            afterAd: () {},
            adLabel: scanIntertitalAd,
          );
        }
      } else {
        backImage = File(capturedPath);
        backBase64Image = await convertImageToBase64(backImage!);
        if (backBase64Image != null) {
          setImageStatus(true);
          onBackChange(true);
          Get.find<DashboardController>().setScanStatus(true);
          Get.find<DashboardController>().currentIndex = 0;
          Get.find<DashboardController>().update();

          await cardGradingApi(backBase64Image ?? '', isFront);
        }
      }
      update();
    } catch (e, stack) {
      debugPrint("Stack Trace: $stack");
    }
  }

  Future<String> convertImageToBase64(File imageFile) async {
    List<int> imageBytes = await imageFile.readAsBytes();
    return base64Encode(imageBytes);
  }

  // Card Grading API Calling
  // Future<String> cardGradingApi(String base64Image, bool isFront) async {
  //   setLoader(true);
  //   final response = await http.post(
  //     Uri.parse(gradingUrl),
  //     headers: <String, String>{
  //       'Content-Type': 'application/json',
  //       "Authorization": "Token $apiKey",
  //     },
  //     body: json.encode({
  //       "records": [
  //         {"_base64": base64Image},
  //       ],
  //     }),
  //   );
  //
  //   // dev.log("Card Grading Response === ${response.body}");
  //   if (response.statusCode == 200 || response.statusCode == 201) {
  //     debugPrint("Card Grading API called successfully");
  //     if (isFront == true) {
  //       cardGradingData = cardGradingModelFromJson(response.body);
  //       if (cardGradingData != null) {
  //         // await createNewCardApi();
  //         await startCreateCardProcessInIsolate();
  //       }
  //     } else {
  //       backCardGradingData = cardGradingModelFromJson(response.body);
  //       if (backCardGradingData != null) {
  //         // await createNewCardApi();
  //         await startCreateCardProcessInIsolate();
  //       }
  //     }
  //
  //     userAttempts.value++;
  //
  //     return response.body;
  //   } else {
  //     setLoader(false);
  //
  //     debugPrint(
  //       "Card Grading API call failed with status code: ${response.statusCode}",
  //     );
  //     return '';
  //   }
  // }

  RxInt percentage = 0.obs;
  RxBool isApiCompleted = false.obs;
  RxBool isCancelled =
      false.obs; // Flag to track if API calls should be cancelled

  Future<void> cardGradingApi(String base64Image, bool isFront) async {
    // Reset cancellation flag at the start
    isCancelled.value = false;
    await _performCardGradingWithRetry(base64Image, isFront);
  }

  // Method to cancel all ongoing API processes
  void cancelAllProcesses() {
    isCancelled.value = true;
    setLoader(false);
    isApiCompleted.value = false;
    percentage.value = 0;
    update();
  }

  Future<void> _performCardGradingWithRetry(
    String base64Image,
    bool isFront,
  ) async {
    try {
      setLoader(true);
      percentage.value = 0;
      isApiCompleted.value = false;

      // Check for cancellation before starting
      if (isCancelled.value) {
        setLoader(false);
        return;
      }

      // Simulate progress manually before/after isolate call
      _startProgress();
      ReceivePort mainReceivePort = ReceivePort();

      // ✅ Get the root isolate token
      final RootIsolateToken rootToken = RootIsolateToken.instance!;

      // ✅ Create a message map with token and port
      final Map<String, dynamic> isolateParams = {
        'sendPort': mainReceivePort.sendPort,
        'token': rootToken,
        'base64Image': base64Image,
      };

      // ✅ Start the isolate
      await Isolate.spawn(cardGradingInIsolate, isolateParams);

      SendPort? isolateSendPort;

      // ✅ Listen for messages from the isolate
      mainReceivePort.listen((message) async {
        // Check for cancellation before processing any message
        if (isCancelled.value) {
          setLoader(false);
          return;
        }

        if (message is SendPort) {
          isolateSendPort = message;

          // Check for cancellation before building request body
          if (isCancelled.value) {
            setLoader(false);
            return;
          }

          // Build the request body on the main thread
          final requestBody = {"body": await createCardRequestBody()};

          isolateSendPort?.send(requestBody);
        } else if (message is Map<String, dynamic>) {
          if (message['status'] == true && message['data'] != null) {
            debugPrint("Card Grading API called successfully");

            if (isFront == true) {
              //90% Error
              cardGradingData = cardGradingModelFromJson(
                jsonEncode(message['data']),
              );

              if (cardGradingData != null) {
                // Check if grade is smaller than 7

                // await createNewCardApi();
                final body = {
                  "L/R": cardGradingData
                      ?.records
                      ?.first
                      .card
                      ?.first
                      .centering
                      ?.leftRight
                      ?.replaceAll("/", ","),
                  "T/B": cardGradingData
                      ?.records
                      ?.first
                      .card
                      ?.first
                      .centering
                      ?.topBottom
                      ?.replaceAll("/", ","),
                  if (cardGradingData?.records?.first.grades?.gradesFinal
                              .toString() !=
                          "" &&
                      cardGradingData?.records?.first.grades?.gradesFinal
                              .toString() !=
                          null)
                    "AI_Grade": double.parse(
                      cardGradingData?.records?.first.grades?.gradesFinal
                              .toString() ??
                          "0.0",
                    ),
                };
                await calculateCardGrad(true, body);
                await startCreateCardProcessInIsolate();

                double? gradeFinal = double.tryParse(
                  cardGradingData?.records?.first.grades?.centering
                          .toString() ??
                      "0.0",
                );
                if (gradeFinal != null && gradeFinal < 7.0) {
                  Future.delayed(Duration(seconds: 1));
                  // Show dialog for low grade
                  _showLowGradeDialog(isFront);
                }
              } else {
                isApiCompleted.value = true;
                _handleApiError(base64Image, isFront, "Invalid response data");
              }
            } else {
              backCardGradingData = cardGradingModelFromJson(
                jsonEncode(message['data']),
              );
              if (backCardGradingData != null) {
                // Check if grade is smaller than 7

                final body = {
                  "L/R": backCardGradingData
                      ?.records
                      ?.first
                      .card
                      ?.first
                      .centering
                      ?.leftRight
                      ?.replaceAll("/", ","),
                  "T/B": backCardGradingData
                      ?.records
                      ?.first
                      .card
                      ?.first
                      .centering
                      ?.topBottom
                      ?.replaceAll("/", ","),
                  if (backCardGradingData?.records?.first.grades?.gradesFinal
                              .toString() !=
                          "" &&
                      backCardGradingData?.records?.first.grades?.gradesFinal
                              .toString() !=
                          null)
                    "AI_Grade": double.parse(
                      backCardGradingData?.records?.first.grades?.gradesFinal
                              .toString() ??
                          "0.0",
                    ),
                };
                await calculateCardGrad(false, body);
                isApiCompleted.value = true;
                update();
                if ((createCardData?.id ?? '').isEmpty) {
                  setLoader(false);
                  if (await app_utils.isLoggedIn()) {
                    showToast(
                      message:
                          'Scan the front of the card first, then scan the back again to save.',
                    );
                  }
                } else {
                  await updateCardApi(isBackScan: true);
                }
                double? gradeFinal = double.tryParse(
                  backCardGradingData?.records?.first.grades?.centering
                          .toString() ??
                      "0.0",
                );
                if (gradeFinal != null && gradeFinal < 7.0) {
                  Future.delayed(Duration(seconds: 1));
                  // Show dialog for low grade
                  _showLowGradeDialog(isFront);
                }
              } else {
                _handleApiError(base64Image, isFront, "Invalid response data");
              }
            }
          } else {
            _handleApiError(
              base64Image,
              isFront,
              message['error'] ?? "Unknown error occurred",
            );
          }
        } else if (message == null) {
          _handleApiError(
            base64Image,
            isFront,
            "No response received from our servers. Please try again.",
          );
        }
      });
    } catch (e) {
      _handleApiError(base64Image, isFront, e.toString());
    }
  }

  void _handleApiError(String base64Image, bool isFront, String errorMessage) {
    setLoader(false);

    dev.log("Card Grading Error: $errorMessage");
    String userFriendlyMessage = _getUserFriendlyErrorMessage(errorMessage);

    // Set isScanned to false to show default home page instead of scanned card details
    // Get.find<DashboardController>().setScanStatus(false);

    _showManualGradingDialog(
      userFriendlyMessage,
      base64Image,
      isFront,
      errorMessage,
    );
  }

  String _getUserFriendlyErrorMessage(String technicalError) {
    // Convert technical errors to user-friendly messages
    if (technicalError.toLowerCase().contains('timeout')) {
      return errorTimeout.tr;
    } else if (technicalError.toLowerCase().contains('network') ||
        technicalError.toLowerCase().contains('connection')) {
      return errorNetworkConnection.tr;
    } else if (technicalError.toLowerCase().contains('http error: 401') ||
        technicalError.toLowerCase().contains('unauthorized')) {
      return errorAuthentication.tr;
    } else if (technicalError.toLowerCase().contains('http error: 403') ||
        technicalError.toLowerCase().contains('forbidden')) {
      return errorAccessDenied.tr;
    } else if (technicalError.toLowerCase().contains('http error: 404')) {
      return errorServiceUnavailable.tr;
    } else if (technicalError.toLowerCase().contains('http error: 500') ||
        technicalError.toLowerCase().contains('server error')) {
      return errorServerIssues.tr;
    } else if (technicalError.toLowerCase().contains('http error: 502') ||
        technicalError.contains('bad gateway')) {
      return errorBadGateway.tr;
    } else if (technicalError.toLowerCase().contains('http error: 503')) {
      return errorMaintenance.tr;
    } else if (technicalError.toLowerCase().contains('invalid json') ||
        technicalError.toLowerCase().contains('json')) {
      return errorInvalidResponse.tr;
    } else if (technicalError.toLowerCase().contains('empty response') ||
        technicalError.toLowerCase().contains('null')) {
      return errorNoData.tr;
    } else if (technicalError.toLowerCase().contains('base64') ||
        technicalError.toLowerCase().contains('image')) {
      return errorImageProcessing.tr;
    } else if (technicalError.toLowerCase().contains('permission') ||
        technicalError.toLowerCase().contains('denied')) {
      return errorPermissionDenied.tr;
    } else {
      return errorGeneric.tr;
    }
  }

  // void _showRetryDialog(String base64Image, bool isFront, String userFriendlyMessage) {
  //   Get.dialog(
  //     AlertDialog(
  //       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  //       backgroundColor: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
  //       contentPadding: EdgeInsets.zero,
  //       content: Container(
  //         width: double.maxFinite,
  //         decoration: BoxDecoration(
  //           borderRadius: BorderRadius.circular(16),
  //           boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 15, offset: Offset(0, 8))],
  //         ),
  //         child: Column(
  //           mainAxisSize: MainAxisSize.min,
  //           children: [
  //             // Enhanced header with error message
  //             Container(
  //               padding: EdgeInsets.all(20),
  //               decoration: BoxDecoration(
  //                 gradient: LinearGradient(
  //                   begin: Alignment.topLeft,
  //                   end: Alignment.bottomRight,
  //                   colors: [
  //                     AppColors.primaryPurple,
  //                     AppColors.primaryPurple.withValues(alpha: 0.7),
  //                     AppColors.primaryPurple.withValues(alpha: 0.9),
  //                   ],
  //                   stops: [0.0, 0.5, 1.0],
  //                 ),
  //                 borderRadius: BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
  //               ),
  //               child: Column(
  //                 crossAxisAlignment: CrossAxisAlignment.start,
  //                 children: [
  //                   Row(
  //                     children: [
  //                       Container(
  //                         padding: EdgeInsets.all(8),
  //                         decoration: BoxDecoration(
  //                           color: Colors.white.withValues(alpha: 0.2),
  //                           borderRadius: BorderRadius.circular(8),
  //                         ),
  //                         child: Icon(Icons.warning_amber_rounded, color: Colors.white, size: 20),
  //                       ),
  //                       SizedBox(width: 12),
  //                       Expanded(
  //                         child: Text(
  //                           processingIssue.tr,
  //                           style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                   SizedBox(height: 8),
  //                   Text(
  //                     userFriendlyMessage,
  //                     style: TextStyle(fontSize: 14, height: 1.3, color: Colors.white.withValues(alpha: 0.95)),
  //                   ),
  //                 ],
  //               ),
  //             ),

  //             // Compact content
  //             Padding(
  //               padding: EdgeInsets.all(20),
  //               child: Column(
  //                 children: [
  //                   // Manual centering hint
  //                   Container(
  //                     padding: EdgeInsets.all(12),
  //                     decoration: BoxDecoration(
  //                       color: isDarkMode() ? AppColors.grey2A2A2A.withValues(alpha: 0.3) : AppColors.orangeFFF5ED,
  //                       borderRadius: BorderRadius.circular(8),
  //                       border: Border.all(
  //                         color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.orangeFCE3C9,
  //                         width: 1,
  //                       ),
  //                     ),
  //                     child: Row(
  //                       children: [
  //                         Icon(Icons.lightbulb_outline_rounded, color: AppColors.green, size: 16),
  //                         SizedBox(width: 8),
  //                         Expanded(
  //                           child: Text(
  //                             manualCenteringHint.tr,
  //                             style: TextStyle(
  //                               fontSize: 13,
  //                               color: isDarkMode() ? AppColors.greyCCCCCC : AppColors.grey878787,
  //                               fontWeight: FontWeight.w500,
  //                             ),
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),

  //                   SizedBox(height: 16),

  //                   // Action buttons
  //                   Row(
  //                     children: [
  //                       // Cancel button
  //                       Expanded(
  //                         child: OutlinedButton(
  //                           onPressed: () {
  //                             Get.back();
  //                             showToast(message: cardProcessingCancelled.tr);
  //                           },
  //                           style: OutlinedButton.styleFrom(
  //                             padding: EdgeInsets.symmetric(vertical: 12),
  //                             backgroundColor: isDarkMode() ? Colors.transparent : AppColors.greyF5F5F5,
  //                             side: BorderSide(
  //                               color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyE5E5E5,
  //                               width: 1.5,
  //                             ),
  //                             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  //                           ),
  //                           child: Text(
  //                             cancel.tr,
  //                             style: TextStyle(
  //                               color: isDarkMode() ? AppColors.grey9B9B9B : AppColors.grey6D6D6D,
  //                               fontWeight: FontWeight.w600,
  //                               fontSize: 14,
  //                               ),
  //                             ),
  //                           ),
  //                         ),

  //                         SizedBox(width: 8),

  //                         // Manual button
  //                         Expanded(
  //                           child: OutlinedButton(
  //                             onPressed: () {
  //                               Get.back();
  //                               Get.find<DashboardController>().setScanStatus(false);
  //                               Get.to(
  //                                 () => PreviewManualGradingPage(frontImage: frontImage, backImage: backImage),
  //                                 transition: Transition.rightToLeftWithFade,
  //                               );
  //                             },
  //                             style: OutlinedButton.styleFrom(
  //                               padding: EdgeInsets.symmetric(vertical: 12),
  //                               backgroundColor: isDarkMode() ? Colors.transparent : AppColors.purpleFAF5FF,
  //                               side: BorderSide(color: AppColors.primaryPurple.withValues(alpha: 0.8), width: 1.5),
  //                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  //                             ),
  //                             child: Text(
  //                               manual.tr,
  //                               style: TextStyle(
  //                                 color: AppColors.primaryPurple,
  //                                 fontWeight: FontWeight.w600,
  //                                 fontSize: 14,
  //                               ),
  //                             ),
  //                           ),
  //                         ),

  //                         SizedBox(width: 8),

  //                         // Retry button
  //                         Expanded(
  //                           child: ElevatedButton(
  //                             style: ElevatedButton.styleFrom(
  //                               backgroundColor: AppColors.primaryPurple,
  //                               foregroundColor: AppColors.whiteColor,
  //                               padding: EdgeInsets.symmetric(vertical: 12),
  //                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  //                               elevation: 0,
  //                               shadowColor: AppColors.primaryPurple.withValues(alpha: 0.3),
  //                             ),
  //                             onPressed: () {
  //                               Get.back();
  //                               Get.find<DashboardController>().setScanStatus(true);
  //                               _performCardGradingWithRetry(base64Image, isFront);
  //                             },
  //                             child: Text(retry.tr, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),
  //       barrierDismissible: false,
  //     );
  //   }

  void _showManualGradingDialog(
    String message,
    String base64Image,
    bool isFront,
    String errorMessage,
  ) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor:
            isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        contentPadding: EdgeInsets.zero,
        content: Container(
          width: double.maxFinite,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 15,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with error message
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.orange,
                      Colors.orange.withValues(alpha: 0.7),
                      Colors.orange.withValues(alpha: 0.9),
                    ],
                    stops: [0.0, 0.5, 1.0],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.error_outline_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            (errorMessage.toLowerCase().contains('network') ||
                                    errorMessage.toLowerCase().contains(
                                      'connection',
                                    ))
                                ? noInternetConnection.tr
                                : apiFailedToGrade.tr,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                  ],
                ),
              ),

              // Content with action buttons
              Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Info container
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color:
                            isDarkMode()
                                ? AppColors.grey2A2A2A.withValues(alpha: 0.3)
                                : AppColors.orangeFFF5ED,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              isDarkMode()
                                  ? AppColors.grey2A2A2A
                                  : AppColors.orangeFCE3C9,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: Colors.orange,
                            size: 16,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Manual grading allows you to precisely adjust the card boundaries for more accurate results.",
                              style: TextStyle(
                                fontSize: 13,
                                color:
                                    isDarkMode()
                                        ? AppColors.greyCCCCCC
                                        : AppColors.grey878787,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 16),

                    // Action buttons
                    Row(
                      children: [
                        // Cancel button
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Get.back();
                              isApiCompleted.value = true;
                              Get.find<DashboardController>().setScanStatus(
                                false,
                              );
                              showToast(message: "Grading cancelled");
                            },
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              backgroundColor:
                                  isDarkMode()
                                      ? Colors.transparent
                                      : AppColors.greyF5F5F5,
                              side: BorderSide(
                                color:
                                    isDarkMode()
                                        ? AppColors.grey2A2A2A
                                        : AppColors.greyE5E5E5,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              "Cancel",
                              style: TextStyle(
                                color:
                                    isDarkMode()
                                        ? AppColors.grey9B9B9B
                                        : AppColors.grey6D6D6D,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),

                        SizedBox(width: 8),

                        // Manual grading button
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryPurple,
                              foregroundColor: AppColors.whiteColor,
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                              shadowColor: AppColors.primaryPurple.withValues(
                                alpha: 0.3,
                              ),
                            ),
                            onPressed: () {
                              Get.back();
                              final manualGradeController = Get.put(
                                ManualGradeController(),
                              );
                              if (isFront) {
                                if (frontImage != null) {
                                  Get.to(
                                    () => FullManualGradingPage(
                                      selectedImage: frontImage!,
                                      isFromAutoFailed: true,
                                      isFront: true,
                                      onSave: () {
                                        isApiCompleted.value = true;
                                        Get.find<DashboardController>()
                                            .setScanStatus(true);
                                        enableManualGradingToggle(true);
                                      },
                                      // Pass current values for editing
                                      initialLeft: manualGradeController.left,
                                      initialRight: manualGradeController.right,
                                      initialTop: manualGradeController.top,
                                      initialBottom:
                                          manualGradeController.bottom,
                                      initialOuterLeft:
                                          manualGradeController.outerLeft,
                                      initialOuterRight:
                                          manualGradeController.outerRight,
                                      initialOuterTop:
                                          manualGradeController.outerTop,
                                      initialOuterBottom:
                                          manualGradeController.outerBottom,
                                    ),
                                  );
                                }
                              } else {
                                if (backImage != null) {
                                  Get.to(
                                    () => FullManualGradingPage(
                                      selectedImage: backImage!,
                                      isFromAutoFailed: true,
                                      isFront: false,
                                      isUpdate: true,
                                      onSave: () {
                                        isApiCompleted.value = true;
                                        Get.find<DashboardController>()
                                            .setScanStatus(true);
                                        enableManualGradingToggle(false);
                                      },
                                      // Pass current values for editing
                                      initialLeft:
                                          manualGradeController.leftBack,
                                      initialRight:
                                          manualGradeController.rightBack,
                                      initialTop: manualGradeController.topBack,
                                      initialBottom:
                                          manualGradeController.bottomBack,
                                      initialOuterLeft:
                                          manualGradeController.outerLeftBack,
                                      initialOuterRight:
                                          manualGradeController.outerRightBack,
                                      initialOuterTop:
                                          manualGradeController.outerTopBack,
                                      initialOuterBottom:
                                          manualGradeController.outerBottomBack,
                                    ),
                                  );
                                }
                              }
                            },
                            child: Text(
                              "Grade Manually",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  void _showLowGradeDialog(bool isFront) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor:
            isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
        contentPadding: EdgeInsets.zero,
        content: Container(
          width: double.maxFinite,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 15,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with warning icon
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.orange,
                      Colors.orange.withValues(alpha: 0.7),
                      Colors.orange.withValues(alpha: 0.9),
                    ],
                    stops: [0.0, 0.5, 1.0],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.grade_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "Low Grade Detected",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      "Your final grade is smaller than 7. You want to manual scan the image?",
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                  ],
                ),
              ),

              // Content with action buttons
              Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Info container
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color:
                            isDarkMode()
                                ? AppColors.grey2A2A2A.withValues(alpha: 0.3)
                                : AppColors.orangeFFF5ED,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              isDarkMode()
                                  ? AppColors.grey2A2A2A
                                  : AppColors.orangeFCE3C9,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: Colors.orange,
                            size: 16,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Manual scanning can help improve accuracy for low-grade cards.",
                              style: TextStyle(
                                fontSize: 13,
                                color:
                                    isDarkMode()
                                        ? AppColors.greyCCCCCC
                                        : AppColors.grey878787,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 16),

                    // Action buttons
                    Row(
                      children: [
                        // No button
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Get.back();
                            },
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              backgroundColor:
                                  isDarkMode()
                                      ? Colors.transparent
                                      : AppColors.greyF5F5F5,
                              side: BorderSide(
                                color:
                                    isDarkMode()
                                        ? AppColors.grey2A2A2A
                                        : AppColors.greyE5E5E5,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              "No",
                              style: TextStyle(
                                color:
                                    isDarkMode()
                                        ? AppColors.grey9B9B9B
                                        : AppColors.grey6D6D6D,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),

                        SizedBox(width: 8),

                        // Yes button
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryPurple,
                              foregroundColor: AppColors.whiteColor,
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                              shadowColor: AppColors.primaryPurple.withValues(
                                alpha: 0.3,
                              ),
                            ),
                            onPressed: () {
                              Get.back();
                              final manualGradeController = Get.put(
                                ManualGradeController(),
                              );
                              if (isFront) {
                                if (frontImage != null) {
                                  Get.to(
                                    () => FullManualGradingPage(
                                      selectedImage: frontImage!,
                                      isFront: true,
                                      onSave: () {
                                        enableManualGradingToggle(true);
                                      },
                                      // Pass current values for editing
                                      initialLeft: manualGradeController.left,
                                      initialRight: manualGradeController.right,
                                      initialTop: manualGradeController.top,
                                      initialBottom:
                                          manualGradeController.bottom,
                                      initialOuterLeft:
                                          manualGradeController.outerLeft,
                                      initialOuterRight:
                                          manualGradeController.outerRight,
                                      initialOuterTop:
                                          manualGradeController.outerTop,
                                      initialOuterBottom:
                                          manualGradeController.outerBottom,
                                    ),
                                  );
                                }
                              } else {
                                if (backImage != null) {
                                  Get.to(
                                    () => FullManualGradingPage(
                                      selectedImage: backImage!,
                                      isFront: false,
                                      onSave: () {
                                        enableManualGradingToggle(false);
                                      },
                                      // Pass current values for editing
                                      initialLeft:
                                          manualGradeController.leftBack,
                                      initialRight:
                                          manualGradeController.rightBack,
                                      initialTop: manualGradeController.topBack,
                                      initialBottom:
                                          manualGradeController.bottomBack,
                                      initialOuterLeft:
                                          manualGradeController.outerLeftBack,
                                      initialOuterRight:
                                          manualGradeController.outerRightBack,
                                      initialOuterTop:
                                          manualGradeController.outerTopBack,
                                      initialOuterBottom:
                                          manualGradeController.outerBottomBack,
                                    ),
                                  );
                                }
                              }
                            },
                            child: Text(
                              "Yes",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  void _startProgress() async {
    while (percentage.value < 90 && !isApiCompleted.value) {
      await Future.delayed(Duration(milliseconds: 150));
      percentage.value++;
    }

    // When task is done, animate the rest to 100%
    if (isApiCompleted.value == true) {
      while (percentage.value < 100) {
        await Future.delayed(Duration(milliseconds: 150));
        percentage.value++;
      }
    }
  }

  //Create New Card API
  CreateCardData? createCardData;

  Future<void> createNewCardApi() async {
    ReceivePort receivePort = ReceivePort();
    final priceDetails = {
      "name": selectedCard,
      "ungraded_price": cardInfoData?.loosePrice?.formatPrice() ?? '',
      "grade7_price": cardInfoData?.cibPrice?.formatPrice() ?? '',
      "grade8_price": cardInfoData?.newPrice?.formatPrice() ?? '',
      "grade9_price": cardInfoData?.gradedPrice?.formatPrice() ?? '',
      "grade9.5_price": cardInfoData?.boxOnlyPrice?.formatPrice() ?? '',
      "psa10_price": cardInfoData?.manualOnlyPrice?.formatPrice() ?? '',
    };
    final backDetails = {
      "left_right":
          backCardGradingData?.records?.first.card?.first.centering?.leftRight
              .toString() ??
          '',
      "bottom_top":
          backCardGradingData?.records?.first.card?.first.centering?.topBottom
              .toString() ??
          '',
      "centering":
          backCardGradingData?.records?.first.grades?.centering.toString() ??
          '',
      "ai_Grade":
          "${backCardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${backCardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side":
          backCardGradingData
              ?.records
              ?.first
              .card
              ?.first
              .tags
              ?.side
              ?.first
              .name ??
          '',
      "category":
          backCardGradingData
              ?.records
              ?.first
              .card
              ?.first
              .tags
              ?.category
              ?.first
              .name ??
          '',
    };
    final frontDetails = {
      "left_right":
          cardGradingData?.records?.first.card?.first.centering?.leftRight
              .toString() ??
          '',
      "bottom_top":
          cardGradingData?.records?.first.card?.first.centering?.topBottom
              .toString() ??
          '',
      "centering":
          cardGradingData?.records?.first.grades?.centering.toString() ?? '',
      "ai_Grade":
          "${cardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${cardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side":
          cardGradingData?.records?.first.card?.first.tags?.side?.first.name ??
          '',
      "category":
          cardGradingData
              ?.records
              ?.first
              .card
              ?.first
              .tags
              ?.category
              ?.first
              .name ??
          '',
    };
    final createCardRequestBody = {
      "frontImageFile":
          frontImage != null
              ? await dio.MultipartFile.fromFile(frontImage!.path)
              : '',
      "backImageFile":
          backImage != null
              ? await dio.MultipartFile.fromFile(backImage!.path)
              : '',
      "frontDetails": jsonEncode(frontDetails),
      "backDetails": jsonEncode(backDetails),
      "priceCheckerDetails": jsonEncode(priceDetails),
    };
    dev.log("Create Card API Body === $createCardRequestBody");
    try {
      ResponseModel response = await ApiService.createNewCardApi(
        body: createCardRequestBody,
        sendPort: receivePort.sendPort,
      );

      dev.log("Create Card API Response === ${response.toJson()}");

      if (response.status == true) {
        setLoader(false);
        showToast(message: response.message);
        createCardData = CreateCardData.fromJson(response.body);
      } else {
        setLoader(false);
        showToast(message: response.message);
      }
    } catch (error) {
      debugPrint('Create Card Cache Error ${error.toString()}');
      setLoader(false);
      String errorMessage = getCatchFinalErrorMsg(error);
      showToast(message: errorMessage);
    }
  }

  Future<void> calculateCardGrad(
    bool isFront,
    Map<String, dynamic> body,
  ) async {
    // Check for cancellation before starting
    if (isCancelled.value) {
      return;
    }

    try {
      ResponseModel response = await ApiService.calculateCardGradApi(
        body: body,
      );

      dev.log("Create Card API Response === ${response.toJson()}");

      if (response.status == true) {
        if (isFront) {
          frontPasGrade = response.body['PSA'].toString();
          frontTagGrade = response.body['TAG'].toString();
          frontCGCGrade = response.body['CGC'].toString();
          frontSgcGrade = response.body['SGC'].toString();
          frontBeckettGrade = response.body['Beckett'].toString();
          isFrontShowAIGrads = response.body['is_ai_grad_validate'];
        } else {
          backPasGrade = response.body['PSA'].toString();
          backTagGrade = response.body['TAG'].toString();
          backCGCGrade = response.body['CGC'].toString();
          backSgcGrade = response.body['SGC'].toString();
          backBeckettGrade = response.body['Beckett'].toString();
          isBackShowAIGrads = response.body['is_ai_grad_validate'];
        }
        update();
      } else {}
    } catch (error) {
      debugPrint('Update Card Cache Error ${error.toString()}');
      setLoader(false);
      String errorMessage = getCatchFinalErrorMsg(error);
      showToast(message: errorMessage);
    }
  }

  // ================ Isolates Demo API =================== //

  // Future<void> startCreateCardProcessInIsolate() async {
  //   ReceivePort mainReceivePort = ReceivePort();
  //
  //   await Isolate.spawn(createCardInIsolate, mainReceivePort.sendPort);
  //
  //   SendPort? isolateSendPort;
  //
  //   mainReceivePort.listen((message) async {
  //     if (message is SendPort) {
  //       // Save the isolate's send port to communicate later
  //       isolateSendPort = message;
  //
  //       // Prepare request body like in your `createNewCardApi` method
  //       final requestBody = {
  //         "body": await createCardRequestBody(), // <- Your existing logic
  //       };
  //
  //       isolateSendPort?.send(requestBody);
  //     } else if (message is Map) {
  //       if (message['status'] == true) {
  //         ResponseModel response = message['data'];
  //         dev.log("Isolate Success: ${response.toJson()}");
  //         setLoader(false);
  //         showToast(message: response.message);
  //       } else {
  //         dev.log("Isolate Error: ${message['error']}");
  //         setLoader(false);
  //         showToast(message: "Error: ${message['error']}");
  //       }
  //     }
  //   });
  // }

  Future<void> startCreateCardProcessInIsolate() async {
    // CCG guest mode: show results, but only signed-in users save to the server.
    if (!await app_utils.isLoggedIn()) {
      await app_utils.countGuestScan();
      percentage.value = 100;
      setLoader(false);
      isApiCompleted.value = true;
      showToast(message: "Sign in to save this scan to your collection.");
      return;
    }
    // Check for cancellation before starting
    if (isCancelled.value) {
      return;
    }

    ReceivePort mainReceivePort = ReceivePort();

    // ✅ Get the root isolate token
    final RootIsolateToken rootToken = RootIsolateToken.instance!;

    // ✅ Create a message map with token and port
    final Map<String, dynamic> isolateParams = {
      'sendPort': mainReceivePort.sendPort,
      'token': rootToken,
    };

    // ✅ Start the isolate
    await Isolate.spawn(createCardInIsolate, isolateParams);

    SendPort? isolateSendPort;

    // ✅ Listen for messages from the isolate
    mainReceivePort.listen((message) async {
      // Check for cancellation before processing any message
      if (isCancelled.value) {
        setLoader(false);
        return;
      }

      if (message is SendPort) {
        isolateSendPort = message;

        // Check for cancellation before building request body
        if (isCancelled.value) {
          setLoader(false);
          return;
        }

        // Build the request body on the main thread
        final requestBody = {"body": await createCardRequestBody()};

        isolateSendPort?.send(requestBody);
      } else if (message != null && message is Map<String, dynamic>) {
        if (message['status'] == true) {
          while (percentage.value < 100) {
            await Future.delayed(Duration(milliseconds: 50));
            percentage.value++;
          }
          ResponseModel response = ResponseModel.fromJson(message);
          if (response.body != null) {
            createCardData = CreateCardData.fromJson(response.body);
          }
          dev.log("Isolate Success: ${response.toJson()}");
          setLoader(false);
          if (response.message.isNotEmpty) {
            showToast(message: response.message);
          }

          isApiCompleted.value = true;
        } else {
          setLoader(false);
          isApiCompleted.value = true;
          dev.log("Isolate Error: ${message['error']}");
          showToast(message: "Error: ${message['error']}");
        }
      } else if (message == null) {
        setLoader(false);
        isApiCompleted.value = true;
        showToast(message: "Something went wrong. please try again");
      }
    });
  }

  Future<Map<String, dynamic>> createCardRequestBody() async {
    final priceDetails = {
      "name": selectedCard,
      "ungraded_price": cardInfoData?.loosePrice?.formatPrice() ?? '',
      "grade7_price": cardInfoData?.cibPrice?.formatPrice() ?? '',
      "grade8_price": cardInfoData?.newPrice?.formatPrice() ?? '',
      "grade9_price": cardInfoData?.gradedPrice?.formatPrice() ?? '',
      "grade9.5_price": cardInfoData?.boxOnlyPrice?.formatPrice() ?? '',
      "psa10_price": cardInfoData?.manualOnlyPrice?.formatPrice() ?? '',
    };

    final backDetails = {
      "left_right":
          backCardGradingData?.records?.first.card?.first.centering?.leftRight
              .toString() ??
          '',
      "bottom_top":
          backCardGradingData?.records?.first.card?.first.centering?.topBottom
              .toString() ??
          '',
      "centering":
          backCardGradingData?.records?.first.grades?.centering.toString() ??
          '',
      "ai_Grade":
          "${backCardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${backCardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side":
          backCardGradingData
              ?.records
              ?.first
              .card
              ?.first
              .tags
              ?.side
              ?.first
              .name ??
          '',
      "category":
          backCardGradingData
              ?.records
              ?.first
              .card
              ?.first
              .tags
              ?.category
              ?.first
              .name ??
          '',
    };
    final frontDetails = {
      "left_right":
          cardGradingData?.records?.first.card?.first.centering?.leftRight
              .toString() ??
          '',
      "bottom_top":
          cardGradingData?.records?.first.card?.first.centering?.topBottom
              .toString() ??
          '',
      "centering":
          cardGradingData?.records?.first.grades?.centering.toString() ?? '',
      "ai_Grade":
          "${cardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${cardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side":
          cardGradingData?.records?.first.card?.first.tags?.side?.first.name ??
          '',
      "category":
          cardGradingData
              ?.records
              ?.first
              .card
              ?.first
              .tags
              ?.category
              ?.first
              .name ??
          '',
    };

    return {
      "frontImageFile":
          frontImage != null
              ? await dio.MultipartFile.fromFile(frontImage!.path)
              : '',
      "backImageFile":
          backImage != null
              ? await dio.MultipartFile.fromFile(backImage!.path)
              : '',
      "frontDetails": jsonEncode(frontDetails),
      "backDetails": jsonEncode(backDetails),
      "priceCheckerDetails": jsonEncode(priceDetails),
    };
  }

  //Update Card API
  Future<void> updateCardApi({bool? isBackScan}) async {
    if (!await app_utils.isLoggedIn()) {
      setLoader(false);
      return;
    }
    final priceDetails = {
      "name": selectedCard,
      "ungraded_price": cardInfoData?.loosePrice?.formatPrice() ?? '',
      "grade7_price": cardInfoData?.cibPrice?.formatPrice() ?? '',
      "grade8_price": cardInfoData?.newPrice?.formatPrice() ?? '',
      "grade9_price": cardInfoData?.gradedPrice?.formatPrice() ?? '',
      "grade9.5_price": cardInfoData?.boxOnlyPrice?.formatPrice() ?? '',
      "psa10_price": cardInfoData?.manualOnlyPrice?.formatPrice() ?? '',
    };
    final backDetails = {
      "left_right":
          backCardGradingData?.records?.first.card?.first.centering?.leftRight
              .toString() ??
          '',
      "bottom_top":
          backCardGradingData?.records?.first.card?.first.centering?.topBottom
              .toString() ??
          '',
      "centering":
          backCardGradingData?.records?.first.grades?.centering.toString() ??
          '',
      "ai_Grade":
          "${backCardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${backCardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side":
          backCardGradingData
              ?.records
              ?.first
              .card
              ?.first
              .tags
              ?.side
              ?.first
              .name ??
          '',
      "category":
          backCardGradingData
              ?.records
              ?.first
              .card
              ?.first
              .tags
              ?.category
              ?.first
              .name ??
          '',
    };
    final frontDetails = {
      "left_right":
          cardGradingData?.records?.first.card?.first.centering?.leftRight
              .toString() ??
          '',
      "bottom_top":
          cardGradingData?.records?.first.card?.first.centering?.topBottom
              .toString() ??
          '',
      "centering":
          cardGradingData?.records?.first.grades?.centering.toString() ?? '',
      "ai_Grade":
          "${cardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${cardGradingData?.records?.first.grades?.condition ?? ''}",
      "card_side":
          cardGradingData?.records?.first.card?.first.tags?.side?.first.name ??
          '',
      "category":
          cardGradingData
              ?.records
              ?.first
              .card
              ?.first
              .tags
              ?.category
              ?.first
              .name ??
          '',
    };
    final updateCardRequestBody = {
      "frontImageFile":
          frontImage != null
              ? await dio.MultipartFile.fromFile(frontImage!.path)
              : '',
      "backImageFile":
          backImage != null
              ? await dio.MultipartFile.fromFile(backImage!.path)
              : '',
      "frontDetails": jsonEncode(frontDetails),
      "backDetails": jsonEncode(backDetails),
      "priceCheckerDetails": jsonEncode(priceDetails),
    };
    dev.log("Update Card API Body === $updateCardRequestBody");
    try {
      ResponseModel response = await ApiService.updateCardApi(
        body: updateCardRequestBody,
        cardId: createCardData?.id ?? '',
      );

      dev.log("Update Card API Response === ${response.toJson()}");

      if (response.status == true) {
        setLoader(false);
        while (percentage.value < 100) {
          await Future.delayed(Duration(milliseconds: 20));
          percentage.value++;
        }
        showToast(message: response.message);
        // if (isBackScan == true) {
        //   if (userAttempts.value != 0) {
        //     userAttempts.value--;
        //   }
        // }
        //
        // prefManager.setIntData(key: userScanAttempt, value: userAttempts.value);
        // getUserScanAttempt();

        isApiCompleted.value = true;
      } else {
        setLoader(false);
        isApiCompleted.value = true;

        showToast(message: response.message);
      }
    } catch (error) {
      isApiCompleted.value = true;

      debugPrint('Update Card Cache Error ${error.toString()}');
      setLoader(false);
      String errorMessage = getCatchFinalErrorMsg(error);
      showToast(message: errorMessage);
    }
  }

  // Favorite Card Api
  FavCardData? favCardData;
  RxBool isFavLoader = false.obs;

  Future<void> favoriteCardApi({String? cardId}) async {
    isFavLoader.value = true;
    try {
      ResponseModel response = await ApiService.favoriteToggleCardApi(
        cardId: cardId ?? createCardData?.id ?? '',
      );
      // debugPrint("Favorite Card Response: ${response.body}");
      if (response.status == true && response.body != null) {
        // debugPrint("Favorite Card Response: ${response.body}");
        favCardData = FavCardData.fromJson(response.body);
        update();
        if (cardId != null) {
          await favoriteCardListApi(cardID: cardId);
        }
        isFavLoader.value = false;
      } else {
        isFavLoader.value = false;
        debugPrint("Favorite Card Error: ${response.message}");
      }
    } catch (e) {
      isFavLoader.value = false;
      debugPrint("Catch Error: $e");
    }
  }

  // Favorite Card List Api
  List<FavCardList> favCardList = [];

  Future<void> favoriteCardListApi({String? cardID}) async {
    isFavLoader.value = true;

    try {
      ResponseModel response = await ApiService.favoriteCardListApi();
      // debugPrint("Favorite Card List Response: ${response.body}");

      if (response.status == true && response.body is List) {
        try {
          final List<Map<String, dynamic>> favList =
              List<Map<String, dynamic>>.from(response.body);

          favCardList = favList.map((e) => FavCardList.fromJson(e)).toList();

          // debugPrint(
          //   "Favorite Card List: ${favCardList.map((e) => e.toJson())}",
          // );
          update();
          isFavLoader.value = false;
        } catch (e) {
          debugPrint("Parsing Error: $e");
          isFavLoader.value = false;
        }
      } else {
        debugPrint("Favorite Card Error: ${response.message}");
        isFavLoader.value = false;
      }
    } catch (e) {
      isFavLoader.value = false;

      debugPrint("Catch Error: $e");
    } finally {
      isFavLoader.value = false;
    }
  }

  // Delete Card Api

  RxBool isDeleteLoader = false.obs;

  Future<void> deleteCardApi() async {
    isDeleteLoader.value = true;
    try {
      ResponseModel response = await ApiService.deleteCardApi(
        cardId: createCardData?.id ?? '',
      );
      debugPrint("Delete Card Response: ${response.body}");
      if (response.status == true) {
        isDeleteLoader.value = false;
        showToast(message: response.message);
        favCardData = null;
        scannedCardName = '';
        selectedCard = '';
        selectedCardId = '';
        update();
        // Get.back();
        // Get.back();
        Get.find<DashboardController>().setScanStatus(false);
        onFrontChange(false);
        onBackChange(false);
      } else {
        isDeleteLoader.value = false;
        debugPrint("Delete Card Error: ${response.message}");
        showToast(message: response.message);
      }
    } catch (e) {
      isDeleteLoader.value = false;
      showToast(message: someThingWentWrong.tr);
      debugPrint("Catch Error: $e");
    }
  }

  //Card Price Info API
  Future<void> cardInfoApi() async {
    isPriceLoader.value = true;
    try {
      final response = await http.get(Uri.parse(priceUrl(selectedCardId)));
      debugPrint("Info Card URL: ${priceUrl(searchController.text)}");
      if (response.statusCode == 200 || response.statusCode == 201) {
        isPriceLoader.value = false;
        cardInfoData = cardInfoModelFromJson(response.body);
        if (cardInfoData != null) {
          await updateCardApi();
        }
        debugPrint("Info Card Response: ${cardInfoData?.toJson()}");
        update();
      } else {
        isPriceLoader.value = false;
        debugPrint("Error: ${response.statusCode}");
      }
    } catch (e) {
      isPriceLoader.value = false;
      debugPrint("Catch Error: $e");
    } finally {
      isPriceLoader.value = false;
    }
  }

  double calculateCentering() {
    double horizontalRatio = left / (left + right);
    double verticalRatio = top / (top + bottom);
    return ((horizontalRatio + verticalRatio) / 2) * 100;
  }

  void adjustInnerBorder(String direction, double delta) {
    switch (direction) {
      case "left":
        left = (left + delta).clamp(minValue, maxValue);
        if (outerLeft + gap > left) {
          outerLeft = left - gap;
        }
        break;
      case "right":
        right = (right - delta).clamp(minValue, maxValue);
        if (outerRight + gap > right) {
          outerRight = right - gap;
        }
        break;
      case "top":
        top = (top + delta).clamp(minValue, maxValue);
        if (outerTop + gap > top) {
          outerTop = top - gap;
        }
        break;
      case "bottom":
        bottom = (bottom - delta).clamp(minValue, maxValue);
        if (outerBottom + gap > bottom) {
          outerBottom = bottom - gap;
        }
        break;
    }
    var result = CardGradingCalculator.calculateGradingScore(
      innerLeft: left,
      innerRight: right,
      innerTop: top,
      innerBottom: bottom,
      outerLeft: outerLeft,
      outerRight: outerRight,
      outerTop: outerTop,
      outerBottom: outerBottom,
    );

    debugPrint("Horizontal Centering: ${result['horizontalCentering']}%");
    debugPrint("Vertical Centering: ${result['verticalCentering']}%");
    debugPrint("Grading Score: ${result['grading']}");
    horizontalCentering = result['horizontalCentering'];
    verticalCentering = result['verticalCentering'];
    grading = result['grading'];
    realTimeBorderChange();
    centeringScore = calculateCentering();
    update();
  }

  void adjustOuterBorder(String direction, double delta) {
    switch (direction) {
      case "left":
        outerLeft = (outerLeft + delta).clamp(minValue, maxValue);
        if (outerLeft + gap > left) {
          left = outerLeft + gap;
        }
        break;
      case "right":
        outerRight = (outerRight - delta).clamp(minValue, maxValue);
        if (outerRight + gap > right) {
          right = outerRight + gap;
        }
        break;
      case "top":
        outerTop = (outerTop + delta).clamp(minValue, maxValue);
        if (outerTop + gap > top) {
          top = outerTop + gap;
        }
        break;
      case "bottom":
        outerBottom = (outerBottom - delta).clamp(minValue, maxValue);
        if (outerBottom + gap > bottom) {
          bottom = outerBottom + gap;
        }
        break;
    }
    var result = CardGradingCalculator.calculateGradingScore(
      innerLeft: left,
      innerRight: right,
      innerTop: top,
      innerBottom: bottom,
      outerLeft: outerLeft,
      outerRight: outerRight,
      outerTop: outerTop,
      outerBottom: outerBottom,
    );

    debugPrint("Horizontal Centering: ${result['horizontalCentering']}%");
    debugPrint("Vertical Centering: ${result['verticalCentering']}%");
    debugPrint("Grading Score: ${result['grading']}");
    horizontalCentering = result['horizontalCentering'];
    verticalCentering = result['verticalCentering'];
    grading = result['grading'];

    realTimeBorderChange();
    centeringScore = calculateCentering();

    update();
  }

  void realTimeBorderChange() {
    lrRatio = left / (left + right);
    tbRatio = top / (top + bottom);

    outerLrRatio = outerLeft / (outerLeft + outerRight);
    outerTbRatio = outerTop / (outerTop + outerBottom);

    gapLeft = (left - outerLeft).clamp(0, double.infinity);
    gapRight = (right - outerRight).clamp(0, double.infinity);
    gapTop = (top - outerTop).clamp(0, double.infinity);
    gapBottom = (bottom - outerBottom).clamp(0, double.infinity);
  }

  // Search Card
  Future<void> searchCard() async {
    isSearchLoader.value = true;
    hasSearched = true; // Set flag when search is performed
    try {
      final response = await http.get(
        Uri.parse(searchUrl(searchController.text)),
      );
      debugPrint("Search Card URL: ${searchUrl(searchController.text)}");
      if (response.statusCode == 200 || response.statusCode == 201) {
        isSearchLoader.value = false;

        debugPrint("Search Card Response: ${response.body}");
        searchCardData = searchCardModelFromJson(response.body);

        // Sort the products based on relevance to searched text
        if (searchCardData?.products != null) {
          searchCardData!.products!.sort((a, b) {
            return _calculateRelevanceScore(
              b.productName ?? '',
              searchController.text,
            ).compareTo(
              _calculateRelevanceScore(
                a.productName ?? '',
                searchController.text,
              ),
            );
          });
        }

        update();
      } else {
        isSearchLoader.value = false;

        debugPrint("Error: ${response.statusCode}");
      }
    } catch (e) {
      isSearchLoader.value = false;

      debugPrint("Catch Error: $e");
    } finally {
      isSearchLoader.value = false;
    }
  }

  // Calculate relevance score for sorting search results
  double _calculateRelevanceScore(String productName, String searchText) {
    if (searchText.isEmpty) return 0.0;

    final productNameLower = productName.toLowerCase();
    final searchTextLower = searchText.toLowerCase();

    // Exact match gets highest score
    if (productNameLower == searchTextLower) {
      return 100.0;
    }

    // Starts with search text gets high score
    if (productNameLower.startsWith(searchTextLower)) {
      return 90.0;
    }

    // Contains search text gets medium score
    if (productNameLower.contains(searchTextLower)) {
      return 70.0;
    }

    // Check for word matches
    final searchWords =
        searchTextLower.split(' ').where((word) => word.isNotEmpty).toList();
    final productWords =
        productNameLower.split(' ').where((word) => word.isNotEmpty).toList();

    int wordMatches = 0;
    for (final searchWord in searchWords) {
      for (final productWord in productWords) {
        if (productWord.startsWith(searchWord) ||
            productWord.contains(searchWord)) {
          wordMatches++;
          break;
        }
      }
    }

    if (wordMatches > 0) {
      return 50.0 + (wordMatches * 10.0);
    }

    // Check for partial matches (substring)
    for (int i = 0; i <= searchTextLower.length - 3; i++) {
      final substring = searchTextLower.substring(i, i + 3);
      if (productNameLower.contains(substring)) {
        return 30.0;
      }
    }

    // No match
    return 0.0;
  }

  void onCardSelect({required String value, required String cardID}) {
    selectedCard = value;
    selectedCardId = cardID;
    scannedCardName = value;
    update();
  }

  // getUserScanAttempt() async {
  //   prefManager.setIntData(key: userScanAttempt, value: userAttempts.value);
  //   userAttempts.value = await prefManager.getIntData(key: userScanAttempt);
  //   debugPrint("User Scan Attempts: ${userAttempts.value}");
  // }

  // getUserScanCount() async {
  //   userScanCount.value = await prefManager.getIntData(key: userScanCounts);
  //   // If no scan count is stored, initialize with default value
  //   if (userScanCount.value == 0) {
  //     userScanCount.value = 3; // Default 3 scans
  //     await prefManager.setIntData(key: userScanCounts, value: userScanCount.value);
  //   }
  //   debugPrint("User Scan Count: ${userScanCount.value}");
  // }

  // resetScanCount() async {
  //   userScanCount.value = 3; // Reset to default 3 scans
  //   await prefManager.setIntData(key: userScanCounts, value: userScanCount.value);
  //   debugPrint("Scan Count Reset to: ${userScanCount.value}");
  // }

  // addScans(int additionalScans) async {
  //   userScanCount.value += additionalScans;
  //   await prefManager.setIntData(key: userScanCounts, value: userScanCount.value);
  //   debugPrint("Added $additionalScans scans. New total: ${userScanCount.value}");
  // }

  @override
  void onInit() {
    searchController.addListener(() {
      if (searchController.text.isEmpty) {
        isShowClosed.value = false;
      } else {
        isShowClosed.value = true;
      }
    });

    // getUserScanAttempt();
    // getUserScanCount();
    Future.delayed(Duration.zero, () async {
      await updateFreeAccessStatus(); // Update free access status on init
    });
    AdService.loadInterstitialAds(scanIntertitalAd);
    AdService.loadInterstitialAds(addToCollectionIntertitalAd);
    super.onInit();
  }

  RxBool isAddCollectionLoader = false.obs;
  TextEditingController collectionNameController = TextEditingController();
  List<CollectionListData> collectionList = [];
  String? selectedCollectionID;
  int? selectedCollectionItems;

  //Fetch Collection List API
  Future<void> fetchCollectionList() async {
    isAddCollectionLoader.value = true;
    update();
    try {
      ResponseModel response = await ApiService.collectionListApi();

      if (response.status == true && response.body is List) {
        try {
          final List<Map<String, dynamic>> collectionListList =
              List<Map<String, dynamic>>.from(response.body);

          collectionList =
              collectionListList
                  .map((e) => CollectionListData.fromJson(e))
                  .toList();
          update();
          isAddCollectionLoader.value = false;
        } catch (e) {
          debugPrint("Collection List Parsing Error: $e");
          isAddCollectionLoader.value = false;
        }
      } else {
        debugPrint("Collection List Error: ${response.message}");
        isAddCollectionLoader.value = false;
      }
    } catch (e) {
      isAddCollectionLoader.value = false;

      debugPrint("Collection List Catch Error: $e");
    } finally {
      isAddCollectionLoader.value = false;
    }
  }

  //Create Collection API
  Future<void> createCollectionApi(BuildContext context) async {
    isAddCollectionLoader.value = true;
    try {
      ResponseModel response = await ApiService.createCollectionApi(
        collectionName: collectionNameController.text,
      );
      debugPrint("Create Collection Response: ${response.body}");

      if (response.status == true) {
        isAddCollectionLoader.value = false;
        showToast(message: response.message);
        await fetchCollectionList();
        collectionNameController.clear();
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (context) {
              return collectionListDialog(context);
            },
          );
        }

        update();
      } else {
        debugPrint("Collection List Error: ${response.message}");
        isAddCollectionLoader.value = false;
        showToast(message: response.message);
      }
    } catch (e) {
      isAddCollectionLoader.value = false;
      showToast(message: e.toString());
      debugPrint("Collection List Catch Error: $e");
    } finally {
      isAddCollectionLoader.value = false;
    }
  }

  Future<void> onTapAddToCollection(BuildContext context) async {
    selectedCollectionID = null;
    selectedCollectionItems = null;
    isAddCollectionLoader.value = true;
    try {
      await fetchCollectionList();
      isAddCollectionLoader.value = false;
      if (collectionList.isEmpty) {
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (context) {
              return addCollectionDialog(context);
            },
          );
        }
      } else {
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (context) {
              return collectionListDialog(context);
            },
          );
        }
      }
    } catch (e) {
      isAddCollectionLoader.value = false;
      dev.log('ON TAP ADD TO COLLECTION :: ERROR :: $e');
    }
  }

  Future<void> onTapContinue() async {
    if (selectedCollectionID == null) {
      // fluttertoast now returns Future<bool?>; we just want to surface the
      // message and exit, so await it and return without a value.
      await showToast(message: selectCollection.tr);
      return;
    }
    await saveCardInCollectionApi(
      cardID: createCardData?.id ?? '',
      collectionID: selectedCollectionID ?? '',
    );
  }

  Future<void> saveCardInCollectionApi({
    required String cardID,
    required String collectionID,
  }) async {
    Get.back();
    isAddCollectionLoader.value = true;
    try {
      Map<String, dynamic> data = {
        "cardId": cardID,
        "collectionId": collectionID,
      };
      ResponseModel response = await ApiService.saveCardToCollection(
        data: data,
      );
      dev.log('${response.toJson()}');
      showToast(message: response.message);
      isAddCollectionLoader.value = false;
    } catch (e) {
      isAddCollectionLoader.value = false;
    }
  }

  // ============ Download Card Function ================ //
  Future<bool> requestPermission() async {
    AndroidDeviceInfo androidInfo = await DeviceInfoPlugin().androidInfo;

    if (Platform.isAndroid) {
      if (androidInfo.version.sdkInt >= 33) {
        var photoPermission = await Permission.photos.request();
        if (!photoPermission.isGranted) {
          Get.snackbar(
            "Permission Required",
            "Photos permission is required to save the image.",
          );
          return false;
        }
      } else {
        var storagePermission = await Permission.storage.request();
        if (!storagePermission.isGranted) {
          Get.snackbar(
            "Permission Required",
            "Storage permission is required to save the image.",
          );
          return false;
        }
      }
    } else if (Platform.isIOS) {
      var photoPermission = await Permission.photosAddOnly.request();
      if (!photoPermission.isGranted) {
        Get.snackbar(
          "Permission Required",
          "Photos permission is required on iOS.",
        );
        return false;
      }
    }

    return true;
  }

  // Future<void> downloadImage({required String imageUrl}) async {
  //   AndroidDeviceInfo androidInfo = await DeviceInfoPlugin().androidInfo;

  //   if (androidInfo.version.sdkInt >= 33) {
  //     if (await Permission.photos.request().isDenied) {
  //       Get.snackbar("Photos permission is required to save the image.", '');
  //       return;
  //     }
  //   } else {
  //     if (await Permission.storage.request().isDenied) {
  //       Get.snackbar("Storage permission is required to save the image.", '');
  //       return;
  //     }
  //   }

  //   // Download image bytes from URL
  //   final response = await dio.Dio().get<List<int>>(
  //     imageUrl,
  //     options: dio.Options(responseType: dio.ResponseType.bytes),
  //   );

  //   final imageBytes = response.data!;

  //   Directory? directory;

  //   debugPrint(
  //     "androidInfo.version.sdkInt ===${androidInfo.version.sdkInt.toString()}",
  //   );

  // if (Platform.isAndroid) {
  //   // Android-specific logic
  //   if (androidInfo.version.sdkInt >= 33) {
  //     Directory? tempDir = await getExternalStorageDirectory();
  //     String basePath = tempDir!.path.split('/Android').first;
  //     directory = Directory('$basePath/Pictures');
  //   } else {
  //     Directory? tempDir = await getExternalStorageDirectory();
  //     String basePath = tempDir!.path.split('/Android').first;
  //     directory = Directory('$basePath/DCIM/Camera');
  //   }
  // } else {
  //   // iOS or fallback
  //   directory = await getApplicationDocumentsDirectory();
  // }

  //   // Create the directory if it doesn't exist
  //   if (!await directory.exists()) {
  //     await directory.create(recursive: true);
  //   }

  //   // Generate the file name
  //   final String fileName =
  //       "image_${DateTime.now().millisecondsSinceEpoch}.png";
  //   File file = File('${directory.path}/$fileName');

  //   // Write the image bytes to the file
  //   await file.writeAsBytes(imageBytes);

  //   Get.snackbar("Image Saved", '');
  // }
  final platform = MethodChannel('com.example.app/media_scanner');

  Future<void> downloadImage({required String imageUrl}) async {
    isPriceLoader.value = true;
    try {
      if (await requestPermission()) {
        final response = await dio.Dio().get<List<int>>(
          imageUrl,
          options: dio.Options(responseType: dio.ResponseType.bytes),
        );

        if (response.data == null) {
          throw Exception("No data received from image URL");
        }

        Directory? directory;
        if (Platform.isAndroid) {
          AndroidDeviceInfo androidInfo = await DeviceInfoPlugin().androidInfo;

          String basePath = "/storage/emulated/0";
          if (androidInfo.version.sdkInt >= 33) {
            directory = Directory("$basePath/Pictures");
          } else {
            directory = Directory("$basePath/DCIM/Camera");
          }
        } else {
          directory = await getApplicationDocumentsDirectory();
        }

        if (!await directory.exists()) {
          await directory.create(recursive: true);
        }

        String fileName =
            "card_graded_image_${DateTime.now().millisecondsSinceEpoch}.jpg";
        String filePath = "${directory.path}/$fileName";

        File file = File(filePath);
        await file.writeAsBytes(response.data!);
        platform.invokeMethod('scanFile', {'path': file.path});
        showToast(message: "Image downloaded");
      }
    } catch (e) {
      debugPrint("Error saving image: $e");
      final errorMessage = getCatchFinalErrorMsg(e);
      showToast(message: errorMessage);
    } finally {
      isPriceLoader.value = false;
    }
  }

  @override
  void onClose() {
    searchController.dispose();
    manualCardNameController.dispose();
    super.onClose();
  }

  // Method to enable manual grading toggle
  void enableManualGradingToggle(bool isFront) {
    if (isFront) {
      showManualGradingToggleFront.value = true;
      useManualGradingFront.value = true;
    } else {
      showManualGradingToggleBack.value = true;
      useManualGradingBack.value = true;
    }
    update();
  }

  void clearCardData() {
    showGradesBack = false;
    showGradesFront = false;
    cardGradingData = null;
    cardInfoData = null;
    backCardGradingData = null;
    backBase64Image = null;
    frontBase64Image = null;
    backImage = null;
    frontImage = null;
    frontPasGrade = null;
    frontTagGrade = null;
    frontCGCGrade = null;
    frontBeckettGrade = null;
    frontSgcGrade = null;
    backSgcGrade = null;
    backBeckettGrade = null;
    backPasGrade = null;
    backTagGrade = null;
    backCGCGrade = null;
    isFrontShowAIGrads = null;
    isBackShowAIGrads = null;
    selectedCard = '';
    scannedCardName = '';
    selectedCardId = '';

    // Reset manual grading toggle - Front
    showManualGradingToggleFront.value = false;
    useManualGradingFront.value = false;

    // Reset manual grading toggle - Back
    showManualGradingToggleBack.value = false;
    useManualGradingBack.value = false;

    // Reset scan count tracking for new card
    // hasUsedScanCountForCurrentCard = false;
    // debugPrint("Scan count tracking reset for new card");

    update();
  }
}
