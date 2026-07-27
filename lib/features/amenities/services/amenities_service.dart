import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';

final amenitiesServiceProvider = Provider<AmenitiesService>((ref) {
  return AmenitiesService(ref.watch(dioProvider));
});

class ReservationRules {
  const ReservationRules({
    this.maxDurationHours = 4,
    this.advanceBookingDays = 30,
    this.maxActiveReservations = 2,
    this.bufferMinutes = 0,
    this.minNoticeMinutes = 0,
    this.requiresApproval = false,
    this.dailyStartTime = '08:00',
    this.dailyEndTime = '22:00',
    this.oneBookingPerDay = false,
  });

  final double maxDurationHours;
  final int advanceBookingDays;
  final int maxActiveReservations;
  final int bufferMinutes;
  final int minNoticeMinutes;
  final bool requiresApproval;
  final String dailyStartTime;
  final String dailyEndTime;
  final bool oneBookingPerDay;

  int get dailyStartMinutes => parseTimeMinutes(dailyStartTime);

  int get dailyEndMinutes => parseTimeMinutes(dailyEndTime);

  factory ReservationRules.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ReservationRules();
    return ReservationRules(
      maxDurationHours: (json['max_duration_hours'] as num?)?.toDouble() ?? 4,
      advanceBookingDays: json['advance_booking_days'] as int? ?? 30,
      maxActiveReservations: json['max_active_reservations'] as int? ?? 2,
      bufferMinutes: json['buffer_minutes'] as int? ?? 0,
      minNoticeMinutes: json['min_notice_minutes'] as int? ?? 0,
      requiresApproval: json['requires_approval'] as bool? ?? false,
      dailyStartTime: json['daily_start_time'] as String? ?? '08:00',
      dailyEndTime: json['daily_end_time'] as String? ?? '22:00',
      oneBookingPerDay: json['one_booking_per_day'] as bool? ?? false,
    );
  }

  static int parseTimeMinutes(String time) {
    final parts = time.split(':');
    final hour = int.tryParse(parts.first) ?? 0;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return hour * 60 + minute;
  }

  static String formatTimeMinutes(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    if (minute == 0) {
      return '$displayHour $period';
    }
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  List<int> startSlotMinutes(double durationHours) {
    final durationMinutes = (durationHours * 60).round();
    final slots = <int>[];
    for (
      var minutes = dailyStartMinutes;
      minutes + durationMinutes <= dailyEndMinutes;
      minutes += 30
    ) {
      slots.add(minutes);
    }
    return slots;
  }

  double get fullDayDurationHours =>
      (dailyEndMinutes - dailyStartMinutes) / 60.0;

  DateTime fullDayStartAt(DateTime date) => DateTime(
    date.year,
    date.month,
    date.day,
    dailyStartMinutes ~/ 60,
    dailyStartMinutes % 60,
  );

  DateTime fullDayEndAt(DateTime date) => DateTime(
    date.year,
    date.month,
    date.day,
    dailyEndMinutes ~/ 60,
    dailyEndMinutes % 60,
  );

  String formatDurationHours(double hours) {
    if (hours == hours.roundToDouble()) {
      return '${hours.toInt()} hours';
    }
    return '${hours.toStringAsFixed(1)} hours';
  }
}

class BookedSlot {
  const BookedSlot({
    required this.startsAt,
    required this.endsAt,
    required this.status,
  });

  final String startsAt;
  final String endsAt;
  final String status;

  factory BookedSlot.fromJson(Map<String, dynamic> json) {
    return BookedSlot(
      startsAt: json['starts_at'] as String,
      endsAt: json['ends_at'] as String,
      status: json['status'] as String? ?? 'confirmed',
    );
  }

  DateTime get startLocal => DateTime.parse(startsAt).toLocal();

  DateTime get endLocal => DateTime.parse(endsAt).toLocal();

  bool overlaps(DateTime slotStart, DateTime slotEnd) {
    return slotStart.isBefore(endLocal) && slotEnd.isAfter(startLocal);
  }
}

