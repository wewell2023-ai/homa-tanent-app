import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/api_response.dart';
import '../../../../core/debug/trace_401.dart';
import '../../../../core/debug/auth_debug.dart';
import '../models/building_weather_dto.dart';

class BuildingWeatherApiService {
  BuildingWeatherApiService(this._dio);

  final Dio _dio;

  Future<BuildingWeatherDto?> fetchForBuilding(String buildingId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/buildings/$buildingId/weather',
      );
      final payload = apiPayload(response.data);
      if (payload == null) {
        if (kDebugMode) {
          debugPrint(
            '[WeatherApiService] buildingId=$buildingId response=${response.data}',
          );
        }
        return null;
      }

      final dto = BuildingWeatherDto.fromJson(payload);

      if (kDebugMode) {
        debugPrint(
          '[WeatherApiService] buildingId=$buildingId '
          'response=${response.data} '
          'temperature_c=${dto.temperatureC} '
          'condition=${dto.condition} '
          'condition_code=${dto.conditionCode} '
          'is_day=${dto.isDay} '
          'updated_at=${dto.updatedAt}',
        );
      }

      return dto;
    } on DioException catch (error, stackTrace) {
      if (error.response?.statusCode == 404) {
        return null;
      }
      logDioException(error, stackTrace);
      log401Trace(
        'BuildingWeatherApiService.fetchForBuilding',
        error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
