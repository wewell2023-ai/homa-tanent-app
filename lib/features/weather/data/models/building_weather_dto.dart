import '../../domain/entities/building_weather.dart';

class BuildingWeatherDto {
  const BuildingWeatherDto({
    required this.temperatureC,
    required this.condition,
    required this.conditionCode,
    required this.isDay,
    this.humidity,
    this.windKph,
    this.feelsLikeC,
    this.sunrise,
    this.sunset,
    this.weatherIconUrl,
    this.updatedAt,
  });

  final double? temperatureC;
  final String? condition;
  final int? conditionCode;
  final bool isDay;
  final int? humidity;
  final double? windKph;
  final double? feelsLikeC;
  final String? sunrise;
  final String? sunset;
  final String? weatherIconUrl;
  final String? updatedAt;

  factory BuildingWeatherDto.fromJson(Map<String, dynamic> json) {
    return BuildingWeatherDto(
      temperatureC: _toDouble(json['temperature_c']),
      condition: json['condition'] as String?,
      conditionCode: json['condition_code'] as int?,
      isDay: _toBool(json['is_day'], defaultValue: true),
      humidity: json['humidity'] as int?,
      windKph: _toDouble(json['wind_kph']),
      feelsLikeC: _toDouble(json['feels_like_c']),
      sunrise: json['sunrise'] as String?,
      sunset: json['sunset'] as String?,
      weatherIconUrl: _normalizeIconUrl(json['weather_icon'] as String?),
      updatedAt: json['updated_at'] as String?,
    );
  }

  BuildingWeather toDomain() {
    return BuildingWeather(
      temperatureC: temperatureC,
      condition: condition,
      conditionCode: conditionCode,
      isDay: isDay,
      humidity: humidity,
      windKph: windKph,
      feelsLikeC: feelsLikeC,
      sunrise: sunrise,
      sunset: sunset,
      weatherIconUrl: weatherIconUrl,
      updatedAt: updatedAt == null ? null : DateTime.tryParse(updatedAt!),
    );
  }

  static String? _normalizeIconUrl(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('//')) return 'https:$raw';
    return raw;
  }

  static double? _toDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static bool _toBool(Object? value, {required bool defaultValue}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is num) return value != 0;
    return value.toString() == '1' || value.toString().toLowerCase() == 'true';
  }
}
