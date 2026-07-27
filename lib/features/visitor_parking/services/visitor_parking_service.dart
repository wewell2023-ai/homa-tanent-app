import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';

final visitorParkingServiceProvider = Provider<VisitorParkingService>((ref) {
  return VisitorParkingService(ref.watch(dioProvider));
});

final myVisitorPassesProvider = FutureProvider.autoDispose((ref) async {
  return ref.read(visitorParkingServiceProvider).listMy();
});

class VisitorParkingRules {
  const VisitorParkingRules({
    required this.maxActiveVisitorPasses,
    required this.maxVisitorPassDurationHours,
    required this.overnightVisitorParkingAllowed,
    required this.visitorParkingSlotCount,
    required this.visitorParkingAllowedDays,
    required this.visitorParkingDayStartTime,
    required this.visitorParkingDayEndTime,
    required this.visitorParkingNightEndTime,
    required this.maxVisitorHoursPerUnitPerWeek,
  });

  final int maxActiveVisitorPasses;
  final int maxVisitorPassDurationHours;
  final bool overnightVisitorParkingAllowed;
  final int visitorParkingSlotCount;
  final List<int> visitorParkingAllowedDays;
  final String visitorParkingDayStartTime;
  final String visitorParkingDayEndTime;
  final String visitorParkingNightEndTime;
  final int maxVisitorHoursPerUnitPerWeek;

  factory VisitorParkingRules.fromJson(Map<String, dynamic> json) {
    final days = json['visitor_parking_allowed_days'];
    return VisitorParkingRules(
      maxActiveVisitorPasses:
          json['max_active_visitor_passes'] as int? ?? 3,
      maxVisitorPassDurationHours:
          json['max_visitor_pass_duration_hours'] as int? ?? 12,
      overnightVisitorParkingAllowed:
          json['overnight_visitor_parking_allowed'] as bool? ?? false,
      visitorParkingSlotCount:
          json['visitor_parking_slot_count'] as int? ?? 0,
      visitorParkingAllowedDays: days is List
          ? days.map((d) => (d as num).toInt()).toList()
          : const [0, 1, 2, 3, 4, 5, 6],
      visitorParkingDayStartTime:
          json['visitor_parking_day_start_time'] as String? ?? '08:00',
      visitorParkingDayEndTime:
          json['visitor_parking_day_end_time'] as String? ?? '22:00',
      visitorParkingNightEndTime:
          json['visitor_parking_night_end_time'] as String? ?? '08:00',
      maxVisitorHoursPerUnitPerWeek:
          json['max_visitor_hours_per_unit_per_week'] as int? ?? 24,
    );
  }

  bool isDayAllowed(DateTime date) {
    return visitorParkingAllowedDays.contains(date.weekday % 7);
  }
}

class VisitorParkingSlotAvailability {
  const VisitorParkingSlotAvailability({
    required this.id,
    required this.slotNumber,
    required this.status,
    this.label,
  });

  final String id;
  final String slotNumber;
  final String status;
  final String? label;

  bool get isAvailable => status == 'available';

  factory VisitorParkingSlotAvailability.fromJson(Map<String, dynamic> json) {
    return VisitorParkingSlotAvailability(
      id: json['id']?.toString() ?? '',
      slotNumber: json['slot_number'] as String? ?? '',
      status: json['status'] as String? ?? 'booked',
      label: json['label'] as String?,
    );
  }
}

class VisitorParkingDayAvailability {
  const VisitorParkingDayAvailability({
    required this.date,
    required this.totalSlots,
    required this.availableCount,
    required this.slots,
    required this.rules,
  });

  final String date;
  final int totalSlots;
  final int availableCount;
  final List<VisitorParkingSlotAvailability> slots;
  final VisitorParkingRules rules;

  factory VisitorParkingDayAvailability.fromJson(Map<String, dynamic> json) {
    final rulesJson = json['rules'] as Map<String, dynamic>? ?? {};
    final slotsJson = json['slots'];
    return VisitorParkingDayAvailability(
      date: json['date'] as String? ?? '',
      totalSlots: json['total_slots'] as int? ?? 0,
      availableCount: json['available_count'] as int? ?? 0,
      slots: slotsJson is List
          ? slotsJson
              .cast<Map<String, dynamic>>()
              .map(VisitorParkingSlotAvailability.fromJson)
              .toList()
          : const [],
      rules: VisitorParkingRules.fromJson(rulesJson),
    );
  }
}

