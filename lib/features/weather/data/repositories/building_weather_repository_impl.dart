import '../../domain/entities/building_weather.dart';
import '../../domain/repositories/building_weather_repository.dart';
import '../services/building_weather_api_service.dart';

class BuildingWeatherRepositoryImpl implements BuildingWeatherRepository {
  BuildingWeatherRepositoryImpl(this._apiService);

  final BuildingWeatherApiService _apiService;

  @override
  Future<BuildingWeather?> fetchForBuilding(String buildingId) async {
    final dto = await _apiService.fetchForBuilding(buildingId);
    return dto?.toDomain();
  }
}
