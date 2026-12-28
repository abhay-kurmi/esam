import 'package:dio/dio.dart';
import '../router/app_router.dart';
import '../storage/token_storage.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class EsamApiClient {
  final TokenStorage storage;
  late final Dio _dio;

  EsamApiClient(this.storage) {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 45),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.baseUrl = await storage.getApiBaseUrl();
          final token = await storage.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          if (err.response?.statusCode == 401 && !err.requestOptions.path.contains('/auth/')) {
            final refreshed = await _tryRefresh();
            if (refreshed) {
              final token = await storage.getAccessToken();
              err.requestOptions.headers['Authorization'] = 'Bearer $token';
              final retryResp = await _dio.fetch(err.requestOptions);
              return handler.resolve(retryResp);
            } else {
              esamRouter.go('/auth');
            }
          }
          handler.next(err);
        },
      ),
    );
  }

  Future<bool> _tryRefresh() async {
    final refresh = await storage.getRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final baseUrl = await storage.getApiBaseUrl();
      final resp = await Dio().post('$baseUrl/auth/refresh', data: {'refresh_token': refresh});
      await storage.saveTokens(resp.data['access_token'], resp.data['refresh_token']);
      return true;
    } catch (_) {
      await storage.clearTokens();
      return false;
    }
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    try {
      final res = await _dio.get(path, queryParameters: query);
      return res.data;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<dynamic> post(String path, {dynamic data}) async {
    try {
      final res = await _dio.post(path, data: data);
      return res.data;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<dynamic> patch(String path, {dynamic data}) async {
    try {
      final res = await _dio.patch(path, data: data);
      return res.data;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> delete(String path) async {
    try {
      await _dio.delete(path);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  ApiException _mapError(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] != null) {
      final detail = data['detail'];
      if (detail is Map && detail['message'] != null) {
        return ApiException(detail['message'].toString(), e.response?.statusCode);
      }
      return ApiException(detail.toString(), e.response?.statusCode);
    }
    if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.connectionError) {
      return ApiException('Cannot reach ESAM server. Check your network or API URL in Settings.', e.response?.statusCode);
    }
    return ApiException(e.message ?? 'Unexpected network error', e.response?.statusCode);
  }
}
