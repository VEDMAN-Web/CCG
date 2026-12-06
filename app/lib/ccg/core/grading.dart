import 'dart:convert';
import 'dart:io';

import 'package:card_centering/apptheme/app_constants.dart' show apiKey, gradingUrl;
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import 'api.dart' show ApiError;
import 'models.dart';

/// AI grading of a card photo (Ximilar card grader).
class Grader {
  Grader._();

  /// Grades one side. Throws [ApiError] with a readable message.
  static Future<SideGrade> gradeSide(File photo) async {
    final b64 = base64Encode(await _shrink(photo));
    http.Response res;
    try {
      res = await http
          .post(
            Uri.parse(gradingUrl),
            headers: {'Content-Type': 'application/json', 'Authorization': 'Token $apiKey'},
            body: jsonEncode({
              'records': [
                {'_base64': b64}
              ]
            }),
          )
          .timeout(const Duration(seconds: 75));
    } on SocketException {
      throw ApiError("No internet connection. Connect and try again.");
    } catch (_) {
      throw ApiError('Grading took too long. Please try again.');
    }

    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {}
    final records = (body['records'] as List?) ?? const [];
    final rec = records.isNotEmpty ? (records.first as Map).cast<String, dynamic>() : <String, dynamic>{};
    final status = (rec['_status'] as Map?)?['code'];
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw ApiError('Grading service is not available right now. Please try later.');
    }
    if (status != null && status != 200) {
      throw ApiError("We couldn't find a card in this photo. Place the card flat on a plain background, fill the frame and try again.");
    }
    if (res.statusCode != 200 || rec.isEmpty) {
      throw ApiError('Grading failed. Please try again.');
    }
    final grade = SideGrade.fromXimilar(rec);
    if (grade.isEmpty) {
      throw ApiError("We couldn't read this card clearly. Try again with better light.");
    }
    return grade;
  }

  /// Keeps uploads fast: longest side at most 1600 px, JPEG.
  static Future<List<int>> _shrink(File f) async {
    final bytes = await f.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return bytes;
    final longest = decoded.width > decoded.height ? decoded.width : decoded.height;
    if (longest <= 1600) return img.encodeJpg(decoded, quality: 90);
    final resized = decoded.width >= decoded.height
        ? img.copyResize(decoded, width: 1600)
        : img.copyResize(decoded, height: 1600);
    return img.encodeJpg(resized, quality: 90);
  }

  // ---- Grade estimates per company --------------------------------------
  //
  // Each company caps the grade by centering (worst axis, front and back).
  // The likely grade is the lower of that cap and the AI condition grade.

  static const _caps = <String, List<(double, double, double)>>{
    // (grade, worst front %, worst back %): the smaller side must be at least this.
    'PSA': [(10, 45, 25), (9, 40, 10), (8, 35, 10), (7, 30, 10), (6, 20, 10), (5, 15, 10), (4, 15, 10)],
    'BGS': [(10, 50, 45), (9.5, 45, 40), (9, 40, 20), (8.5, 35, 10), (8, 30, 5), (7, 25, 5)],
    'CGC': [(10, 45, 25), (9, 40, 10), (8, 35, 10), (7, 30, 10), (6, 25, 10)],
    'SGC': [(10, 45, 30), (9, 40, 10), (8, 35, 10), (7, 30, 10), (6, 25, 10)],
  };

  static double _worst(SideGrade s) {
    final a = s.leftRight == null ? 50.0 : (s.leftRight!.a < s.leftRight!.b ? s.leftRight!.a : s.leftRight!.b);
    final b = s.topBottom == null ? 50.0 : (s.topBottom!.a < s.topBottom!.b ? s.topBottom!.a : s.topBottom!.b);
    return a < b ? a : b;
  }

  static double _cap(String company, double front, double back) {
    for (final (g, f, b) in _caps[company]!) {
      if (front >= f && back >= b) return g;
    }
    return 3;
  }

  static double _onScale(String company, double g) {
    // PSA / CGC / SGC use whole grades (PSA has no 9.5); BGS uses halves.
    if (company == 'BGS') return (g * 2).floorToDouble() / 2;
    return g.floorToDouble();
  }

  static Estimates estimate(SideGrade front, SideGrade back) {
    final fw = _worst(front);
    final bw = back.isEmpty ? 50.0 : _worst(back);
    final ai = [front.overall, back.overall].whereType<double>().fold<double?>(null, (m, v) => m == null || v < m ? v : m);
    final out = <String, String>{};
    for (final company in _caps.keys) {
      var g = _cap(company, fw, bw);
      if (ai != null && ai < g) g = _onScale(company, ai);
      out[company] = g == g.roundToDouble() ? g.toStringAsFixed(0) : g.toStringAsFixed(1);
    }
    return Estimates(out);
  }
}
