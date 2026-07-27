import '../../../theme_engine/domain/entities/building_theme.dart';
import '../entities/building_weather.dart';

class WeatherThemeResolver {
  ThemeVisualContext resolve({
    required BuildingWeather weather,
    required DateTime now,
  }) {
    return ThemeVisualContext(
      weather: weatherStateFromCondition(
        conditionCode: weather.conditionCode,
        condition: weather.condition,
      ),
      time: timeStateFromWeather(
        isDay: weather.isDay,
        now: now,
        sunrise: weather.sunrise,
        sunset: weather.sunset,
      ),
    );
  }
}

ThemeWeatherState weatherStateFromCondition({
  int? conditionCode,
  String? condition,
}) {
  if (conditionCode != null) {
    if (_rainCodes.contains(conditionCode)) {
      return ThemeWeatherState.rain;
    }
    if (_snowCodes.contains(conditionCode)) {
      return ThemeWeatherState.snow;
    }
    if (_fogCodes.contains(conditionCode)) {
      return ThemeWeatherState.fog;
    }
    if (_cloudyCodes.contains(conditionCode)) {
      return ThemeWeatherState.cloudy;
    }
    if (conditionCode == 1000) {
      return ThemeWeatherState.clear;
    }
  }

  return weatherStateFromString(condition);
}

ThemeTimeState timeStateFromWeather({
  required bool isDay,
  required DateTime now,
  String? sunrise,
  String? sunset,
}) {
  final sunriseAt = _parseClock(now, sunrise);
  final sunsetAt = _parseClock(now, sunset);

  if (sunriseAt != null && sunsetAt != null) {
    if (now.isBefore(sunriseAt) || now.isAfter(sunsetAt)) {
      return ThemeTimeState.night;
    }

    final sunsetWindowStart = sunsetAt.subtract(const Duration(hours: 1));
    if (!now.isBefore(sunsetWindowStart) && !now.isAfter(sunsetAt)) {
      return ThemeTimeState.sunset;
    }

    return ThemeTimeState.day;
  }

  if (!isDay) {
    return ThemeTimeState.night;
  }

  return timeStateFromDate(now);
}

ThemeTimeState timeStateFromDate(DateTime now) {
  final hour = now.hour;
  if (hour >= 18 && hour < 20) {
    return ThemeTimeState.sunset;
  }
  if (hour >= 20 || hour < 6) {
    return ThemeTimeState.night;
  }
  return ThemeTimeState.day;
}

ThemeWeatherState weatherStateFromString(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'rain':
    case 'rainy':
    case 'drizzle':
      return ThemeWeatherState.rain;
    case 'snow':
    case 'snowy':
    case 'sleet':
    case 'blizzard':
      return ThemeWeatherState.snow;
    case 'fog':
    case 'foggy':
    case 'mist':
      return ThemeWeatherState.fog;
    case 'cloud':
    case 'clouds':
    case 'cloudy':
    case 'overcast':
    case 'partly cloudy':
      return ThemeWeatherState.cloudy;
    default:
      return ThemeWeatherState.clear;
  }
}

DateTime? _parseClock(DateTime reference, String? value) {
  if (value == null || value.trim().isEmpty) {
    return null;
  }

  final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
      .firstMatch(value.trim());
  if (match == null) {
    return null;
  }

  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final meridiem = match.group(3)!.toUpperCase();

  if (meridiem == 'PM' && hour < 12) {
    hour += 12;
  } else if (meridiem == 'AM' && hour == 12) {
    hour = 0;
  }

  return DateTime(reference.year, reference.month, reference.day, hour, minute);
}

const _rainCodes = {
  1063, 1069, 1072, 1150, 1153, 1168, 1171, 1180, 1183, 1186, 1189, 1192, 1195,
  1198, 1201, 1240, 1243, 1246, 1249, 1252,
};

const _snowCodes = {
  1066, 1114, 1117, 1210, 1213, 1216, 1219, 1222, 1225, 1237, 1255, 1258, 1261,
  1264,
};

const _fogCodes = {1030, 1135, 1147};

const _cloudyCodes = {1003, 1006, 1009};
