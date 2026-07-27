import 'package:flutter/cupertino.dart';

import '../../../theme_engine/domain/entities/building_theme.dart';

/// Sky gradients for the home hero, driven by live weather + time of day.
abstract final class WeatherHeroGradient {
  static LinearGradient forContext(ThemeVisualContext context) {
    return switch (context.weather) {
      ThemeWeatherState.rain => _rain(context.time),
      ThemeWeatherState.snow => _snow(context.time),
      ThemeWeatherState.fog => _fog(context.time),
      ThemeWeatherState.cloudy => _cloudy(context.time),
      ThemeWeatherState.clear => _clear(context.time),
    };
  }

  static LinearGradient _clear(ThemeTimeState time) {
    return switch (time) {
      ThemeTimeState.night => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E3A5F), Color(0xFF334155)],
        ),
      ThemeTimeState.sunset => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7C3AED), Color(0xFFEA580C), Color(0xFFFBBF24)],
        ),
      ThemeTimeState.day => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF38BDF8), Color(0xFF60A5FA), Color(0xFFBAE6FD)],
        ),
    };
  }

  static LinearGradient _cloudy(ThemeTimeState time) {
    return switch (time) {
      ThemeTimeState.night => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E293B), Color(0xFF334155), Color(0xFF475569)],
        ),
      ThemeTimeState.sunset => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6366F1), Color(0xFF94A3B8), Color(0xFFF59E0B)],
        ),
      ThemeTimeState.day => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF94A3B8), Color(0xFFCBD5E1), Color(0xFFE2E8F0)],
        ),
    };
  }

  static LinearGradient _rain(ThemeTimeState time) {
    return switch (time) {
      ThemeTimeState.night => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0F172A), Color(0xFF1E3A5F), Color(0xFF334155)],
        ),
      _ => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF475569), Color(0xFF64748B), Color(0xFF94A3B8)],
        ),
    };
  }

  static LinearGradient _snow(ThemeTimeState time) {
    return switch (time) {
      ThemeTimeState.night => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E293B), Color(0xFF475569), Color(0xFFCBD5E1)],
        ),
      _ => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCBD5E1), Color(0xFFE2E8F0), Color(0xFFF8FAFC)],
        ),
    };
  }

  static LinearGradient _fog(ThemeTimeState time) {
    return switch (time) {
      ThemeTimeState.night => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF334155), Color(0xFF475569), Color(0xFF64748B)],
        ),
      _ => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF94A3B8), Color(0xFFCBD5E1), Color(0xFFE2E8F0)],
        ),
    };
  }

  /// Subtle darken over the building photo so text stays readable.
  static const LinearGradient imageScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x33000000),
      Color(0x1A000000),
      Color(0x66000000),
    ],
  );
}
