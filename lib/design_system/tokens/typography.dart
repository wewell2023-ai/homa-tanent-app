import 'package:flutter/cupertino.dart';

/// Typography scale — SF Pro on iOS via Cupertino; Vazirmatn when locale is fa.
abstract final class AppTypography {
  static const String fontFamilyEn =
      '.SF Pro Display, .SF Pro Text, CupertinoSystemDisplay';
  static const String fontFamilyFa = 'Vazirmatn';

  static String fontFamilyFor(Locale? locale) {
    if (locale?.languageCode == 'fa') return fontFamilyFa;
    return fontFamilyEn;
  }

  static const TextStyle display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    height: 1.2,
  );

  static const TextStyle headline = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    height: 1.25,
  );

  static const TextStyle title = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const TextStyle bodySm = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    height: 1.3,
  );

  static const TextStyle label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  /// Section headers within screens (e.g. "Household members").
  static const TextStyle sectionTitle = title;

  /// Secondary body — metadata, timestamps, hints.
  static const TextStyle secondary = bodySm;
}
