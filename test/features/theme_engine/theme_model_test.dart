import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/theme_engine/data/models/theme_dto.dart';
import 'package:building_management_app/features/theme_engine/domain/logic/dynamic_image_resolver.dart';

void main() {
  final payload = <String, dynamic>{
    'id': 1,
    'name': 'Theme name',
    'slug': 'theme-slug',
    'assets': {
      'preview': {
        'path': 'themes/theme-slug/preview.png',
        'url': 'https://management-api.myhoma.ca/api/v1/theme-assets/preview.png',
      },
      'day': {
        'path': 'themes/theme-slug/day.png',
        'url': 'https://management-api.myhoma.ca/api/v1/theme-assets/day.png',
      },
      'sunset': {'path': 'themes/theme-slug/sunset.png', 'url': null},
    },
  };

  test('keeps asset path separate and resolves only the returned URL', () {
    final theme = ThemeDto.fromJson(payload).toDomain();

    expect(theme.assets['day']?.path, 'themes/theme-slug/day.png');
    expect(
      resolveThemeImageUrl(theme, condition: 'day'),
      'https://management-api.myhoma.ca/api/v1/theme-assets/day.png',
    );
    expect(
      resolveThemeImageUrl(theme, condition: 'sunset'),
      'https://management-api.myhoma.ca/api/v1/theme-assets/day.png',
    );
    expect(selectThemeImage(theme, condition: 'sunset')?.assetKey, 'day');
  });

  test('falls back from a missing condition to day and then preview', () {
    final theme = ThemeDto.fromJson({
      ...payload,
      'assets': {
        'preview': payload['assets']['preview'],
        'day': payload['assets']['day'],
        'rain': {'path': 'rain.png', 'url': null},
      },
    }).toDomain();

    expect(
      resolveThemeImageUrl(theme, condition: 'rain'),
      'https://management-api.myhoma.ca/api/v1/theme-assets/day.png',
    );
  });

  test('does not use a path when URL is missing or empty', () {
    final theme = ThemeDto.fromJson({
      ...payload,
      'assets': {
        'preview': {'path': 'preview.png', 'url': '   '},
        'day': {'path': 'day.png', 'url': ''},
      },
    }).toDomain();

    expect(resolveThemeImageUrl(theme, condition: 'night'), isNull);
    expect(selectThemeImage(theme, condition: 'night'), isNull);
  });

  test('selects preview when requested condition and day are unavailable', () {
    final theme = ThemeDto.fromJson({
      ...payload,
      'assets': {
        'preview': payload['assets']['preview'],
        'day': {'path': 'day.png', 'url': null},
        'night': {'path': 'night.png', 'url': null},
      },
    }).toDomain();

    expect(selectThemeImage(theme, condition: 'night')?.assetKey, 'preview');
  });
}
