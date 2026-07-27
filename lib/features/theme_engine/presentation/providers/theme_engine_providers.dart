import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import '../../../../services/api/dio_provider.dart';
import '../../../../core/active_building_provider.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/debug/trace_401.dart';
import '../../../../core/debug/auth_debug.dart';
import '../../../weather/presentation/providers/building_weather_providers.dart';
import '../../../auth/models/auth_session.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../data/repositories/theme_engine_repository_impl.dart';
import '../../data/services/theme_engine_api_service.dart';
import '../../domain/entities/building_theme.dart';
import '../../domain/logic/weather_state_logic.dart';
import '../../domain/repositories/theme_engine_repository.dart';

final themeEngineApiServiceProvider = Provider<ThemeEngineApiService>((ref) {
  final dio = ref.watch(dioProvider);
  return ThemeEngineApiService(dio);
});

final themeEngineRepositoryProvider = Provider<ThemeEngineRepository>((ref) {
  return ThemeEngineRepositoryImpl(ref.watch(themeEngineApiServiceProvider));
});

final Map<String, Future<BuildingTheme?>> _buildingThemeCache = {};

void clearBuildingThemeCache(String buildingId) {
  _buildingThemeCache.remove(buildingId);
}

void clearAllBuildingThemeCache() {
  _buildingThemeCache.clear();
}

final buildingThemesProvider = FutureProvider.autoDispose<List<BuildingTheme>>((
  ref,
) async {
  final repository = ref.watch(themeEngineRepositoryProvider);
  return repository.fetchThemes();
});

final buildingThemeProvider = FutureProvider.autoDispose<BuildingTheme?>((
  ref,
) async {
  ref.listen<AsyncValue<bool>>(connectivityOnlineProvider, (previous, next) {
    if (previous?.value == false && next.value == true) {
      final buildingId = ref.read(activeBuildingIdProvider);
      if (buildingId != null && buildingId.isNotEmpty) {
        clearBuildingThemeCache(buildingId);
        ref.invalidateSelf();
      }
    }
  });

  final auth = ref.watch(authProvider);
  final buildingId = ref.watch(activeBuildingIdProvider);
  if (!auth.isAuthenticated) {
    _logThemeLifecycle(
      auth: auth.status,
      tokenPresent: false,
      buildingPresent: buildingId?.isNotEmpty == true,
      requestStarted: false,
      retryReason: auth.isLoading ? 'auth_not_ready' : 'unauthenticated',
    );
    return null;
  }
  if (buildingId == null || buildingId.isEmpty) {
    _logThemeLifecycle(
      auth: auth.status,
      tokenPresent: false,
      buildingPresent: false,
      requestStarted: false,
      retryReason: 'no_active_building',
    );
    return null;
  }

  final token = await ref.read(tokenStorageProvider).readToken();
  if (token?.isNotEmpty != true) {
    _logThemeLifecycle(
      auth: auth.status,
      tokenPresent: false,
      buildingPresent: true,
      requestStarted: false,
      retryReason: 'sanctum_token_not_restored',
    );
    return null;
  }

  final cached = _buildingThemeCache[buildingId];
  if (cached != null) return cached;

  _logThemeLifecycle(
    auth: auth.status,
    tokenPresent: true,
    buildingPresent: true,
    requestStarted: true,
  );
  final repository = ref.watch(themeEngineRepositoryProvider);
  final request = repository.fetchThemeForBuilding(buildingId);
  _buildingThemeCache[buildingId] = request;
  try {
    return await request;
  } on DioException catch (error, stackTrace) {
    _buildingThemeCache.remove(buildingId);
    _logThemeLifecycle(
      auth: auth.status,
      tokenPresent: true,
      buildingPresent: true,
      requestStarted: true,
      responseStatus: error.response?.statusCode,
      retryReason: error.response?.statusCode == 401
          ? 'session_unauthorized'
          : null,
    );
    logDioException(error, stackTrace);
    log401Trace('buildingThemeProvider', error, stackTrace: stackTrace);
    rethrow;
  }
});

void _logThemeLifecycle({
  required AuthStatus auth,
  required bool tokenPresent,
  required bool buildingPresent,
  required bool requestStarted,
  int? responseStatus,
  String? retryReason,
}) {
  if (!kDebugMode) return;
  debugPrint(
    '[THEME_LIFECYCLE] auth=${auth.name} '
    'sanctumTokenPresent=$tokenPresent '
    'activeBuildingPresent=$buildingPresent '
    'requestStarted=$requestStarted '
    'responseStatus=${responseStatus ?? '-'} '
    'retryReason=${retryReason ?? '-'}',
  );
}

class ThemeLifecycleObserver extends ConsumerStatefulWidget {
  const ThemeLifecycleObserver({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ThemeLifecycleObserver> createState() =>
      _ThemeLifecycleObserverState();
}

class _ThemeLifecycleObserverState extends ConsumerState<ThemeLifecycleObserver>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(_refreshThemeAfterResume());
  }

  Future<void> _refreshThemeAfterResume() async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) return;

    await ref.read(authProvider.notifier).refreshSession();
    final buildingId = ref.read(activeBuildingIdProvider);
    if (buildingId == null || buildingId.isEmpty) return;
    clearBuildingThemeCache(buildingId);
    ref.invalidate(buildingThemeProvider);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

final selectedThemeIdProvider = StateProvider<int?>((ref) => null);

final weatherOverrideProvider = StateProvider<ThemeWeatherState>(
  (ref) => ThemeWeatherState.clear,
);

final _clockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  await for (final tick in Stream.periodic(const Duration(minutes: 1))) {
    if (tick < 0) continue;
    yield DateTime.now();
  }
});

final currentTimeStateProvider = Provider.autoDispose<ThemeTimeState>((ref) {
  final now = ref.watch(_clockProvider).value ?? DateTime.now();
  return timeStateFromDate(now);
});

final currentVisualContextProvider = Provider.autoDispose<ThemeVisualContext>((
  ref,
) {
  final weatherOverride = ref.watch(weatherOverrideProvider);
  final now = ref.watch(_clockProvider).value ?? DateTime.now();
  final liveWeather = ref.watch(buildingWeatherProvider).value;

  if (liveWeather != null) {
    return WeatherThemeResolver().resolve(weather: liveWeather, now: now);
  }

  return ThemeVisualContext(
    weather: weatherOverride,
    time: timeStateFromDate(now),
  );
});

class ThemeAssignmentController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> assignTheme({
    required String buildingId,
    required int themeId,
  }) async {
    state = const AsyncLoading<void>();
    final repository = ref.read(themeEngineRepositoryProvider);
    state = await AsyncValue.guard(() async {
      await repository.assignThemeToBuilding(
        buildingId: buildingId,
        themeId: themeId,
      );
      ref.read(selectedThemeIdProvider.notifier).state = themeId;
      clearBuildingThemeCache(buildingId);
      ref.invalidate(buildingThemesProvider);
    });
  }
}

final themeAssignmentControllerProvider =
    AutoDisposeAsyncNotifierProvider<ThemeAssignmentController, void>(
      ThemeAssignmentController.new,
    );

BuildingTheme? pickThemeBySelection(
  List<BuildingTheme> themes,
  int? selectedThemeId,
) {
  if (themes.isEmpty) return null;
  if (selectedThemeId == null) return themes.first;
  return themes.where((t) => t.id == selectedThemeId).firstOrNull ??
      themes.first;
}
