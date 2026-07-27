import '../../domain/entities/building_theme.dart';
import '../../domain/repositories/theme_engine_repository.dart';
import '../services/theme_engine_api_service.dart';

class ThemeEngineRepositoryImpl implements ThemeEngineRepository {
  ThemeEngineRepositoryImpl(this._api);

  final ThemeEngineApiService _api;

  @override
  Future<BuildingTheme?> fetchThemeForBuilding(String buildingId) async {
    final dto = await _api.fetchThemeForBuilding(buildingId);
    return dto?.toDomain();
  }

  @override
  Future<List<BuildingTheme>> fetchThemes() async {
    final dtos = await _api.fetchThemes();
    return dtos.map((dto) => dto.toDomain()).toList(growable: false);
  }

  @override
  Future<void> assignThemeToBuilding({
    required String buildingId,
    required int themeId,
  }) {
    return _api.assignThemeToBuilding(buildingId: buildingId, themeId: themeId);
  }
}
