import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api/dio_provider.dart';
import '../../../../core/active_building_provider.dart';
import '../../../../core/debug/trace_401.dart';
import '../../../../core/debug/auth_debug.dart';
import '../../data/repositories/building_weather_repository_impl.dart';
import '../../data/services/building_weather_api_service.dart';
import '../../domain/entities/building_weather.dart';
import '../../domain/repositories/building_weather_repository.dart';

final buildingWeatherApiServiceProvider = Provider<BuildingWeatherApiService>((
  ref,
) {
  final dio = ref.watch(dioProvider);
  return BuildingWeatherApiService(dio);
});

final buildingWeatherRepositoryProvider = Provider<BuildingWeatherRepository>((
  ref,
) {
  return BuildingWeatherRepositoryImpl(
    ref.watch(buildingWeatherApiServiceProvider),
  );
});

final buildingWeatherProvider = FutureProvider.autoDispose<BuildingWeather?>((
  ref,
) async {
  final buildingId = ref.watch(activeBuildingIdProvider);
  if (buildingId == null) {
    return null;
  }

  final repository = ref.watch(buildingWeatherRepositoryProvider);
  try {
    final weather = await repository.fetchForBuilding(buildingId);
    if (kDebugMode) {
      debugPrint(
        '[buildingWeatherProvider] buildingId=$buildingId '
        'weather=${weather == null ? 'null' : 'temperature=${weather.temperatureC}, condition=${weather.condition}, updatedAt=${weather.updatedAt?.toIso8601String()}'}',
      );
    }
    return weather;
  } on DioException catch (error, stackTrace) {
    logDioException(error, stackTrace);
    log401Trace('buildingWeatherProvider', error, stackTrace: stackTrace);
    rethrow;
  }
});
