import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';
import '../errors/failures.dart';

class ApiClient {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;
  bool _isRefreshing = false;

  ApiClient({
    Dio? dio,
    FlutterSecureStorage? secureStorage,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConstants.apiBaseUrl,
                connectTimeout: AppConstants.apiTimeout,
                receiveTimeout: AppConstants.apiTimeout,
                headers: {
                  'Content-Type': 'application/json',
                  'X-Source-App': 'ECOM_FLUTTER_APP',
                },
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _secureStorage.read(key: AppConstants.tokenStorageKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final path = error.requestOptions.path;
          final isAuthEndpoint =
              path.contains('/auth/login') ||
              path.contains('/auth/register') ||
              path.contains('/auth/refresh');
          if (status == 401 && !isAuthEndpoint && !_isRefreshing) {
            final refreshToken = await _secureStorage.read(key: AppConstants.refreshTokenKey);
            if (refreshToken != null && refreshToken.isNotEmpty) {
              _isRefreshing = true;
              try {
                final refreshRes = await _dio.post<Map<String, dynamic>>(
                  '/auth/refresh',
                  data: {'refreshToken': refreshToken},
                );
                final payload = refreshRes.data?['data'] as Map<String, dynamic>? ?? refreshRes.data;
                final newAccess = payload?['accessToken'] as String?;
                final newRefresh = payload?['refreshToken'] as String?;
                if (newAccess != null && newAccess.isNotEmpty) {
                  await _secureStorage.write(key: AppConstants.tokenStorageKey, value: newAccess);
                  if (newRefresh != null && newRefresh.isNotEmpty) {
                    await _secureStorage.write(key: AppConstants.refreshTokenKey, value: newRefresh);
                  }
                  error.requestOptions.headers['Authorization'] = 'Bearer $newAccess';
                  final retryRes = await _dio.fetch<dynamic>(error.requestOptions);
                  _isRefreshing = false;
                  return handler.resolve(retryRes);
                }
              } catch (_) {
                await _secureStorage.delete(key: AppConstants.tokenStorageKey);
                await _secureStorage.delete(key: AppConstants.refreshTokenKey);
              } finally {
                _isRefreshing = false;
              }
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  bool get isConfigured => AppConstants.apiBaseUrl.isNotEmpty;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get<T>(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
  }) async {
    try {
      return await _dio.post<T>(path, data: data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
  }) async {
    try {
      return await _dio.patch<T>(path, data: data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
  }) async {
    try {
      return await _dio.delete<T>(path, data: data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Failure _mapDioError(DioException e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return const NetworkFailure();
    }
    final status = e.response?.statusCode;
    final body = e.response?.data;
    final backendMsg = (body is Map ? body['message']?.toString() : null);
    if (status == 401) {
      return AuthFailure(backendMsg ?? 'Your session has expired. Please log in again.');
    }
    return ServerFailure(
      backendMsg ?? e.response?.statusMessage ?? 'Something went wrong. Please try again.',
      statusCode: status,
    );
  }
}
