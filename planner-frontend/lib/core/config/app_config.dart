import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';

import 'app_environment.dart';

final class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    this.demoMode = false,
  });

  final AppEnvironment environment;
  final Uri apiBaseUrl;
  final bool demoMode;

  String get normalizedBaseUrl {
    final raw = apiBaseUrl.toString();
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  factory AppConfig.parse({
    required String environment,
    required String rawBaseUrl,
    bool demoMode = false,
  }) {
    final env = AppEnvironment.parse(environment);
    final trimmed = rawBaseUrl.trim();
    final normalized = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    final uri = Uri.tryParse(normalized);
    if (uri == null ||
        !uri.hasAuthority ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !uri.path.endsWith('/api/v1')) {
      throw const FormatException(AppStrings.appApiBaseUrlMustBeAnAbsolute);
    }
    if (!env.isDevelopment && uri.scheme != 'https') {
      throw const FormatException(
        AppStrings.appHttpsIsRequiredForNonDevelopmentEnvironments,
      );
    }
    return AppConfig(environment: env, apiBaseUrl: uri, demoMode: demoMode);
  }

  static Future<AppConfig> load() async {
    const defineEnv = String.fromEnvironment('APP_ENV');
    const defineUrl = String.fromEnvironment('API_BASE_URL');
    const demoFlag = bool.fromEnvironment('DEMO_MODE');

    if (defineEnv.isNotEmpty && defineUrl.isNotEmpty) {
      return AppConfig.parse(
        environment: defineEnv,
        rawBaseUrl: defineUrl,
        demoMode: demoFlag,
      );
    }

    final targetEnv = defineEnv.isNotEmpty ? defineEnv : 'development';
    final raw = await rootBundle.loadString('config/$targetEnv.json');
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException(AppStrings.appConfigJsonMustBeAnObject);
    }
    final map = Map<String, Object?>.from(decoded);
    final envValue = defineEnv.isNotEmpty
        ? defineEnv
        : (map['APP_ENV']?.toString() ?? targetEnv);
    final urlValue = defineUrl.isNotEmpty
        ? defineUrl
        : (map['API_BASE_URL'] ?? map['apiBaseUrl'])?.toString() ?? '';
    return AppConfig.parse(
      environment: envValue,
      rawBaseUrl: urlValue,
      demoMode: demoFlag,
    );
  }
}

abstract final class FirebasePublicConfig {
  static FirebaseOptions? get tryFromDefines {
    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const appId = String.fromEnvironment('FIREBASE_APP_ID');
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const messagingSenderId = String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
    );
    if ([
      apiKey,
      appId,
      projectId,
      messagingSenderId,
    ].any((item) => item.trim().isEmpty)) {
      return null;
    }
    const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
    const storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      authDomain: authDomain.isEmpty ? null : authDomain,
      storageBucket: storageBucket.isEmpty ? null : storageBucket,
    );
  }
}
