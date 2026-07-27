enum ThemeWeatherState { clear, cloudy, rain, snow, fog }

enum ThemeTimeState { day, sunset, night }

class ThemeVisualContext {
  const ThemeVisualContext({required this.weather, required this.time});

  final ThemeWeatherState weather;
  final ThemeTimeState time;
}

class ThemeAsset {
  const ThemeAsset({required this.path, required this.url});

  final String? path;
  final String? url;

  factory ThemeAsset.fromJson(Map<String, dynamic>? json) {
    return ThemeAsset(
      path: json?['path'] as String?,
      url: json?['url'] as String?,
    );
  }
}

class BuildingTheme {
  const BuildingTheme({
    required this.id,
    required this.name,
    required this.slug,
    required this.isActive,
    required this.assets,
    this.buildingsCount,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String slug;
  final bool isActive;
  final Map<String, ThemeAsset> assets;
  final int? buildingsCount;
  final String? updatedAt;
}
