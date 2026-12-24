import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
    final status = e.response?.statusCode;
    final body = e.response?.data;
    final requestId = e.response?.headers.value('x-request-id');
    final backendMsg = body is Map ? body['message']?.toString().trim() : null;

    if (kDebugMode) {
      debugPrint(
        '[API ERROR] ${e.requestOptions.method} ${e.requestOptions.path} '
        'type=${e.type.name} status=${status ?? 'none'} '
        'requestId=${requestId ?? 'none'}',
      );
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const NetworkFailure('Server is taking too long to respond. Please try again.');
    }
    if (e.type == DioExceptionType.badCertificate) {
      return const NetworkFailure('Secure connection failed. Please try again later.');
    }
    if (e.type == DioExceptionType.connectionError ||
        (e.type == DioExceptionType.unknown && e.error is SocketException)) {
      return const NetworkFailure('Check your internet connection and try again.');
    }
    if (e.type == DioExceptionType.unknown && e.error is HandshakeException) {
      return const NetworkFailure('Secure connection failed. Please try again later.');
    }
    if (status == 400) {
      return ValidationFailure(
        (backendMsg != null && backendMsg.isNotEmpty)
            ? backendMsg
            : 'Please check your details and try again.',
      );
    }
    if (status == 401) {
      return AuthFailure(
        (backendMsg != null && backendMsg.isNotEmpty)
            ? backendMsg
            : 'Your session has expired. Please log in again.',
      );
    }
    if (status == 409) {
      return ValidationFailure(
        (backendMsg != null && backendMsg.isNotEmpty)
            ? backendMsg
            : 'An account with this email or mobile number already exists.',
      );
    }
    if (status != null && status >= 500) {
      return ServerFailure(
        'Server error. Please try again later.',
        statusCode: status,
      );
    }
    return ServerFailure(
      (backendMsg != null && backendMsg.isNotEmpty)
          ? backendMsg
          : (e.response?.statusMessage ?? 'Something went wrong. Please try again.'),
      statusCode: status,
    );
  }
}