class AmenityCalendarMonth {
  const AmenityCalendarMonth({
    required this.month,
    required this.reservedDates,
    this.closureDates = const [],
  });

  final String month;
  final List<String> reservedDates;
  final List<String> closureDates;

  factory AmenityCalendarMonth.fromJson(Map<String, dynamic> json) {
    return AmenityCalendarMonth(
      month: json['month'] as String? ?? '',
      reservedDates: (json['reserved_dates'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      closureDates: (json['closure_dates'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class AmenityClosureInterval {
  const AmenityClosureInterval({
    required this.startsAt,
    required this.endsAt,
    this.reason,
    this.severity = 'info',
    this.isRecurring = false,
  });

  final String startsAt;
  final String endsAt;
  final String? reason;
  final String severity;
  final bool isRecurring;

  factory AmenityClosureInterval.fromJson(Map<String, dynamic> json) {
    return AmenityClosureInterval(
      startsAt: json['starts_at'] as String,
      endsAt: json['ends_at'] as String,
      reason: json['reason'] as String?,
      severity: json['severity'] as String? ?? 'info',
      isRecurring: json['is_recurring'] as bool? ?? false,
    );
  }

  DateTime get startLocal => DateTime.parse(startsAt).toLocal();
  DateTime get endLocal => DateTime.parse(endsAt).toLocal();

  bool overlaps(DateTime slotStart, DateTime slotEnd) {
    return slotStart.isBefore(endLocal) && slotEnd.isAfter(startLocal);
  }
}

class BuildingAmenity {
  const BuildingAmenity({
    required this.id,
    required this.buildingId,
    required this.name,
    required this.type,
    this.description,
    this.isActive = true,
    this.isReservable = true,
    this.capacity,
    this.rules = const ReservationRules(),
    this.buildingName,
    this.bookedSlots = const [],
    this.closures = const [],
    this.timezone,
  });

  final String id;
  final String buildingId;
  final String name;
  final String type;
  final String? description;
  final bool isActive;
  final bool isReservable;
  final int? capacity;
  final ReservationRules rules;
  final String? buildingName;
  final List<BookedSlot> bookedSlots;
  final List<AmenityClosureInterval> closures;
  final String? timezone;

  factory BuildingAmenity.fromJson(Map<String, dynamic> json) {
    final building = json['building'] as Map<String, dynamic>?;
    return BuildingAmenity(
      id: json['id']?.toString() ?? '',
      buildingId: json['building_id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? 'other',
      description: json['description'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      isReservable: json['is_reservable'] as bool? ?? true,
      capacity: json['capacity'] as int?,
      rules: ReservationRules.fromJson(
        json['reservation_rules'] as Map<String, dynamic>?,
      ),
      buildingName: building?['name'] as String?,
      bookedSlots: (json['booked_slots'] as List<dynamic>? ?? [])
          .map((e) => BookedSlot.fromJson(e as Map<String, dynamic>))
          .toList(),
      closures: (json['closures'] as List<dynamic>? ?? [])
          .map(
            (e) => AmenityClosureInterval.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      timezone: json['timezone'] as String?,
    );
  }
}

class AmenityReservation {
  const AmenityReservation({
    required this.id,
    required this.amenityId,
    required this.status,
    required this.startsAt,
    required this.endsAt,
    this.notes,
    this.amenity,
    this.building,
    this.unit,
    this.reservedBy,
    this.amenityName,
    this.amenityType,
  });

  final String id;
  final String amenityId;
  final String status;
  final String startsAt;
  final String endsAt;
  final String? notes;
  final ReservationAmenitySummary? amenity;
  final ReservationBuildingSummary? building;
  final ReservationUnitSummary? unit;
  final ReservationResidentSummary? reservedBy;
  final String? amenityName;
  final String? amenityType;

  String get displayAmenityName =>
      amenityName ?? amenity?.name ?? 'Amenity reservation';

  String get displayAmenityType => amenityType ?? amenity?.type ?? 'other';

  factory AmenityReservation.fromJson(Map<String, dynamic> json) {
    final amenity = json['amenity'] as Map<String, dynamic>?;
    final building = json['building'] as Map<String, dynamic>?;
    final unit = json['unit'] as Map<String, dynamic>?;
    final reservedBy = json['reserved_by'] as Map<String, dynamic>?;
    return AmenityReservation(
      id: json['id']?.toString() ?? '',
      amenityId: json['amenity_id']?.toString() ?? '',
      status: json['status'] as String? ?? 'pending',
      startsAt: json['starts_at'] as String? ?? '',
      endsAt: json['ends_at'] as String? ?? '',
      notes: json['notes'] as String?,
      amenity: amenity is Map<String, dynamic>
          ? ReservationAmenitySummary.fromJson(amenity)
          : null,
      building: building is Map<String, dynamic>
          ? ReservationBuildingSummary.fromJson(building)
          : null,
      unit: unit is Map<String, dynamic>
          ? ReservationUnitSummary.fromJson(unit)
          : null,
      reservedBy: reservedBy is Map<String, dynamic>
          ? ReservationResidentSummary.fromJson(reservedBy)
          : null,
      amenityName:
          json['amenity_name'] as String? ?? amenity?['name'] as String?,
      amenityType:
          json['amenity_type'] as String? ?? amenity?['type'] as String?,
    );
  }

  bool get isCancellable =>
      status == 'pending' || status == 'approved' || status == 'confirmed';
}

class ReservationAmenitySummary {
  const ReservationAmenitySummary({
    required this.name,
    required this.type,
    this.description,
  });

  final String name;
  final String type;
  final String? description;

  factory ReservationAmenitySummary.fromJson(Map<String, dynamic> json) {
    return ReservationAmenitySummary(
      name: json['name'] as String? ?? 'Amenity',
      type: json['type'] as String? ?? 'other',
      description: json['description'] as String?,
    );
  }
}

class ReservationBuildingSummary {
  const ReservationBuildingSummary({required this.id, required this.name});

  final String id;
  final String name;

  factory ReservationBuildingSummary.fromJson(Map<String, dynamic> json) {
    return ReservationBuildingSummary(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? 'Building',
    );
  }
}

class ReservationUnitSummary {
  const ReservationUnitSummary({required this.id, required this.unitNumber});

  final String id;
  final String unitNumber;

  factory ReservationUnitSummary.fromJson(Map<String, dynamic> json) {
    return ReservationUnitSummary(
      id: json['id']?.toString() ?? '',
      unitNumber: json['unit_number']?.toString() ?? '',
    );
  }
}

class ReservationResidentSummary {
  const ReservationResidentSummary({required this.id, required this.name});

  final String id;
  final String name;

  factory ReservationResidentSummary.fromJson(Map<String, dynamic> json) {
    return ReservationResidentSummary(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? 'Resident',
    );
  }
}

class AmenitiesService {
  AmenitiesService(this._dio);

  final Dio _dio;

  Future<List<BuildingAmenity>> list() async {
    final response = await _dio.get<Map<String, dynamic>>('/amenities');
    final data = response.data?['data'];
    if (data is List) {
      return data
          .cast<Map<String, dynamic>>()
          .map(BuildingAmenity.fromJson)
          .toList();
    }
    return const [];
  }

  Future<BuildingAmenity> getById(String id, {DateTime? date}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/amenities/$id',
      queryParameters: date == null
          ? null
          : {
              'date':
                  '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
            },
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return BuildingAmenity.fromJson(data);
    }
    throw const FormatException('Invalid amenity response');
  }

  Future<AmenityCalendarMonth> getCalendarMonth(String id, DateTime month) {
    final monthKey = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    return _dio
        .get<Map<String, dynamic>>(
          '/amenities/$id/calendar',
          queryParameters: {'month': monthKey},
        )
        .then((response) {
          final data = response.data?['data'];
          if (data is Map<String, dynamic>) {
            return AmenityCalendarMonth.fromJson(data);
          }
          throw const FormatException('Invalid calendar response');
        });
  }

  Future<AmenityReservation> createReservation({
    required String amenityId,
    String? unitId,
    required DateTime startsAt,
    required DateTime endsAt,
    String? notes,
    DateTime? bookingDate,
  }) async {
    final unitData = unitId == null
        ? const <String, dynamic>{}
        : {'unit_id': unitId};

    final response = await _dio.post<Map<String, dynamic>>(
      '/amenity-reservations',
      data: {
        'amenity_id': amenityId,
        ...unitData,
        'starts_at': startsAt.toUtc().toIso8601String(),
        'ends_at': endsAt.toUtc().toIso8601String(),
        if (bookingDate != null)
          'booking_date':
              '${bookingDate.year}-${bookingDate.month.toString().padLeft(2, '0')}-${bookingDate.day.toString().padLeft(2, '0')}',
        if (notes?.isNotEmpty ?? false) 'notes': notes,
      },
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return AmenityReservation.fromJson(data);
    }
    throw const FormatException('Invalid reservation response');
  }

  Future<AmenityReservation> rescheduleReservation({
    required String reservationId,
    required String amenityId,
    String? unitId,
    required DateTime startsAt,
    required DateTime endsAt,
    String? notes,
    DateTime? bookingDate,
  }) async {
    final unitData = unitId == null
        ? const <String, dynamic>{}
        : {'unit_id': unitId};

    final response = await _dio.patch<Map<String, dynamic>>(
      '/amenity-reservations/$reservationId/reschedule',
      data: {
        'amenity_id': amenityId,
        ...unitData,
        'starts_at': startsAt.toUtc().toIso8601String(),
        'ends_at': endsAt.toUtc().toIso8601String(),
        if (bookingDate != null)
          'booking_date':
              '${bookingDate.year}-${bookingDate.month.toString().padLeft(2, '0')}-${bookingDate.day.toString().padLeft(2, '0')}',
        if (notes?.isNotEmpty ?? false) 'notes': notes,
      },
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return AmenityReservation.fromJson(data);
    }
    throw const FormatException('Invalid reservation response');
  }

  Future<List<AmenityReservation>> listMy() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/amenity-reservations/my',
    );
    final data = response.data?['data'];
    if (data is List) {
      return data
          .cast<Map<String, dynamic>>()
          .map(AmenityReservation.fromJson)
          .toList();
    }
    return const [];
  }

  Future<void> cancel(String reservationId) async {
    await _dio.post<void>('/amenity-reservations/$reservationId/cancel');
  }
}

IconData amenityTypeIcon(String type) {
  return switch (type) {
    'party_room' => CupertinoIcons.sparkles,
    'bbq' => CupertinoIcons.flame_fill,
    'guest_suite' => CupertinoIcons.bed_double_fill,
    'meeting_room' => CupertinoIcons.person_3_fill,
    'gym' => CupertinoIcons.sportscourt_fill,
    'movie_room' => CupertinoIcons.film_fill,
    'elevator' => CupertinoIcons.arrow_up_arrow_down,
    'parking_guest' => CupertinoIcons.car_fill,
    _ => CupertinoIcons.building_2_fill,
  };
}

String amenityTypeLabel(String type) {
  return switch (type) {
    'party_room' => 'Party room',
    'bbq' => 'BBQ area',
    'guest_suite' => 'Guest suite',
    'meeting_room' => 'Meeting room',
    'gym' => 'Gym',
    'movie_room' => 'Movie room',
    'elevator' => 'Elevator',
    'parking_guest' => 'Guest parking',
    _ => 'Amenity',
  };
}

String reservationStatusLabel(String status) {
  return switch (status) {
    'pending' => 'Pending approval',
    'approved' => 'Approved',
    'confirmed' => 'Confirmed',
    'cancelled' => 'Cancelled',
    'completed' => 'Completed',
    'rejected' => 'Rejected',
    _ => status,
  };
}
