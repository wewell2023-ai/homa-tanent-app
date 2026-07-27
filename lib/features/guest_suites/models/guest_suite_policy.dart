class GuestSuitePolicy {
  const GuestSuitePolicy({
    required this.checkInTime,
    required this.checkOutTime,
    required this.minimumNights,
    required this.maximumNights,
    required this.advanceBookingDays,
    required this.minimumNoticeHours,
    required this.cancellationWindowHours,
    required this.approvalRequired,
    required this.guestRegistrationRequired,
    required this.securityDepositRequired,
    required this.maxReservationsPerUnitPerMonth,
    required this.notes,
  });

  final String checkInTime;
  final String checkOutTime;
  final int minimumNights;
  final int maximumNights;
  final int advanceBookingDays;
  final int minimumNoticeHours;
  final int cancellationWindowHours;
  final bool approvalRequired;
  final bool guestRegistrationRequired;
  final bool securityDepositRequired;
  final int? maxReservationsPerUnitPerMonth;
  final String? notes;

  String get formattedCheckInTime => _formatTime(checkInTime);
  String get formattedCheckOutTime => _formatTime(checkOutTime);

  String get cancellationPolicy =>
      'Cancel at least $cancellationWindowHours hours before check-in.';

  factory GuestSuitePolicy.fromJson(Map<String, dynamic> json) {
    return GuestSuitePolicy(
      checkInTime: json['check_in_time']?.toString() ?? '15:00:00',
      checkOutTime: json['check_out_time']?.toString() ?? '11:00:00',
      minimumNights: (json['minimum_nights'] as num?)?.toInt() ?? 1,
      maximumNights: (json['maximum_nights'] as num?)?.toInt() ?? 14,
      advanceBookingDays: (json['advance_booking_days'] as num?)?.toInt() ?? 90,
      minimumNoticeHours:
          (json['minimum_notice_hours'] as num?)?.toInt() ?? 24,
      cancellationWindowHours:
          (json['cancellation_window_hours'] as num?)?.toInt() ?? 48,
      approvalRequired: json['approval_required'] == true,
      guestRegistrationRequired: json['guest_registration_required'] == true,
      securityDepositRequired: json['security_deposit_required'] == true,
      maxReservationsPerUnitPerMonth:
          (json['max_reservations_per_unit_per_month'] as num?)?.toInt(),
      notes: json['notes']?.toString(),
    );
  }
}

String _formatTime(String value) {
  final parts = value.split(':');
  if (parts.length < 2) return value;
  final hour = int.tryParse(parts[0]) ?? 0;
  final minute = int.tryParse(parts[1]) ?? 0;
  final period = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  if (minute == 0) {
    return '$hour12 $period';
  }
  return '$hour12:${minute.toString().padLeft(2, '0')} $period';
}
