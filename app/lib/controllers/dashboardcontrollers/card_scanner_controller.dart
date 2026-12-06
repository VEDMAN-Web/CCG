import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../pages/dashboard/pages/cardscanning/handlers/camera_stream_capture.dart';

/// Drives the live card scanner screen: camera lifecycle, ML Kit detection,
/// accelerometer-based spirit level, and capture gating.
///
/// All long-lived resources (camera, detector, sensor stream) are owned here
/// so the page widget can stay focused on layout/UX.
class CardScannerController extends GetxController {
  // ── Capture gating thresholds ─────────────────────────────────────
  /// Degrees from center where bubble is "in the middle" (can capture).
  static const double centerZoneDeg = 4.0;

  /// At this tilt (per axis / flatness) color is fully red.
  static const double levelRedAtDeg = 16.0;

  /// Capture only in the green zone (0 = perfect … 1 = red).
  static const double captureMaxScore = 0.22;

  // ── Camera ────────────────────────────────────────────────────────
  CameraController? cameraController;
  ObjectDetector? _objectDetector;

  bool _isProcessing = false;
  bool _isCapturing = false;
  bool _isResumingStream = false;
  int? _lastProcessTime;

  /// Latest preview frame — snapshotted on tap so capture matches what the user saw.
  BufferedCameraFrame? _latestFrame;

  bool get isCapturing => _isCapturing;

  // ── ML Kit detection state ────────────────────────────────────────
  DetectedObject? detectedObject;
  Size? imageSize;
  InputImageRotation? rotation;

  // ── Sensor / level ────────────────────────────────────────────────
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  double rollDeg = 0;
  double pitchDeg = 0;
  double flatTiltDeg = 0;

  bool isRollCentered = false;
  bool isPitchCentered = false;
  bool showSpiritLevel = true;

  double get rollScore => (rollDeg.abs() / levelRedAtDeg).clamp(0.0, 1.0);

  double get pitchScore => (pitchDeg.abs() / levelRedAtDeg).clamp(0.0, 1.0);

  double get flatScore => (flatTiltDeg / levelRedAtDeg).clamp(0.0, 1.0);

  /// Worst-axis alignment (drives frame color + capture gate).
  double get levelScore => math.max(rollScore, math.max(pitchScore, flatScore));

  bool get isBubbleCentered => isRollCentered && isPitchCentered;

  bool get isDeviceLevel => isBubbleCentered && levelScore <= captureMaxScore;

  bool get canCapture => detectedObject != null && isDeviceLevel;

