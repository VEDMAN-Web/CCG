import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:isolate';

import 'package:card_centering/model/cardmodel/create_card_model.dart';
import 'package:card_centering/model/collectionmodel/collection_list_model.dart';
import 'package:card_centering/widgets/common_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../apiservice/api_service.dart';

import '../../apptheme/app_constants.dart';
import '../../model/response_model.dart';
import '../../model/card_grading_model.dart';

// Card Grading Isolate Function for Collection Controller
void cardGradingInIsolateForCollection(Map<String, dynamic> message) async {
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

        dev.log("Collection Grading Response ======== ${response.body}");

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

class CollectionController extends GetxController {
  final collectionNameController = TextEditingController();

  RxBool isShowLoader = false.obs;
  List<CollectionListData> collectionList = [];
  String selectedCollectionId = '';

  // Grade variables for front and back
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

  // Card Grading Variables
  CardGradingModel? cardGradingData;
  CardGradingModel? backCardGradingData;
  RxInt percentage = 0.obs;
  RxBool isApiCompleted = false.obs;

  bool isFieldEmpty = true;

  void onAddFieldChange() {
    if (collectionNameController.text.isEmpty) {
      isFieldEmpty = true;
    } else {
      isFieldEmpty = false;
    }
    update();
  }

  /// Refreshes collection data only when this controller is already registered
  /// (e.g. the user has opened Collections). No-op during grading-only flows.
  static Future<void> refreshIfRegistered() async {
    if (!Get.isRegistered<CollectionController>()) return;
    final controller = Get.find<CollectionController>();
    final collectionId = controller.selectedCollectionId;
    if (collectionId.isNotEmpty) {
      await controller.fetchCollectionCardsList(collectionId: collectionId);
    }
    controller.fetchCollectionList();
  }

  //Fetch Collection List API
  Future<void> fetchCollectionList() async {
    isShowLoader.value = true;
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
          isShowLoader.value = false;
        } catch (e) {
          debugPrint("Collection List Parsing Error: $e");
          isShowLoader.value = false;
        }
      } else {
        debugPrint("Collection List Error: ${response.message}");
        isShowLoader.value = false;
      }
    } catch (e) {
      isShowLoader.value = false;
      // final errorMessage = getCatchFinalErrorMsg(e);
      debugPrint("Collection List Catch Error: $e");
    } finally {
      isShowLoader.value = false;
    }
  }

  //Create Collection API
  Future<void> createCollectionApi() async {
    isShowLoader.value = true;
    try {
      ResponseModel response = await ApiService.createCollectionApi(
        collectionName: collectionNameController.text,
      );
      debugPrint("Create Collection Response: ${response.body}");

      if (response.status == true) {
        isShowLoader.value = false;
        showToast(message: response.message);
        await fetchCollectionList();
        collectionNameController.clear();
        isFieldEmpty = true;
        update();
      } else {
        debugPrint("Collection List Error: ${response.message}");
        isShowLoader.value = false;
        showToast(message: response.message);
      }
    } catch (e) {
      isShowLoader.value = false;
      final errorMessage = getCatchFinalErrorMsg(e);
      showToast(message: errorMessage);
      debugPrint("Collection List Catch Error: $e");
    } finally {
      isShowLoader.value = false;
    }
  }

  //Fetch Collection Cards List API
  List<CreateCardData> collectionCardsList = [];
  RxBool isCardsCollectionLoader = false.obs;

  Future<void> fetchCollectionCardsList({required String collectionId}) async {
    isCardsCollectionLoader.value = true;
    try {
      ResponseModel response = await ApiService.collectionCardsListApi(
        collectionId: collectionId,
      );

      if (response.status == true && response.body is List) {
        try {
          isCardsCollectionLoader.value = false;
          final List<Map<String, dynamic>> collectionCardsListList =
              List<Map<String, dynamic>>.from(response.body);
          collectionCardsList =
              collectionCardsListList
                  .map((e) => CreateCardData.fromJson(e))
                  .toList();
          update();
          // showToast(message: response.message);
        } catch (e) {
          debugPrint("Collection Cards List Parsing Error: $e");
          showToast(message: response.message);
          isCardsCollectionLoader.value = false;
        }
      } else {
        debugPrint("Collection Cards List Error: ${response.message}");
        showToast(message: response.message);
        isCardsCollectionLoader.value = false;
      }
    } catch (e) {
      isCardsCollectionLoader.value = false;
      final errorMessage = getCatchFinalErrorMsg(e);
      showToast(message: errorMessage);
      debugPrint("Collection Cards List Catch Error: $e");
    } finally {
      isCardsCollectionLoader.value = false;
    }
  }

  //Update Collection API
  Future<void> updateCollection({required String collectionId}) async {
    try {
      ResponseModel response = await ApiService.updateCollectionApi(
        collectionId: collectionId,
        collectionName: collectionNameController.text,
      );

      if (response.status == true) {
        showToast(message: response.message);
        await fetchCollectionList();
      } else {
        debugPrint("Update Collection Error: ${response.message}");
        showToast(message: response.message);
      }
    } catch (e) {
      final errorMessage = getCatchFinalErrorMsg(e);
      showToast(message: errorMessage);
      debugPrint("Update Collection Catch Error: $e");
    } finally {
      isCardsCollectionLoader.value = false;
    }
  }

  //Delete Collection API
  Future<void> deleteCollection({required String collectionId}) async {
    try {
      ResponseModel response = await ApiService.deleteCollectionApi(
        collectionId: collectionId,
      );

      if (response.status == true) {
        showToast(message: response.message);
        await fetchCollectionList();
      } else {
        debugPrint("Delete Collection Error: ${response.message}");
        showToast(message: response.message);
      }
    } catch (e) {
      final errorMessage = getCatchFinalErrorMsg(e);
      showToast(message: errorMessage);
      debugPrint("Delete Collection Catch Error: $e");
    } finally {
      isCardsCollectionLoader.value = false;
    }
  }

  //Single Card Details API
  CreateCardData? singleCardDetails;

  Future<void> singleCardDetailsApi({required String cardId}) async {
    // Clear all grade variables before loading new data
    _clearAllGradeVariables();

    isShowLoader.value = true;
    try {
      ResponseModel response = await ApiService.singleDetectedCardApi(
        cardId: cardId,
      );
      debugPrint("Single Detected Card Details ==== ${response.body}");
      if (response.status == true && response.body != null) {
        singleCardDetails = CreateCardData.fromJson(response.body);

        // Calculate grades for front and back
        await _calculateGrades();

        update();
        isShowLoader.value = false;
      } else {
        isShowLoader.value = false;
        showToast(message: response.message);
      }
    } catch (e) {
      isShowLoader.value = false;
      final errorMessage = getCatchFinalErrorMsg(e);
      showToast(message: errorMessage);
      debugPrint("Single Card Details Catch Error: $e");
    } finally {
      isShowLoader.value = false;
    }
  }

  // Clear all grade variables
  void _clearAllGradeVariables() {
    // Clear front grades
    frontPasGrade = null;
    frontTagGrade = null;
    frontCGCGrade = null;
    frontBeckettGrade = null;
    frontSgcGrade = null;

    // Clear back grades
    backSgcGrade = null;
    backBeckettGrade = null;
    backPasGrade = null;
    backTagGrade = null;
    backCGCGrade = null;

    // Clear AI grade flags
    isFrontShowAIGrads = null;
    isBackShowAIGrads = null;

    // Clear grading data
    cardGradingData = null;
    backCardGradingData = null;

    // Reset progress
    percentage.value = 0;
    isApiCompleted.value = false;

    debugPrint("All grade variables cleared");

    WidgetsBinding.instance.addPostFrameCallback((_) {
      update(); // Update UI immediately
    });
  }

  // Calculate grades for front and back
  Future<void> _calculateGrades() async {
    try {
      // Calculate front grades if front details exist
      if (singleCardDetails?.frontDetails != null) {
        final frontBody = {
          "L/R":
              singleCardDetails?.frontDetails?.leftRight?.toString().replaceAll(
                "/",
                ",",
              ) ??
              "",
          "T/B":
              singleCardDetails?.frontDetails?.bottomTop?.toString().replaceAll(
                "/",
                ",",
              ) ??
              "",
          if (singleCardDetails?.frontDetails?.aiGrade != "" &&
              singleCardDetails?.frontDetails?.aiGrade != null)
            "AI_Grade": _extractNumericGrade(
              singleCardDetails?.frontDetails?.aiGrade?.toString() ?? "0.0",
            ),
        };
        await calculateCardGrad(true, frontBody);
      }

      // Calculate back grades if back details exist
      if (singleCardDetails?.backDetails?.leftRight != "" &&
          singleCardDetails?.backDetails?.bottomTop != "") {
        final backBody = {
          "L/R":
              singleCardDetails?.backDetails?.leftRight?.toString().replaceAll(
                "/",
                ",",
              ) ??
              "",
          "T/B":
              singleCardDetails?.backDetails?.bottomTop?.toString().replaceAll(
                "/",
                ",",
              ) ??
              "",
          if (singleCardDetails?.backDetails?.aiGrade != "" &&
              singleCardDetails?.backDetails?.aiGrade != null)
            "AI_Grade": _extractNumericGrade(
              singleCardDetails?.backDetails?.aiGrade?.toString() ?? "0.0",
            ),
        };
        await calculateCardGrad(false, backBody);
      }
    } catch (e) {
      debugPrint("Error calculating grades: $e");
    }
  }

  // Extract numeric grade from AI grade string (e.g., "7.0 Near Mint" -> 7.0)
  double _extractNumericGrade(String aiGrade) {
    try {
      // Remove any non-numeric characters except decimal points
      final cleanValue = aiGrade.replaceAll(RegExp(r'[^0-9.]'), '');
      return double.tryParse(cleanValue) ?? 0.0;
    } catch (e) {
      debugPrint("Error extracting numeric grade from: $aiGrade");
      return 0.0;
    }
  }

  //Remove Card API
  Future<void> removeCardApi({
    required String collectionId,
    required String cardId,
  }) async {
    isCardsCollectionLoader.value = true;
    try {
      ResponseModel response = await ApiService.removeCardApi(
        body: {"cardId": cardId, "collectionId": collectionId},
      );

      if (response.status == true) {
        showToast(message: response.message);
        await fetchCollectionCardsList(collectionId: collectionId);
      } else {
        debugPrint("Remove Card Error: ${response.message}");
        showToast(message: response.message);
      }
    } catch (e) {
      final errorMessage = getCatchFinalErrorMsg(e);
      showToast(message: errorMessage);
      debugPrint("Remove Card Catch Error: $e");
    } finally {
      isCardsCollectionLoader.value = false;
    }
  }

  // Calculate Card Grade API
  Future<void> calculateCardGrad(
    bool isFront,
    Map<String, dynamic> body,
  ) async {
    try {
      ResponseModel response = await ApiService.calculateCardGradApi(
        body: body,
      );

      debugPrint("Calculate Card Grade API Response === ${response.toJson()}");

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
      } else {
        debugPrint("Calculate Card Grade Error: ${response.message}");
      }
    } catch (error) {
      debugPrint('Calculate Card Grade Error ${error.toString()}');
      String errorMessage = getCatchFinalErrorMsg(error);
      showToast(message: errorMessage);
    }
  }

  // Card Grading API for Regrade
  Future<void> cardGradingApi(String base64Image, bool isFront) async {
    await _performCardGradingWithRetry(base64Image, isFront);
  }

  Future<void> _performCardGradingWithRetry(
    String base64Image,
    bool isFront,
  ) async {
    try {
      // isShowLoader.value = true;
      // Reset progress and start fresh
      percentage.value = 0;
      isApiCompleted.value = false;
      update(); // Update UI immediately

      // Start progress simulation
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
      await Isolate.spawn(cardGradingInIsolateForCollection, isolateParams);

      SendPort? isolateSendPort;

      // ✅ Listen for messages from the isolate
      mainReceivePort.listen((message) async {
        if (message is SendPort) {
          isolateSendPort = message;
          // Send a dummy message to trigger the grading
          isolateSendPort?.send({'trigger': 'grading'});
        } else if (message is Map<String, dynamic>) {
          if (message['status'] == true && message['data'] != null) {
            debugPrint("Card Grading API called successfully");

            if (isFront == true) {
              cardGradingData = cardGradingModelFromJson(
                jsonEncode(message['data']),
              );

              if (cardGradingData != null) {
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
                  "AI_Grade": double.parse(
                    cardGradingData?.records?.first.grades?.gradesFinal
                            .toString() ??
                        "0.0",
                  ),
                };
                await calculateCardGrad(true, body);
                await _updateCardWithNewGradingData(true);
              } else {
                _handleApiError(isFront, "Invalid response data");
              }
            } else {
              backCardGradingData = cardGradingModelFromJson(
                jsonEncode(message['data']),
              );
              if (backCardGradingData != null) {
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
                  "AI_Grade": double.parse(
                    backCardGradingData?.records?.first.grades?.gradesFinal
                            .toString() ??
                        "0.0",
                  ),
                };
                await calculateCardGrad(false, body);
                await _updateCardWithNewGradingData(false);
              } else {
                _handleApiError(isFront, "Invalid response data");
              }
            }
          } else {
            _handleApiError(
              isFront,
              message['error'] ?? "Unknown error occurred",
            );
          }
        } else if (message == null) {
          _handleApiError(
            isFront,
            "No response received from our servers. Please try again.",
          );
        }
      });
    } catch (e) {
      debugPrint(
        "Collection Controller: Error in _performCardGradingWithRetry: $e",
      );
      _handleApiError(isFront, e.toString());
    }
  }

  void _handleApiError(bool isFront, String errorMessage) {
    debugPrint("Collection Controller: Handling API error: $errorMessage");
    isApiCompleted.value = true;
    percentage.value = 100; // Set progress to 100% to close dialog
    if (Get.isDialogOpen == true) {
      Get.back();
    }
    dev.log("Card Grading Error: $errorMessage");
    update(); // Update UI immediately

    String userFriendlyMessage = _getUserFriendlyErrorMessage(errorMessage);
    showToast(message: userFriendlyMessage);
  }

  String _getUserFriendlyErrorMessage(String technicalError) {
    // Convert technical errors to user-friendly messages
    if (technicalError.toLowerCase().contains('timeout')) {
      return "The request timed out. Please check your internet connection and try again.";
    } else if (technicalError.toLowerCase().contains('network') ||
        technicalError.toLowerCase().contains('connection')) {
      return "Network connection error. Please check your internet connection and try again.";
    } else if (technicalError.toLowerCase().contains('http error: 401') ||
        technicalError.toLowerCase().contains('unauthorized')) {
      return "Authentication error. Please try again.";
    } else if (technicalError.toLowerCase().contains('http error: 403') ||
        technicalError.toLowerCase().contains('forbidden')) {
      return "Access denied. Please try again.";
    } else if (technicalError.toLowerCase().contains('http error: 404')) {
      return "Service temporarily unavailable. Please try again.";
    } else if (technicalError.toLowerCase().contains('http error: 500') ||
        technicalError.toLowerCase().contains('server error')) {
      return "Server error. Please try again later.";
    } else if (technicalError.toLowerCase().contains('http error: 502') ||
        technicalError.contains('bad gateway')) {
      return "Bad gateway error. Please try again.";
    } else if (technicalError.toLowerCase().contains('http error: 503')) {
      return "Service under maintenance. Please try again later.";
    } else if (technicalError.toLowerCase().contains('invalid json') ||
        technicalError.toLowerCase().contains('json')) {
      return "Invalid response received. Please try again.";
    } else if (technicalError.toLowerCase().contains('empty response') ||
        technicalError.toLowerCase().contains('null')) {
      return "No data received. Please try again.";
    } else if (technicalError.toLowerCase().contains('base64') ||
        technicalError.toLowerCase().contains('image')) {
      return "Image processing error. Please try again.";
    } else if (technicalError.toLowerCase().contains('permission') ||
        technicalError.contains('denied')) {
      return "Permission denied. Please try again.";
    } else {
      return "Something went wrong. Please try again.";
    }
  }

  void _startProgress() async {
    debugPrint("Collection Controller: Starting progress simulation");

    // Progress from 0 to 90% while API is running
    while (percentage.value < 90 && !isApiCompleted.value) {
      await Future.delayed(Duration(milliseconds: 150));
      percentage.value++;
      update(); // Update UI after each progress increment
      debugPrint(
        "Collection Controller: Progress = ${percentage.value}%, isApiCompleted = ${isApiCompleted.value}",
      );
    }

    debugPrint(
      "Collection Controller: Progress reached 90%, waiting for API completion",
    );

    // Wait for API completion
    while (!isApiCompleted.value) {
      await Future.delayed(Duration(milliseconds: 100));
      debugPrint("Collection Controller: Waiting for API completion...");
    }

    // When API is completed, animate the rest to 100%
    if (isApiCompleted.value == true) {
      debugPrint(
        "Collection Controller: API completed, finishing progress to 100%",
      );
      while (percentage.value < 100) {
        await Future.delayed(Duration(milliseconds: 50));
        percentage.value++;
        update(); // Update UI after each progress increment
        debugPrint(
          "Collection Controller: Final progress = ${percentage.value}%",
        );
      }
      debugPrint("Collection Controller: Progress completed at 100%");

      // Close dialog when API is successful and progress reaches 100%
      if (isApiCompleted.value && percentage.value >= 100) {
        // Use a small delay to ensure the UI updates properly
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Future.delayed(Duration(milliseconds: 500), () {
            debugPrint(
              "Collection Controller: Auto-closing dialog - API completed and progress 100%",
            );
            Get.back();
          });
        });
      }
    }
  }

  // Update card with new grading data
  Future<void> _updateCardWithNewGradingData(bool isFront) async {
    try {
      // Update the singleCardDetails with new grading data
      if (singleCardDetails != null) {
        if (isFront && cardGradingData != null) {
          // Update front details with complete CardGradingModel data
          singleCardDetails!.frontDetails = FrontDetails(
            leftRight:
                cardGradingData
                    ?.records
                    ?.first
                    .card
                    ?.first
                    .centering
                    ?.leftRight,
            bottomTop:
                cardGradingData
                    ?.records
                    ?.first
                    .card
                    ?.first
                    .centering
                    ?.topBottom,
            centering:
                cardGradingData?.records?.first.grades?.centering?.toString(),
            aiGrade:
                "${cardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${cardGradingData?.records?.first.grades?.condition ?? ''}",
            cardSide:
                cardGradingData
                    ?.records
                    ?.first
                    .card
                    ?.first
                    .tags
                    ?.side
                    ?.first
                    .name,
            category:
                cardGradingData
                    ?.records
                    ?.first
                    .card
                    ?.first
                    .tags
                    ?.category
                    ?.first
                    .name,
          );

          // Update card name if available
          if (cardGradingData?.records?.first.card?.first.name != null) {
            singleCardDetails!.cardName =
                cardGradingData!.records!.first.card!.first.name;
          }

          // Update front image URL if available
          if (cardGradingData?.records?.first.fullUrlCard != null) {
            singleCardDetails!.frontImageUrl =
                cardGradingData!.records!.first.fullUrlCard;
          }

          // Store additional CardGradingModel data in CreateCardData
          _storeCardGradingDataInCreateCardData(cardGradingData!, true);
        } else if (!isFront && backCardGradingData != null) {
          // Update back details with complete CardGradingModel data
          singleCardDetails!.backDetails = BackDetails(
            leftRight:
                backCardGradingData
                    ?.records
                    ?.first
                    .card
                    ?.first
                    .centering
                    ?.leftRight,
            bottomTop:
                backCardGradingData
                    ?.records
                    ?.first
                    .card
                    ?.first
                    .centering
                    ?.topBottom,
            centering:
                backCardGradingData?.records?.first.grades?.centering
                    ?.toString(),
            aiGrade:
                "${backCardGradingData?.records?.first.grades?.gradesFinal?.toString() ?? ''} ${backCardGradingData?.records?.first.grades?.condition ?? ''}",
            cardSide:
                backCardGradingData
                    ?.records
                    ?.first
                    .card
                    ?.first
                    .tags
                    ?.side
                    ?.first
                    .name,
            category:
                backCardGradingData
                    ?.records
                    ?.first
                    .card
                    ?.first
                    .tags
                    ?.category
                    ?.first
                    .name,
          );

          // Update back image URL if available
          if (backCardGradingData?.records?.first.fullUrlCard != null) {
            singleCardDetails!.backImageUrl =
                backCardGradingData!.records!.first.fullUrlCard;
          }

          // Store additional CardGradingModel data in CreateCardData
          _storeCardGradingDataInCreateCardData(backCardGradingData!, false);
        }

        // Clear grading data after successful regrade
        cardGradingData = null;
        backCardGradingData = null;

        // Mark as completed and update UI
        isApiCompleted.value = true;
        debugPrint(
          "Collection Controller: API completed successfully, isApiCompleted = ${isApiCompleted.value}",
        );
        update();
        showToast(message: "Card regraded successfully!");
      } else {
        // Handle case where singleCardDetails is null
        debugPrint(
          "Collection Controller: singleCardDetails is null, marking API as completed",
        );
        isApiCompleted.value = true;
        isShowLoader.value = false;
        update();
        showToast(message: "Failed to update card data. Please try again.");
      }
      isShowLoader.value = false;
    } catch (e) {
      debugPrint("Error updating card with new grading data: $e");
      isApiCompleted.value = false;
      isShowLoader.value = false;
      update();
      showToast(message: "Failed to update card data. Please try again.");
    }
  }

  // Store complete CardGradingModel data in CreateCardData
  void _storeCardGradingDataInCreateCardData(
    CardGradingModel gradingData,
    bool isFront,
  ) {
    try {
      final record = gradingData.records?.first;
      if (record == null) return;

      // Store all available data from CardGradingModel
      if (singleCardDetails != null) {
        // Update basic card information
        if (record.card?.first.name != null) {
          singleCardDetails!.cardName = record.card!.first.name;
        }

        // Update image URLs
        if (record.fullUrlCard != null) {
          if (isFront) {
            singleCardDetails!.frontImageUrl = record.fullUrlCard;
          } else {
            singleCardDetails!.backImageUrl = record.fullUrlCard;
          }
        }

        // Store exact URL
        if (record.exactUrlCard != null) {
          if (isFront) {
            singleCardDetails!.exactFrontImageUrl = record.exactUrlCard;
          } else {
            singleCardDetails!.exactBackImageUrl = record.exactUrlCard;
          }
        }

        // Store card dimensions
        if (record.width != null && record.height != null) {
          singleCardDetails!.cardWidth = record.width;
          singleCardDetails!.cardHeight = record.height;
        }

        // Store card ID from grading response
        if (record.id != null) {
          singleCardDetails!.gradingId = record.id;
        }

        // Store status information
        if (record.status != null) {
          singleCardDetails!.gradingStatus = record.status!.toJson().toString();
        }

        // Store statistics if available
        if (gradingData.statistics != null) {
          singleCardDetails!.gradingStatistics =
              gradingData.statistics!.toJson();
        }

        // Store corners data if available
        if (record.corners != null && record.corners!.isNotEmpty) {
          singleCardDetails!.cornersData =
              record.corners!.map((corner) => corner.toJson()).toList();
        }

        // Store edges data if available
        if (record.edges != null && record.edges!.isNotEmpty) {
          singleCardDetails!.edgesData =
              record.edges!.map((edge) => edge.toJson()).toList();
        }

        // Store objects data if available
        if (record.objects != null && record.objects!.isNotEmpty) {
          singleCardDetails!.objectsData =
              record.objects!.map((obj) => obj.toJson()).toList();
        }

        // Store versions data if available
        if (record.versions != null) {
          singleCardDetails!.versionsData = record.versions!.toJson();
        }

        // Store complete grades data
        if (record.grades != null) {
          singleCardDetails!.completeGradesData = record.grades!.toJson();
        }

        // Store surface data if available
        if (record.card?.first.surface != null) {
          singleCardDetails!.surfaceData = record.card!.first.surface!.toJson();
        }

        // Store polygon and boundBox data if available
        if (record.card?.first.polygon != null) {
          singleCardDetails!.polygonData =
              record.card!.first.polygon!
                  .map((polygon) => polygon.map((point) => point).toList())
                  .toList();
        }

        if (record.card?.first.boundBox != null) {
          singleCardDetails!.boundBoxData =
              record.card!.first.boundBox!.map((point) => point).toList();
        }

        // Store tags data if available
        if (record.card?.first.tags != null) {
          singleCardDetails!.tagsData = record.card!.first.tags!.toJson();
        }

        debugPrint(
          "Successfully stored complete CardGradingModel data in CreateCardData",
        );
        debugPrint(
          "Stored data includes: dimensions=${singleCardDetails!.cardWidth}x${singleCardDetails!.cardHeight}, gradingId=${singleCardDetails!.gradingId}",
        );
      }
    } catch (e) {
      debugPrint("Error storing CardGradingModel data: $e");
    }
  }

  // Regrade card method
  Future<void> regradeCard(String cardId, String imageUrl, bool isFront) async {
    try {
      // Reset progress and completion state at the start
      percentage.value = 0;
      isApiCompleted.value = false;
      update();

      // Convert image URL to base64
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        final base64Image = base64Encode(response.bodyBytes);

        await cardGradingApi(base64Image, isFront);
      } else {
        isApiCompleted.value = true;
        percentage.value = 100;
        update();
        _handleApiError(isFront, "Failed to load image for regrading.");
      }
    } catch (e) {
      debugPrint("Error in regradeCard: $e");
      isApiCompleted.value = true;
      percentage.value = 100;
      update();
      _handleApiError(isFront, "Failed to regrade card. Please try again.");
    }
  }

  // Clear all variables when leaving the screen
  void clearAllVariables() {
    _clearAllGradeVariables();
    singleCardDetails = null;

    // Mark API as completed to stop any ongoing progress
    isApiCompleted.value = true;
    percentage.value = 0;

    debugPrint("All variables cleared - screen disposed");
  }

  @override
  void onClose() {
    // Clean up when controller is disposed
    isApiCompleted.value = true;
    percentage.value = 0;
    super.onClose();
  }
}
