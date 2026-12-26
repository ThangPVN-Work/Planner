import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import 'app.dart';
import 'di/core_providers.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/app_typography.dart';

Future<void> bootstrap() async {
  AppConfig config;
  try {
    config = await AppConfig.load();
  } catch (_) {
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: Scaffold(
          backgroundColor: AppColors.canvasWarm,
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 460),
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.warmDivider),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppStrings.appKhongTheKhoiTaoCauHinhUng,
                    style: AppTypography.h3,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.appVuiLongKiemTraBienMoiTruong,
                    style: AppTypography.bodyS,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }

  Object? firebaseInitError;
  try {
    if (Firebase.apps.isEmpty) {
      final options = FirebasePublicConfig.tryFromDefines;
      if (options != null) {
        await Firebase.initializeApp(options: options);
      }
    }
  } catch (error) {
    firebaseInitError = error;
  }

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        firebaseStartupErrorProvider.overrideWithValue(firebaseInitError),
      ],
      child: const PlannerApp(),
    ),
  );
}
