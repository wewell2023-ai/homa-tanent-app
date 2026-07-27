import '../entities/building_weather.dart';

abstract class BuildingWeatherRepository {
  Future<BuildingWeather?> fetchForBuilding(String buildingId);
}
