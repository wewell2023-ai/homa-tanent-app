class BuildingWeather {
  const BuildingWeather({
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
  final DateTime? updatedAt;
}
