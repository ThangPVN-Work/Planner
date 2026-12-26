import 'package:dio/dio.dart';

import '../auth/id_token_provider.dart';
import '../config/app_config.dart';
import '../time/clock.dart';
import 'api_error_mapper.dart';
import 'auth_interceptor.dart';

final class ApiClient {
  ApiClient({
    required AppConfig config,
    required IdTokenProvider tokenProvider,
    required Clock clock,
    Dio? dio,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: config.normalizedBaseUrl,
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 25),
               sendTimeout: const Duration(seconds: 25),
               responseType: ResponseType.json,
               followRedirects: false,
               headers: const {'Accept': 'application/json'},
             ),
           ) {
    _dio.interceptors.add(
      AuthInterceptor(
        allowedOrigin: config.apiBaseUrl,
        tokenProvider: tokenProvider,
        dio: _dio,
        clock: clock,
      ),
    );
  }

  final Dio _dio;

  Future<T> get<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    CancelToken? cancelToken,
  }) => _send<T>(
    'GET',
    path,
    queryParameters: queryParameters,
    cancelToken: cancelToken,
  );

  Future<T> post<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    CancelToken? cancelToken,
  }) => _send<T>(
    'POST',
    path,
    data: data,
    queryParameters: queryParameters,
    cancelToken: cancelToken,
  );

  Future<T> patch<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    CancelToken? cancelToken,
  }) => _send<T>(
    'PATCH',
    path,
    data: data,
    queryParameters: queryParameters,
    cancelToken: cancelToken,
  );

  Future<T> put<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    CancelToken? cancelToken,
  }) => _send<T>(
    'PUT',
    path,
    data: data,
    queryParameters: queryParameters,
    cancelToken: cancelToken,
  );

  Future<T> delete<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    CancelToken? cancelToken,
  }) => _send<T>(
    'DELETE',
    path,
    data: data,
    queryParameters: queryParameters,
    cancelToken: cancelToken,
  );

  Future<T> _send<T>(
    String method,
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.request<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(method: method),
      );
      return response.data as T;
    } on DioException catch (error) {
      throw ApiErrorMapper.fromDio(error);
    }
  }
}
