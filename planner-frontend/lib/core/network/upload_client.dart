import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'api_error_mapper.dart';

/// Dedicated HTTP client for presigned R2 object uploads.
/// NEVER attaches Firebase Authorization headers or API interceptors.
final class UploadClient {
  UploadClient([Dio? dio])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(seconds: 60),
              receiveTimeout: const Duration(seconds: 30),
              followRedirects: false,
            ),
          );

  final Dio _dio;

  Future<void> putSignedBytes({
    required Uri signedUploadUrl,
    required Uint8List bytes,
    required String mimeType,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      await _dio.putUri<void>(
        signedUploadUrl,
        data: Stream<List<int>>.fromIterable([bytes]),
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: Options(
          headers: <String, Object>{
            'Content-Type': mimeType,
            'Content-Length': bytes.length,
          },
        ),
      );
    } on DioException catch (error) {
      throw ApiErrorMapper.fromDio(error);
    }
  }
}