class VisitorParkingCalendarMonth {
  const VisitorParkingCalendarMonth({
    required this.month,
    required this.totalSlots,
    required this.restrictedDates,
    required this.fullyBookedDates,
  });

  final String month;
  final int totalSlots;
  final Set<String> restrictedDates;
  final Set<String> fullyBookedDates;

  factory VisitorParkingCalendarMonth.fromJson(Map<String, dynamic> json) {
    final restricted = json['restricted_dates'];
    final fullyBooked = json['fully_booked_dates'];
    return VisitorParkingCalendarMonth(
      month: json['month'] as String? ?? '',
      totalSlots: json['total_slots'] as int? ?? 0,
      restrictedDates: restricted is List
          ? restricted.map((d) => d.toString()).toSet()
          : {},
      fullyBookedDates: fullyBooked is List
          ? fullyBooked.map((d) => d.toString()).toSet()
          : {},
    );
  }
}

class VisitorParkingPass {
  const VisitorParkingPass({
    required this.id,
    required this.buildingId,
    required this.unitId,
    required this.licensePlate,
    required this.status,
    required this.startsAt,
    required this.expiresAt,
    this.visitorName,
    this.vehicleMake,
    this.vehicleModel,
    this.vehicleColor,
    this.notes,
    this.isValid = false,
    this.unitNumber,
    this.slotNumber,
    this.plainQrToken,
  });

  final String id;
  final String buildingId;
  final String unitId;
  final String licensePlate;
  final String status;
  final String startsAt;
  final String expiresAt;
  final String? visitorName;
  final String? vehicleMake;
  final String? vehicleModel;
  final String? vehicleColor;
  final String? notes;
  final bool isValid;
  final String? unitNumber;
  final String? slotNumber;
  final String? plainQrToken;

  factory VisitorParkingPass.fromJson(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;
    final slot = json['slot'] as Map<String, dynamic>?;
    return VisitorParkingPass(
      id: json['id']?.toString() ?? '',
      buildingId: json['building_id']?.toString() ?? '',
      unitId: json['unit_id']?.toString() ?? '',
      licensePlate: json['license_plate'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
      startsAt: json['starts_at'] as String? ?? '',
      expiresAt: json['expires_at'] as String? ?? '',
      visitorName: json['visitor_name'] as String?,
      vehicleMake: json['vehicle_make'] as String?,
      vehicleModel: json['vehicle_model'] as String?,
      vehicleColor: json['vehicle_color'] as String?,
      notes: json['notes'] as String?,
      isValid: json['is_valid'] as bool? ?? false,
      unitNumber: unit?['unit_number'] as String?,
      slotNumber: slot?['slot_number'] as String?,
      plainQrToken: json['plain_qr_token'] as String?,
    );
  }

  DateTime get expiresAtLocal => DateTime.parse(expiresAt).toLocal();

  DateTime get startsAtLocal => DateTime.parse(startsAt).toLocal();

  bool get isActive => status == 'active';

  bool get isRevocable => status == 'active';
}

class VisitorParkingService {
  VisitorParkingService(this._dio);

  final Dio _dio;

  Future<List<VisitorParkingPass>> listMy() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/visitor-parking-passes/my');
    final data = response.data?['data'];
    if (data is List) {
      return data
          .cast<Map<String, dynamic>>()
          .map(VisitorParkingPass.fromJson)
          .toList();
    }
    return const [];
  }

