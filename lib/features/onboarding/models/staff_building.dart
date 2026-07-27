import '../../../shared/json_helpers.dart';

class StaffBuilding {
  const StaffBuilding({
    required this.id,
    required this.name,
    this.slug,
    required this.organizationId,
    required this.staffAssignmentId,
    required this.staffRole,
    required this.staffStatus,
    this.capabilities = const [],
  });

  final String id;
  final String name;
  final String? slug;
  final String organizationId;
  final String staffAssignmentId;
  final String staffRole;
  final String staffStatus;
  final List<String> capabilities;

  bool get isManager =>
      staffRole == 'manager' || staffRole == 'assistant_manager';

  factory StaffBuilding.fromJson(Map<String, dynamic> json) {
    return StaffBuilding(
      id: jsonString(json['id']),
      name: json['name'] as String? ?? 'Building',
      slug: jsonStringOrNull(json['slug']),
      organizationId: jsonString(json['organization_id']),
      staffAssignmentId: jsonString(json['staff_assignment_id']),
      staffRole: json['staff_role'] as String? ?? 'maintenance',
      staffStatus: json['staff_status'] as String? ?? 'active',
      capabilities: (json['capabilities'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
