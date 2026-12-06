import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../card_scanning_quality.dart';

/// Raw bytes from one camera stream frame, safe to keep after the callback returns.
class BufferedCameraFrame {
  final ImageFormatGroup formatGroup;
  final int width;
  final int height;
  final List<Uint8List> planeBytes;
  final List<int> bytesPerRow;
  final List<int?> bytesPerPixel;

  const BufferedCameraFrame({
    required this.formatGroup,
    required this.width,
    required this.height,
    required this.planeBytes,
    required this.bytesPerRow,
    required this.bytesPerPixel,
  });

  static BufferedCameraFrame fromCameraImage(CameraImage image) {
    return BufferedCameraFrame(
      formatGroup: image.format.group,
      width: image.width,
      height: image.height,
      planeBytes: image.planes.map((p) => Uint8List.fromList(p.bytes)).toList(),
      bytesPerRow: image.planes.map((p) => p.bytesPerRow).toList(),
      bytesPerPixel: image.planes.map((p) => p.bytesPerPixel).toList(),
    );
  }

  /// Deep copy at tap time so later stream callbacks cannot affect capture bytes.
  BufferedCameraFrame clone() {
    return BufferedCameraFrame(
      formatGroup: formatGroup,
      width: width,
      height: height,
      planeBytes: planeBytes.map(Uint8List.fromList).toList(growable: false),
      bytesPerRow: List<int>.from(bytesPerRow),
      bytesPerPixel: List<int?>.from(bytesPerPixel),
    );
  }
}

class _EncodeParams {
  final BufferedCameraFrame frame;
  final int sensorOrientation;

  const _EncodeParams(this.frame, this.sensorOrientation);
}

/// Converts the live camera stream frame shown in preview into a JPEG file.
abstract final class CameraStreamCapture {
  static Future<File?> saveFrameAsJpeg({
    required BufferedCameraFrame frame,
    required int sensorOrientation,
  }) async {
    try {
      final jpegBytes = await compute(
        _encodeToJpegBytes,
        _EncodeParams(frame, sensorOrientation),
      );
      if (jpegBytes == null || jpegBytes.isEmpty) return null;

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/stream_capture_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final file = File(path);
      await file.writeAsBytes(jpegBytes, flush: true);
      return file;
    } catch (e, st) {
      debugPrint('CameraStreamCapture.saveFrameAsJpeg: $e\n$st');
      return null;
    }
  }

  static Uint8List? _encodeToJpegBytes(
    _EncodeParams params, {
    int quality = CardScanningQuality.jpegQuality,
  }) {
    try {
      var decoded = _decodeFrame(params.frame);
      if (decoded == null) return null;

      decoded = _applySensorRotation(decoded, params.sensorOrientation);
      return Uint8List.fromList(img.encodeJpg(decoded, quality: quality));
    } catch (e, st) {
      debugPrint('CameraStreamCapture._encodeToJpegBytes: $e\n$st');
      return null;
    }
  }

  static img.Image? _decodeFrame(BufferedCameraFrame frame) {
    if (Platform.isIOS || frame.formatGroup == ImageFormatGroup.bgra8888) {
      return _bgraToImage(frame);
    }
    // Android with ImageFormatGroup.nv21 delivers one combined plane
    // (Y block followed by interleaved VU). This is the common case.
    if (frame.planeBytes.length == 1) {
      return _nv21SinglePlaneToImage(frame);
    }
    if (frame.planeBytes.length >= 3) {
      return _yuv420ThreePlaneToImage(frame);
    }
    if (frame.planeBytes.length >= 2) {
      return _nv21ToImage(frame);
    }
    return null;
  }

