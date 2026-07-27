class ResidentService {
  const ResidentService({
    required this.id,
    required this.scope,
    required this.label,
    required this.subtitle,
    required this.deepLink,
    this.capability,
  });

  final String id;
  final String scope;
  final String label;
  final String subtitle;
  final String deepLink;
  final String? capability;

  factory ResidentService.fromJson(Map<String, dynamic> json) {
    return ResidentService(
      id: json['id'] as String? ?? '',
      scope: json['scope'] as String? ?? '',
      label: json['label'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      deepLink: json['deep_link'] as String? ?? '',
      capability: json['capability'] as String?,
    );
  }
}

class ResidentServicesCatalog {
  const ResidentServicesCatalog({
    required this.buildingId,
    this.unitId,
    this.building = const [],
    this.unit = const [],
  });

  final String buildingId;
  final String? unitId;
  final List<ResidentService> building;
  final List<ResidentService> unit;

  factory ResidentServicesCatalog.fromJson(Map<String, dynamic> json) {
    List<ResidentService> parseList(String key) {
      return (json[key] as List<dynamic>? ?? [])
          .map((e) => ResidentService.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return ResidentServicesCatalog(
      buildingId: json['building_id']?.toString() ?? '',
      unitId: json['unit_id']?.toString(),
      building: parseList('building'),
      unit: parseList('unit'),
    );
  }
}
