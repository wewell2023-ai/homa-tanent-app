import '../entities/building_theme.dart';

abstract class ThemeEngineRepository {
  Future<BuildingTheme?> fetchThemeForBuilding(String buildingId);

  Future<List<BuildingTheme>> fetchThemes();

  Future<void> assignThemeToBuilding({
    required String buildingId,
    required int themeId,
  });
}