  /// Single-buffer NV21: Y plane then interleaved V,U. Used when the camera
  /// plugin is configured with [ImageFormatGroup.nv21] (Android default here).
  static img.Image _nv21SinglePlaneToImage(BufferedCameraFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final data = frame.planeBytes[0];
    final yRowStride = frame.bytesPerRow.isNotEmpty && frame.bytesPerRow[0] > 0
        ? frame.bytesPerRow[0]
        : width;
    final ySize = yRowStride * height;
    final uvRowStride = yRowStride;

    final out = img.Image(width: width, height: height);

    for (var y = 0; y < height; y++) {
      final yRow = y * yRowStride;
      final uvRow = ySize + (y >> 1) * uvRowStride;
      for (var x = 0; x < width; x++) {
        final yIndex = yRow + x;
        // NV21 stores V then U; each pair covers a 2x2 luma block.
        final uvIndex = uvRow + (x & ~1);
        if (yIndex >= data.length || uvIndex + 1 >= data.length) {
          continue;
        }
        final yValue = data[yIndex];
        final vValue = data[uvIndex];
        final uValue = data[uvIndex + 1];
        _setYuvPixel(out, x, y, yValue, uValue, vValue);
      }
    }
    return out;
  }

  static img.Image _bgraToImage(BufferedCameraFrame frame) {
    final plane = frame.planeBytes.first;
    return img.Image.fromBytes(
      width: frame.width,
      height: frame.height,
      bytes: plane.buffer,
      bytesOffset: plane.offsetInBytes,
      rowStride: frame.bytesPerRow.first,
      order: img.ChannelOrder.bgra,
    );
  }

  static img.Image _nv21ToImage(BufferedCameraFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final yBytes = frame.planeBytes[0];
    final vuBytes = frame.planeBytes[1];
    final yRowStride = frame.bytesPerRow[0];
    final vuRowStride = frame.bytesPerRow[1];
    final vuPixelStride = frame.bytesPerPixel[1] ?? 2;

    final out = img.Image(width: width, height: height);

    for (var y = 0; y < height; y++) {
      final yRow = y * yRowStride;
      final uvRow = (y >> 1) * vuRowStride;
      for (var x = 0; x < width; x++) {
        final yValue = yBytes[yRow + x];
        final uvIndex = uvRow + (x >> 1) * vuPixelStride;
        final vValue = vuBytes[uvIndex];
        final uValue = vuBytes[uvIndex + 1];
        _setYuvPixel(out, x, y, yValue, uValue, vValue);
      }
    }
    return out;
  }

  static img.Image _yuv420ThreePlaneToImage(BufferedCameraFrame frame) {
    final width = frame.width;
    final height = frame.height;
    final yBytes = frame.planeBytes[0];
    final uBytes = frame.planeBytes[1];
    final vBytes = frame.planeBytes[2];

    final yRowStride = frame.bytesPerRow[0];
    final yPixelStride = frame.bytesPerPixel[0] ?? 1;
    final uRowStride = frame.bytesPerRow[1];
    final uPixelStride = frame.bytesPerPixel[1] ?? 1;
    final vRowStride = frame.bytesPerRow[2];
    final vPixelStride = frame.bytesPerPixel[2] ?? 1;

    final out = img.Image(width: width, height: height);

    for (var y = 0; y < height; y++) {
      final yRow = y * yRowStride;
      final uvRow = (y >> 1);
      for (var x = 0; x < width; x++) {
        final yValue = yBytes[yRow + x * yPixelStride];
        final uValue = uBytes[uvRow * uRowStride + (x >> 1) * uPixelStride];
        final vValue = vBytes[uvRow * vRowStride + (x >> 1) * vPixelStride];
        _setYuvPixel(out, x, y, yValue, uValue, vValue);
      }
    }
    return out;
  }

  static void _setYuvPixel(
    img.Image out,
    int x,
    int y,
    int yValue,
    int uValue,
    int vValue,
  ) {
    final r = (yValue + 1.370705 * (vValue - 128)).round().clamp(0, 255);
    final g = (yValue - 0.337633 * (uValue - 128) - 0.698001 * (vValue - 128))
        .round()
        .clamp(0, 255);
    final b = (yValue + 1.732446 * (uValue - 128)).round().clamp(0, 255);
    out.setPixelRgb(x, y, r, g, b);
  }

  static img.Image _applySensorRotation(img.Image image, int sensorOrientation) {
    switch (sensorOrientation) {
      case 90:
        return img.copyRotate(image, angle: 90);
      case 180:
        return img.copyRotate(image, angle: 180);
      case 270:
        return img.copyRotate(image, angle: 270);
      default:
        return image;
    }
  }
}
