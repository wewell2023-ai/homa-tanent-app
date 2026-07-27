import 'package:flutter/cupertino.dart';

/// Premium residential palette — deep navy primary, soft blue accent.
abstract final class AppColors {
  static const Color primary = Color(0xFF243447);
  static const Color primaryForeground = Color(0xFFF8FAFC);
  static const Color accent = Color(0xFF5B8DEF);
  static const Color accentForeground = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF7F7F7);
  static const Color surface = Color(0xFFFFFFFF);
  // Use a light gray screen background
  // Previously white; changed to a gentle neutral for app screens.
  // Note: keep surface white for card surfaces.
  // background: #F7F7F7
  // surface: #FFFFFF
  
  static const Color muted = Color(0xFFF1F5F9);
  static const Color textPrimary = Color(0xFF1A2332);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color border = Color(0xFFE8ECF0);
  static const Color danger = Color(0xFFB42318);
  static const Color error = danger;
  static const Color success = Color(0xFF1F7A55);
  static const Color warning = Color(0xFF9A6700);
  static const Color info = accent;

  /// Alias for secondary copy — matches mutedForeground in manager app.
  static const Color secondary = textSecondary;
}