  Future<VisitorParkingPass> getById(String id) async {
    final response =
        await _dio.get<Map<String, dynamic>>('/visitor-parking-passes/$id');
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return VisitorParkingPass.fromJson(data);
    }
    throw const FormatException('Invalid pass response');
  }

  Future<VisitorParkingRules> getRules(String unitId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/visitor-parking-passes/rules',
      queryParameters: {'unit_id': unitId},
    );
    final data = response.data?['data'] as Map<String, dynamic>?;
    final rules = data?['rules'] as Map<String, dynamic>?;
    if (rules != null) {
      return VisitorParkingRules.fromJson(rules);
    }
    throw const FormatException('Invalid rules response');
  }

  Future<VisitorParkingDayAvailability> getAvailability({
    required String unitId,
    required DateTime date,
    DateTime? startsAt,
    DateTime? expiresAt,
  }) async {
    final params = <String, dynamic>{
      'unit_id': unitId,
      'date':
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    };
    if (startsAt != null) {
      params['starts_at'] = startsAt.toUtc().toIso8601String();
    }
    if (expiresAt != null) {
      params['expires_at'] = expiresAt.toUtc().toIso8601String();
    }

    final response = await _dio.get<Map<String, dynamic>>(
      '/visitor-parking-passes/availability',
      queryParameters: params,
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return VisitorParkingDayAvailability.fromJson(data);
    }
    throw const FormatException('Invalid availability response');
  }

  Future<VisitorParkingCalendarMonth> getCalendarMonth({
    required String unitId,
    required DateTime month,
  }) async {
    final monthKey =
        '${month.year}-${month.month.toString().padLeft(2, '0')}';
    final response = await _dio.get<Map<String, dynamic>>(
      '/visitor-parking-passes/calendar',
      queryParameters: {
        'unit_id': unitId,
        'month': monthKey,
      },
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return VisitorParkingCalendarMonth.fromJson(data);
    }
    throw const FormatException('Invalid calendar response');
  }

  Future<VisitorParkingPass> create({
    required String unitId,
    required String slotId,
    required String licensePlate,
    required DateTime startsAt,
    required DateTime expiresAt,
    String? visitorName,
    String? vehicleMake,
    String? vehicleModel,
    String? vehicleColor,
    String? notes,
  }) async {
    final payload = {
      'unit_id': unitId,
      'visitor_parking_slot_id': slotId,
      'license_plate': licensePlate,
      'starts_at': startsAt.toUtc().toIso8601String(),
      'expires_at': expiresAt.toUtc().toIso8601String(),
      if (visitorName != null && visitorName.isNotEmpty)
        'visitor_name': visitorName,
      if (vehicleMake != null && vehicleMake.isNotEmpty)
        'vehicle_make': vehicleMake,
      if (vehicleModel != null && vehicleModel.isNotEmpty)
        'vehicle_model': vehicleModel,
      if (vehicleColor != null && vehicleColor.isNotEmpty)
        'vehicle_color': vehicleColor,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    };

    // Debug: log payload and headers to help diagnose 403 responses
    try {
      debugPrint('VisitorParkingService.create -> payload: $payload');
      debugPrint('VisitorParkingService.create -> headers: ${_dio.options.headers}');
    } catch (_) {}

    final response = await _dio.post<Map<String, dynamic>>(
      '/visitor-parking-passes',
      data: payload,
    );
    
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return VisitorParkingPass.fromJson(data);
    }
    throw const FormatException('Invalid pass response');
  }

  Future<void> revoke(String id) async {
    await _dio.post<void>('/visitor-parking-passes/$id/revoke');
  }
}

String visitorPassStatusLabel(String status) {
  return switch (status) {
    'active' => 'Active',
    'used' => 'Used',
    'expired' => 'Expired',
    'revoked' => 'Revoked',
    _ => status,
  };
}

String formatPassDateTime(DateTime time) {
  final month = _months[time.month - 1];
  final hour = time.hour;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = hour >= 12 ? 'PM' : 'AM';
  final displayHour = hour % 12 == 0 ? 12 : hour % 12;
  return '$month ${time.day}, ${time.year} · $displayHour:$minute $period';
}

String formatPassDate(DateTime time) {
  final month = _months[time.month - 1];
  return '$month ${time.day}, ${time.year}';
}

String formatCountdown(Duration remaining) {
  if (remaining.isNegative) return 'Expired';
  if (remaining.inDays > 0) {
    return '${remaining.inDays}d ${remaining.inHours % 24}h left';
  }
  if (remaining.inHours > 0) {
    return '${remaining.inHours}h ${remaining.inMinutes % 60}m left';
  }
  return '${remaining.inMinutes}m left';
}

VisitorParkingPass? primaryVisitorPass(List<VisitorParkingPass> passes) {
  final now = DateTime.now();
  final visible = passes.where((pass) {
    if (pass.status != 'active') return false;
    return pass.expiresAtLocal.isAfter(now);
  }).toList();
  if (visible.isEmpty) return null;

  visible.sort((a, b) {
    final aStarted = !a.startsAtLocal.isAfter(now);
    final bStarted = !b.startsAtLocal.isAfter(now);
    if (aStarted != bStarted) return aStarted ? -1 : 1;
    return a.expiresAtLocal.compareTo(b.expiresAtLocal);
  });
  return visible.first;
}

String visitorPassHomeStatusLabel(VisitorParkingPass pass) {
  final now = DateTime.now();
  if (pass.startsAtLocal.isAfter(now)) return 'Scheduled';
  return visitorPassStatusLabel(pass.status);
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
