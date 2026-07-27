import '../entities/building_theme.dart';

class ThemeImageSelection {
  const ThemeImageSelection({required this.assetKey, required this.url});

  final String assetKey;
  final String url;
}

ThemeImageSelection? selectThemeImage(
  BuildingTheme theme, {
  required String condition,
}) {
  for (final key in [condition, 'day', 'preview']) {
    final url = theme.assets[key]?.url?.trim();
    if (url != null && url.isNotEmpty) {
      return ThemeImageSelection(assetKey: key, url: url);
    }
  }
  return null;
}

String? resolveThemeImageUrl(BuildingTheme theme, {required String condition}) {
  return selectThemeImage(theme, condition: condition)?.url;
}

String? resolveThemeImage(BuildingTheme theme, ThemeVisualContext context) {
  final condition = switch (context.weather) {
    ThemeWeatherState.rain => 'rain',
    ThemeWeatherState.snow => 'snow',
    ThemeWeatherState.fog => 'fog',
    ThemeWeatherState.clear ||
    ThemeWeatherState.cloudy => switch (context.time) {
      ThemeTimeState.day => 'day',
      ThemeTimeState.sunset => 'sunset',
      ThemeTimeState.night => 'night',
    },
  };

  return resolveThemeImageUrl(theme, condition: condition);
}
