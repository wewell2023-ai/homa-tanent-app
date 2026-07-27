import '../../../shared/json_helpers.dart';

/// Product-facing person reference from /auth/me domain authority fields.
class DomainPerson {
  const DomainPerson({
    required this.id,
    required this.name,
    this.avatar,
    this.role,
  });

  final String id;
  final String name;
  final String? avatar;
  final String? role;

  factory DomainPerson.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DomainPerson(id: '', name: '');
    }
    return DomainPerson(
      id: jsonString(json['id']),
      name: json['name'] as String? ?? '',
      avatar: jsonStringOrNull(json['avatar']),
      role: jsonStringOrNull(json['role']),
    );
  }

  bool get isEmpty => id.isEmpty && name.isEmpty;
}

/// Nested building capability domains from /auth/me.
class BuildingCapabilitiesDomain {
  const BuildingCapabilitiesDomain({
    this.canManageProperty = false,
    this.canManageHousehold = false,
    this.canUseServices = false,
    this.canViewFinancials = false,
  });

  static const empty = BuildingCapabilitiesDomain();

  final bool canManageProperty;
  final bool canManageHousehold;
  final bool canUseServices;
  final bool canViewFinancials;

  factory BuildingCapabilitiesDomain.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return BuildingCapabilitiesDomain.empty;
    }

    final property = json['property'] as Map<String, dynamic>?;
    final household = json['household'] as Map<String, dynamic>?;
    final services = json['services'] as Map<String, dynamic>?;
    final financials = json['financials'] as Map<String, dynamic>?;

    return BuildingCapabilitiesDomain(
      canManageProperty:
          property?['can_manage'] as bool? ??
          json['can_manage_property'] as bool? ??
          false,
      canManageHousehold:
          household?['can_manage'] as bool? ??
          json['can_manage_household'] as bool? ??
          false,
      canUseServices:
          services?['can_use'] as bool? ??
          json['can_use_building_services'] as bool? ??
          false,
      canViewFinancials:
          financials?['can_view'] as bool? ??
          json['can_view_financials'] as bool? ??
          false,
    );
  }
}
