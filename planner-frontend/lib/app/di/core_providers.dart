import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/firebase_id_token_provider.dart';
import '../../core/auth/id_token_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/logging/app_logger.dart';
import '../../core/network/api_client.dart';
import '../../core/network/upload_client.dart';
import '../../core/platform/external_navigation_gateway.dart';
import '../../core/platform/file_selection_gateway.dart';
import '../../core/platform/google_sign_in_gateway.dart';
import '../../core/storage/preferences_store.dart';
import '../../core/storage/shared_preferences_store.dart';
import '../../core/time/clock.dart';
import '../../core/time/system_clock.dart';
import '../router/pending_destination.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError(AppStrings.appAppconfigMustBeOverriddenAtBootstrap),
);

final firebaseStartupErrorProvider = Provider<Object?>((ref) => null);

final appLoggerProvider = Provider<AppLogger>((ref) => const AppLogger());

final clockProvider = Provider<Clock>((ref) => SystemClock());

final preferencesStoreProvider = Provider<PreferencesStore>(
  (ref) => SharedPreferencesStore(),
);

final pendingDestinationStoreProvider = Provider<PendingDestinationStore>(
  (ref) => PendingDestinationStore(),
);

final googleSignInGatewayProvider = Provider<GoogleSignInGateway>(
  (ref) => GoogleSignInGateway.platform(),
);

final idTokenProvider = Provider<IdTokenProvider>(
  (ref) => FirebaseIdTokenProvider(),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    config: ref.watch(appConfigProvider),
    tokenProvider: ref.watch(idTokenProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Dedicated R2 upload HTTP client WITHOUT Firebase Authorization interceptor.
final uploadClientProvider = Provider<UploadClient>((ref) => UploadClient());

final fileSelectionGatewayProvider = Provider<FileSelectionGateway>(
  (ref) => const SystemFileSelectionGateway(),
);

final externalNavigationGatewayProvider = Provider<ExternalNavigationGateway>(
  (ref) => const UrlLauncherNavigationGateway(),
);

/// Controls whether the user explicitly activated local Demo Preview Mode
/// (clearly badged in UI, isolated from live backend repositories).
final class DemoModeNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(appConfigProvider).demoMode;

  void enableDemoPreview() => state = true;
  void disableDemoPreview() => state = false;
}

final demoModeProvider = NotifierProvider<DemoModeNotifier, bool>(
  DemoModeNotifier.new,
);

/// Persists non-sensitive UI preferences (sidebar collapse & default board view).
final class UiPreferencesState {
  const UiPreferencesState({
    this.sidebarCollapsed = false,
    this.preferredBoardView = TaskViewModes.kanban,
  });

  final bool sidebarCollapsed;
  final String preferredBoardView;

  UiPreferencesState copyWith({
    bool? sidebarCollapsed,
    String? preferredBoardView,
  }) => UiPreferencesState(
    sidebarCollapsed: sidebarCollapsed ?? this.sidebarCollapsed,
    preferredBoardView: preferredBoardView ?? this.preferredBoardView,
  );
}

final class UiPreferencesNotifier extends Notifier<UiPreferencesState> {
  static const _sidebarKey = 'ui.sidebar_collapsed';
  static const _boardViewKey = 'ui.preferred_board_view';

  @override
  UiPreferencesState build() {
    _hydrate();
    return const UiPreferencesState();
  }

  Future<void> _hydrate() async {
    try {
      final store = ref.read(preferencesStoreProvider);
      final collapsed = await store.getBool(_sidebarKey);
      final view = await store.getString(_boardViewKey);
      state = UiPreferencesState(
        sidebarCollapsed: collapsed ?? false,
        preferredBoardView:
            (view == TaskViewModes.list || view == TaskViewModes.kanban)
            ? view!
            : TaskViewModes.kanban,
      );
    } catch (_) {
      // Non-critical UI preference hydration.
    }
  }

  Future<void> toggleSidebar() => setSidebarCollapsed(!state.sidebarCollapsed);

  Future<void> setSidebarCollapsed(bool collapsed) async {
    state = state.copyWith(sidebarCollapsed: collapsed);
    try {
      await ref.read(preferencesStoreProvider).setBool(_sidebarKey, collapsed);
    } catch (_) {}
  }

  Future<void> setPreferredBoardView(String view) async {
    final normalized = view == TaskViewModes.list
        ? TaskViewModes.list
        : TaskViewModes.kanban;
    state = state.copyWith(preferredBoardView: normalized);
    try {
      await ref
          .read(preferencesStoreProvider)
          .setString(_boardViewKey, normalized);
    } catch (_) {}
  }
}

final uiPreferencesProvider =
    NotifierProvider<UiPreferencesNotifier, UiPreferencesState>(
      UiPreferencesNotifier.new,
    );
