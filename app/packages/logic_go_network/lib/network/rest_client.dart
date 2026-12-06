import 'package:dio/dio.dart';

import 'api_type.dart';

/// Thin wrapper over Dio. Never throws for HTTP or network errors: it always
/// returns a Response whose `data` is a JSON map with `status` and `message`,
/// so callers can parse it the same way as a normal reply.
class RestClient {
  final Dio _dio;
  String token;

  RestClient({
    required String baseUrl,
    this.token = '',
    int connectionTO = 30000,
    int receiveTO = 30000,
  }) : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: Duration(milliseconds: connectionTO),
          receiveTimeout: Duration(milliseconds: receiveTO),
          validateStatus: (_) => true,
        ));

  Future<Response> get(APIType type, {required String path, Map<String, dynamic>? headers, Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: query, options: Options(headers: headers)), path);

  Future<Response> post(APIType type, dynamic data, {required String path, Map<String, dynamic>? headers}) =>
      _send(() => _dio.post(path, data: data, options: Options(headers: headers)), path);

  Future<Response> put(APIType type, dynamic data, {required String path, Map<String, dynamic>? headers}) =>
      _send(() => _dio.put(path, data: data, options: Options(headers: headers)), path);

  Future<Response> patch(APIType type, dynamic data, {required String path, Map<String, dynamic>? headers}) =>
      _send(() => _dio.patch(path, data: data, options: Options(headers: headers)), path);

  Future<Response> delete(APIType type, {required String path, Map<String, dynamic>? headers, dynamic data}) =>
      _send(() => _dio.delete(path, data: data, options: Options(headers: headers)), path);

  Future<Response> postFormData(APIType type, Map<String, dynamic> body, {required String path, Map<String, dynamic>? headers}) =>
      _send(() => _dio.post(path, data: FormData.fromMap(body), options: Options(headers: headers)), path);

  Future<Response> putFormData(APIType type, Map<String, dynamic> body, {required String path, Map<String, dynamic>? headers}) =>
      _send(() => _dio.put(path, data: FormData.fromMap(body), options: Options(headers: headers)), path);

  Future<Response> _send(Future<Response> Function() call, String path) async {
    try {
      final res = await call();
      if (res.data is Map) return res;
      return Response(
        requestOptions: res.requestOptions,
        statusCode: res.statusCode,
        data: {'status': false, 'message': 'Unexpected server reply (${res.statusCode})', 'body': null},
      );
    } on DioException catch (e) {
      final offline = e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout;
      return Response(
        requestOptions: e.requestOptions,
        statusCode: e.response?.statusCode ?? 0,
        data: {
          'status': false,
          'message': offline ? 'No internet connection. Please try again.' : 'Something went wrong. Please try again.',
          'body': null,
        },
      );
    }
  }
}
