import 'package:flutter/material.dart';

class AppColors {
  static const Color gold = Color(0xFFCDA15E);
  static const Color goldDark = Color(0xFFB78F45);
  static const Color charcoal = Color(0xFF0B1220);
  static const Color neutral100 = Color(0xFFF7F7F7);
  static const Color neutral300 = Color(0xFFE6E8EB);
  static const Color blue500 = Color(0xFF4B6B8F);
  static const Color success = Color(0xFF27AE60);
  static const Color error = Color(0xFFE74C3C);
  static const Color warning = Color(0xFFF2C94C);
  static const Color background = neutral100;
}

class AppTypography {
  static const String fontFamily = 'Inter';
  static const TextStyle h1 = TextStyle(
    fontSize: 28,
    height: 36 / 28,
    fontWeight: FontWeight.w700,
    color: AppColors.charcoal,
    fontFamily: fontFamily,
  );
  static const TextStyle h2 = TextStyle(
    fontSize: 22,
    height: 30 / 22,
    fontWeight: FontWeight.w600,
    color: AppColors.charcoal,
    fontFamily: fontFamily,
  );
  static const TextStyle h3 = TextStyle(
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w600,
    color: AppColors.charcoal,
    fontFamily: fontFamily,
  );
  static const TextStyle body = TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: AppColors.charcoal,
    fontFamily: fontFamily,
  );
  static const TextStyle small = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.charcoal,
    fontFamily: fontFamily,
  );
  static const TextStyle micro = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: AppColors.charcoal,
    fontFamily: fontFamily,
  );
}

class AppSpacing {
  static const double xxsmall = 4;
  static const double xsmall = 8;
  static const double small = 12;
  static const double medium = 16;
  static const double large = 24;
  static const double xlarge = 32;
  static const double xxlarge = 48;
}

class AppRadius {
  static const double card = 12.0;
  static const double button = 10.0;
  static const double modal = 16.0;
}

class AppShadows {
  // Card shadows removed — use transparent/zero for flat appearance.
  static const BoxShadow card = BoxShadow(
    color: Color(0x00000000),
    blurRadius: 0,
    offset: Offset(0, 0),
  );
  static const BoxShadow elevated = BoxShadow(
    color: Color(0x00000000),
    blurRadius: 0,
    offset: Offset(0, 0),
  );
}

final ButtonStyle primaryButtonStyle = ElevatedButton.styleFrom(
  backgroundColor: AppColors.gold,
  foregroundColor: Colors.white,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.button),
  ),
  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
);
