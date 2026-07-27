import '../../domain/entities/building_theme.dart';

class ThemeDto {
  ThemeDto({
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

  factory ThemeDto.fromJson(Map<String, dynamic> json) {
    final assetsJson = (json['assets'] as Map<String, dynamic>?) ?? const {};

    return ThemeDto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
      isActive: json['is_active'] as bool? ?? true,
      assets: assetsJson.map(
        (key, value) => MapEntry(
          key,
          ThemeAsset.fromJson(value is Map<String, dynamic> ? value : null),
        ),
      ),
      buildingsCount: (json['buildings_count'] as num?)?.toInt(),
      updatedAt: json['updated_at'] as String?,
    );
  }

  BuildingTheme toDomain() {
    return BuildingTheme(
      id: id,
      name: name,
      slug: slug,
      isActive: isActive,
      assets: assets,
      buildingsCount: buildingsCount,
      updatedAt: updatedAt,
    );
  }
}
