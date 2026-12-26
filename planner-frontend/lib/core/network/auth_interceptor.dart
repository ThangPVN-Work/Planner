import 'package:dio/dio.dart';

import '../auth/id_token_provider.dart';
import '../time/clock.dart';
import 'request_context.dart';

final class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.allowedOrigin,
    required this.tokenProvider,
    required this.dio,
    required this.clock,
  });

  final Uri allowedOrigin;
  final IdTokenProvider tokenProvider;
  final Dio dio;
  final Clock clock;

  static const Map<String, int> _months = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  bool _isAllowedTarget(Uri uri) =>
      uri.scheme == allowedOrigin.scheme &&
      uri.host == allowedOrigin.host &&
      uri.port == allowedOrigin.port;

  bool _isSafeRetryMethod(String method) {
    final upper = method.toUpperCase();
    return upper == 'GET' || upper == 'HEAD';
  }

  DateTime? _tryParseHttpDate(String raw) {
    final direct = DateTime.tryParse(raw);
    if (direct != null) return direct.toUtc();
    // RFC 1123: Wed, 03 Dec 2026 10:05:00 GMT
    final match = RegExp(
      r'^[A-Za-z]{3},\s+(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{2}):(\d{2}):(\d{2})\s+GMT$',
    ).firstMatch(raw.trim());
    if (match == null) return null;
    final day = int.tryParse(match.group(1)!);
    final month = _months[match.group(2)!.toLowerCase()];
    final year = int.tryParse(match.group(3)!);
    final hour = int.tryParse(match.group(4)!);
    final minute = int.tryParse(match.group(5)!);
    final second = int.tryParse(match.group(6)!);
    if (day == null ||
        month == null ||
        year == null ||
        hour == null ||
        minute == null ||
        second == null) {
      return null;
    }
    return DateTime.utc(year, month, day, hour, minute, second);
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['X-Correlation-Id'] = RequestContext.nextCorrelationId();
    options.followRedirects = false;

    if (_isAllowedTarget(options.uri)) {
      final token = await tokenProvider.getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } else {
      options.headers.remove('Authorization');
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final dateHeader = response.headers.value('date');
    if (dateHeader != null) {
      final parsed = _tryParseHttpDate(dateHeader);
      if (parsed != null) {
        clock.updateServerTime(parsed);
      }
    }
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final alreadyRetried = request.extra['auth_retried'] == true;
    if (err.response?.statusCode == 401 &&
        !alreadyRetried &&
        _isAllowedTarget(request.uri) &&
        _isSafeRetryMethod(request.method)) {
      try {
        final refreshed = await tokenProvider.getToken(forceRefresh: true);
        if (refreshed != null && refreshed.isNotEmpty) {
          request.extra['auth_retried'] = true;
          request.headers['Authorization'] = 'Bearer $refreshed';
          final retriedResponse = await dio.fetch<Object?>(request);
          handler.resolve(retriedResponse);
          return;
        }
      } catch (_) {
        // Fall through to original error.
      }
    }
    handler.next(err);
  }
}
