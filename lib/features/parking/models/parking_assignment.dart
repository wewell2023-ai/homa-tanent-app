class ParkingAssignment {
  const ParkingAssignment({
    required this.id,
    required this.parkingStallId,
    required this.assignmentType,
    required this.status,
    required this.startsAt,
    this.endsAt,
    this.stallNumber,
    this.stallLabel,
    this.unitId,
    this.unitNumber,
    this.residentUserId,
    this.residentName,
  });

  final String id;
  final String parkingStallId;
  final String assignmentType;
  final String status;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? stallNumber;
  final String? stallLabel;
  final String? unitId;
  final String? unitNumber;
  final int? residentUserId;
  final String? residentName;

  bool get isActive => status == 'active';

  factory ParkingAssignment.fromJson(Map<String, dynamic> json) {
    final stall = json['stall'] as Map<String, dynamic>?;
    final unit = json['unit'] as Map<String, dynamic>?;
    final resident = json['resident'] as Map<String, dynamic>?;

    return ParkingAssignment(
      id: json['id']?.toString() ?? '',
      parkingStallId: json['parking_stall_id']?.toString() ?? '',
      assignmentType: json['assignment_type']?.toString() ?? 'owner',
      status: json['status']?.toString() ?? 'active',
      startsAt: json['starts_at'] != null
          ? DateTime.tryParse(json['starts_at'].toString())?.toLocal()
          : null,
      endsAt: json['ends_at'] != null
          ? DateTime.tryParse(json['ends_at'].toString())?.toLocal()
          : null,
      stallNumber: stall?['stall_number']?.toString(),
      stallLabel: stall?['label']?.toString(),
      unitId: json['unit_id']?.toString(),
      unitNumber: unit?['unit_number']?.toString(),
      residentUserId: resident?['id'] is num ? (resident!['id'] as num).toInt() : null,
      residentName: resident?['name']?.toString(),
    );
  }
}