  // ── Init ──────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _startSensorTracking();
    initializeCamera();
  }

  @override
  void onClose() {
    _accelerometerSubscription?.cancel();
    final c = cameraController;
    if (c != null) {
      if (c.value.isStreamingImages) c.stopImageStream().catchError((_) {});
      c.dispose();
    }
    _objectDetector?.close();
    super.onClose();
  }

  void _startSensorTracking() {
    _accelerometerSubscription = accelerometerEventStream().listen((event) {
      final x = event.x;
      final y = event.y;
      final z = event.z;

      // Z-axis tilt: 0° = perfectly flat, 90° = vertical
      final magnitude = math.sqrt(x * x + y * y + z * z);
      final tilt =
          magnitude > 0
              ? math.acos((z / magnitude).clamp(-1.0, 1.0)) * (180 / math.pi)
              : 0.0;

      // On Android, X goes right, Y goes up, Z goes toward user.
      // Roll = left-right tilt, Pitch = forward-back tilt.
      final roll = math.atan2(x, z) * (180 / math.pi);
      final pitch = math.atan2(y, z) * (180 / math.pi);

      rollDeg = -roll;
      pitchDeg = pitch;
      flatTiltDeg = tilt;
      isRollCentered = roll.abs() <= centerZoneDeg;
      isPitchCentered = pitch.abs() <= centerZoneDeg;
      update();
    });
  }

  Future<void> initializeCamera() async {
    try {
      final cameras = await availableCameras();
      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );

      // Medium preset keeps the image stream fast enough for real-time ML Kit.
      cameraController = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup:
            Platform.isAndroid
                ? ImageFormatGroup.nv21
                : ImageFormatGroup.bgra8888,
      );

      await cameraController!.initialize();
      await cameraController!.setFlashMode(FlashMode.off);
      await cameraController!.lockCaptureOrientation(
        DeviceOrientation.portraitUp,
      );

      _objectDetector = ObjectDetector(
        options: ObjectDetectorOptions(
          mode: DetectionMode.stream,
          classifyObjects: false,
          multipleObjects: false,
        ),
      );

      await cameraController!.startImageStream(_processCameraImage);
      update();
    } catch (e) {
      debugPrint('Camera init: $e');
    }
  }

  Future<void> _processCameraImage(CameraImage image) async {
    // Keep the freshest preview frame for instant capture on button tap.
    if (!_isCapturing) {
      _latestFrame = BufferedCameraFrame.fromCameraImage(image);
    }

    // Still run ML Kit while tilted so the user sees the box; only the
    // capture button is gated by the level state.
    if (_isProcessing || _isCapturing) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    if (_lastProcessTime != null && now - _lastProcessTime! < 100) return;
    _lastProcessTime = now;

    _isProcessing = true;
    try {
      final inputImage = _inputImageFromCameraImage(image);
      if (inputImage == null) {
        _isProcessing = false;
        return;
      }

      final detector = _objectDetector;
      if (detector == null) {
        _isProcessing = false;
        return;
      }
      final objects = await detector.processImage(inputImage);

      final rot =
          inputImage.metadata?.rotation ?? InputImageRotation.rotation0deg;
      final sz = inputImage.metadata?.size ?? Size.zero;
      // ML Kit boxes are in upright (rotated) coords — same space as overlay.
      final detectionSize = (rot == InputImageRotation.rotation90deg ||
              rot == InputImageRotation.rotation270deg)
          ? Size(sz.height, sz.width)
          : sz;

      DetectedObject? bestCard;
      for (final obj in objects) {
        if (_isCard(obj.boundingBox, detectionSize)) {
          if (bestCard == null ||
              obj.boundingBox.width * obj.boundingBox.height >
                  bestCard.boundingBox.width * bestCard.boundingBox.height) {
            bestCard = obj;
          }
        }
      }

      detectedObject = bestCard;
      imageSize = detectionSize;
      rotation = rot;
      update();
    } catch (e) {
      debugPrint('ML Kit: $e');
    }
    _isProcessing = false;
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final camera = cameraController?.description;
    if (camera == null) return null;
    final imageRotation =
        InputImageRotationValue.fromRawValue(camera.sensorOrientation) ??
            InputImageRotation.rotation0deg;
    final inputImageFormat =
        InputImageFormatValue.fromRawValue(image.format.raw) ??
            InputImageFormat.nv21;
    return InputImage.fromBytes(
      bytes: image.planes.first.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: imageRotation,
        format: inputImageFormat,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  bool _isCard(Rect rect, Size imageSize) {
    final w = rect.width;
    final h = rect.height;
    if (w > h) return false;

    final ratio = w / h;
    if (ratio < 0.55 || ratio > 0.88) return false;
    if (w < 100 || h < 150) return false;

    final dx = (rect.center.dx - imageSize.width / 2).abs();
    final dy = (rect.center.dy - imageSize.height / 2).abs();
    if (dx > 240 || dy > 240) return false;

    return true;
  }

  void toggleSpiritLevel() {
    showSpiritLevel = !showSpiritLevel;
    update();
  }

  /// Saves the buffered preview frame at tap time (matches on-screen preview).
  /// Never uses [takePicture] — that captures a later sensor frame after delay.
  Future<({XFile file, Rect? detectedRect, Size? streamSize})?> captureImage()
      async {

        if (detectedObject == null || imageSize == null) return null;
        if (!isBubbleCentered || !isDeviceLevel) return null;
    if (_isCapturing ||
        cameraController == null ||
        !cameraController!.value.isInitialized) {
      return null;
    }

    final currentRect = detectedObject?.boundingBox;
    final currentStreamSize = imageSize;

    // Block stream updates before cloning so tap-time frame cannot be replaced.
    _isCapturing = true;
    final frozenFrame = _latestFrame?.clone();

    if (frozenFrame == null) {
      _isCapturing = false;
      debugPrint('Capture: no stream frame buffered yet');
      return null;
    }

    update();

    try {
      final camera = cameraController!;
      final sensorOrientation = camera.description.sensorOrientation;

      // Stop the camera pipeline first — before any encoding work.
      if (camera.value.isStreamingImages) {
        await camera.stopImageStream();
      }

      final file = await CameraStreamCapture.saveFrameAsJpeg(
        frame: frozenFrame,
        sensorOrientation: sensorOrientation,
      );
      if (file == null) {
        debugPrint('Capture: stream frame JPEG encode failed');
        return null;
      }

      return (
        file: XFile(file.path),
        detectedRect: currentRect,
        streamSize: currentStreamSize,
      );
    } catch (e, st) {
      debugPrint('Capture: $e\n$st');
      return null;
    } finally {
      _isCapturing = false;
    }
  }

  Future<void> resumeStream() async {
    if (_isResumingStream) return;
    final c = cameraController;
    if (c == null || !c.value.isInitialized) {
      _isCapturing = false;
      detectedObject = null;
      update();
      return;
    }
    if (c.value.isStreamingImages) {
      _isCapturing = false;
      update();
      return;
    }
    _isResumingStream = true;
    try {
      _isCapturing = false;
      detectedObject = null;
      update();
      await c.setFlashMode(FlashMode.off);
      if (!c.value.isInitialized) return;
      await c.startImageStream(_processCameraImage);
    } catch (e) {
      debugPrint('Resume stream: $e');
      await _reinitializeCamera();
    } finally {
      _isResumingStream = false;
    }
  }

  Future<void> _reinitializeCamera() async {
    final old = cameraController;
    cameraController = null;
    try {
      if (old != null) {
        if (old.value.isStreamingImages) await old.stopImageStream();
        await old.dispose();
      }
    } catch (e) {
      debugPrint('Dispose: $e');
    }
    try {
      final cameras = await availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      cameraController = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await cameraController!.initialize();
      await cameraController!.setFlashMode(FlashMode.off);
      await cameraController!.lockCaptureOrientation(
        DeviceOrientation.portraitUp,
      );
      await cameraController!.startImageStream(_processCameraImage);
      update();
    } catch (e) {
      debugPrint('Reinit: $e');
    }
  }

  /// Green (perfect) → yellow (drifting) → red (too far off).
  static Color levelColorFromScore(double score) {
    const green = Color(0xFF32FF32);
    const yellow = Color(0xFFFFEB3B);
    const red = Color(0xFFFF5252);
    final s = score.clamp(0.0, 1.0);
    if (s <= 0.5) {
      return Color.lerp(green, yellow, s * 2)!;
    }
    return Color.lerp(yellow, red, (s - 0.5) * 2)!;
  }
}
