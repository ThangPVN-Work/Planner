import 'package:planner_frontend/core/l10n/app_strings.dart';

enum AppEnvironment {
  development('development'),
  staging('staging'),
  production('production');

  const AppEnvironment(this.value);
  final String value;

  bool get isDevelopment => this == AppEnvironment.development;

  static AppEnvironment parse(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final env in AppEnvironment.values) {
      if (env.value == normalized) return env;
    }
    throw FormatException(AppStrings.appInvalidAppEnv(raw));
  }
}
