export 'guest_suite_policy.dart';

class GuestSuite {
  const GuestSuite({
    required this.id,
    required this.name,
    required this.description,
    required this.photoUrl,
    required this.photos,
    required this.capacity,
    required this.bedrooms,
    required this.bathrooms,
    required this.nightlyRate,
    required this.cleaningFee,
    required this.securityDeposit,
    required this.available,
    required this.amenities,
    required this.houseRules,
  });

  final String id;
  final String name;
  final String description;
  final String photoUrl;
  final List<String> photos;
  final int capacity;
  final int bedrooms;
  final int bathrooms;
  final int nightlyRate;
  final int cleaningFee;
  final int securityDeposit;
  final bool available;
  final List<String> amenities;
  final List<String> houseRules;

  factory GuestSuite.fromJson(Map<String, dynamic> json) {
    final photos = (json['photos'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .where((item) => item.isNotEmpty)
        .toList();
    final rules = _stringList(json['rules']);
    return GuestSuite(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Guest Suite',
      description: json['description']?.toString() ?? '',
      photoUrl: photos.isNotEmpty ? photos.first : '',
      photos: photos,
      capacity: (json['capacity'] as num?)?.toInt() ?? 1,
      bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (json['bathrooms'] as num?)?.toInt() ?? 0,
      nightlyRate: _moneyToInt(json['nightly_rate']),
      cleaningFee: _moneyToInt(json['cleaning_fee']),
      securityDeposit: _moneyToInt(json['security_deposit']),
      available: json['status']?.toString() == 'active',
      amenities: _stringList(json['amenities']),
      houseRules: rules.isEmpty ? _stringList(json['house_rules']) : rules,
    );
  }
}

class GuestSuiteCalendarMonth {
  const GuestSuiteCalendarMonth({
    required this.month,
    required this.reservedDates,
  });

  final String month;
  final Set<String> reservedDates;

  factory GuestSuiteCalendarMonth.fromJson(Map<String, dynamic> json) {
    final reserved = (json['reserved_dates'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toSet();
    return GuestSuiteCalendarMonth(
      month: json['month']?.toString() ?? '',
      reservedDates: reserved,
    );
  }

  bool isReserved(DateTime date) {
    return reservedDates.contains(_isoDate(date));
  }
}

class GuestSuiteReservation {
  const GuestSuiteReservation({
    required this.id,
    required this.suiteId,
    required this.suiteName,
    required this.checkIn,
    required this.checkOut,
    required this.guests,
    required this.status,
    required this.nightlyRate,
    required this.nights,
    required this.subtotal,
    required this.cleaningFee,
    required this.depositAmount,
    required this.taxAmount,
    required this.totalAmount,
    required this.notes,
    required this.paymentStatus,
    required this.createdAt,
  });

  final String id;
  final String suiteId;
  final String suiteName;
  final DateTime checkIn;
  final DateTime checkOut;
  final int guests;
  final GuestSuiteReservationStatus status;
  final int nightlyRate;
  final int nights;
  final int subtotal;
  final int cleaningFee;
  final int depositAmount;
  final int taxAmount;
  final int totalAmount;
  final String? notes;
  final String? paymentStatus;
  final DateTime? createdAt;

  String get reservationNumber {
    final compact = id.replaceAll('-', '').toUpperCase();
    return compact.length <= 8 ? compact : compact.substring(0, 8);
  }

  int get totalCost => totalAmount > 0
      ? totalAmount
      : subtotal + cleaningFee + depositAmount + taxAmount;

  bool get isActiveStay {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(checkIn.year, checkIn.month, checkIn.day);
    final end = DateTime(checkOut.year, checkOut.month, checkOut.day);
    return !status.isTerminal &&
        (status == GuestSuiteReservationStatus.checkedIn ||
            (!today.isBefore(start) && today.isBefore(end)));
  }

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (isActiveStay) {
      final end = DateTime(checkOut.year, checkOut.month, checkOut.day);
      return end.difference(today).inDays.clamp(0, 999);
    }
    final start = DateTime(checkIn.year, checkIn.month, checkIn.day);
    return start.difference(today).inDays.clamp(0, 999);
  }

  factory GuestSuiteReservation.fromJson(Map<String, dynamic> json) {
    final suiteJson = json['guest_suite'];
    final suite = suiteJson is Map<String, dynamic>
        ? GuestSuite.fromJson(suiteJson)
        : null;
    final checkIn =
        DateTime.tryParse(json['check_in_date']?.toString() ?? '') ??
        DateTime.now();
    final checkOut =
        DateTime.tryParse(json['check_out_date']?.toString() ?? '') ??
        checkIn.add(const Duration(days: 1));
    final nights = (json['nights'] as num?)?.toInt() ??
        checkOut.difference(checkIn).inDays.clamp(1, 365);

    return GuestSuiteReservation(
      id: json['id']?.toString() ?? '',
      suiteId: json['guest_suite_id']?.toString() ?? suite?.id ?? '',
      suiteName: suite?.name ?? 'Guest Suite',
      checkIn: checkIn,
      checkOut: checkOut,
      guests: _guestCountFromNotes(json['notes']?.toString()),
      status: GuestSuiteReservationStatusApi.fromApi(
        json['status']?.toString(),
      ),
      nightlyRate: suite?.nightlyRate ??
          (nights > 0
              ? (_moneyToInt(json['subtotal']) / nights).round()
              : _moneyToInt(json['subtotal'])),
      nights: nights,
      subtotal: _moneyToInt(json['subtotal']),
      cleaningFee: _moneyToInt(json['cleaning_fee']),
      depositAmount: _moneyToInt(json['deposit_amount']),
      taxAmount: _moneyToInt(json['tax_amount']),
      totalAmount: _moneyToInt(json['total_amount']),
      notes: json['notes']?.toString(),
      paymentStatus: json['payment_status']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

enum GuestSuiteReservationStatus {
  confirmed,
  pendingApproval,
  upcoming,
  checkedIn,
  completed,
  cancelled,
  rejected,
}

extension GuestSuiteReservationStatusApi on GuestSuiteReservationStatus {
  static GuestSuiteReservationStatus fromApi(String? status) {
    return switch (status) {
      'pending' => GuestSuiteReservationStatus.pendingApproval,
      'approved' => GuestSuiteReservationStatus.upcoming,
      'confirmed' => GuestSuiteReservationStatus.confirmed,
      'checked_in' => GuestSuiteReservationStatus.checkedIn,
      'completed' => GuestSuiteReservationStatus.completed,
      'cancelled' => GuestSuiteReservationStatus.cancelled,
      'rejected' => GuestSuiteReservationStatus.rejected,
      _ => GuestSuiteReservationStatus.pendingApproval,
    };
  }
}

extension GuestSuiteReservationStatusState on GuestSuiteReservationStatus {
  bool get isTerminal {
    return switch (this) {
      GuestSuiteReservationStatus.completed ||
      GuestSuiteReservationStatus.cancelled ||
      GuestSuiteReservationStatus.rejected => true,
      _ => false,
    };
  }

  bool get isVisibleOnHome {
    return switch (this) {
      GuestSuiteReservationStatus.pendingApproval ||
      GuestSuiteReservationStatus.upcoming ||
      GuestSuiteReservationStatus.checkedIn ||
      GuestSuiteReservationStatus.confirmed => true,
      _ => false,
    };
  }
}

extension GuestSuiteReservationStatusLabel on GuestSuiteReservationStatus {
  String get label {
    return switch (this) {
      GuestSuiteReservationStatus.confirmed => 'Approved',
      GuestSuiteReservationStatus.pendingApproval => 'Pending',
      GuestSuiteReservationStatus.upcoming => 'Approved',
      GuestSuiteReservationStatus.checkedIn => 'Active',
      GuestSuiteReservationStatus.completed => 'Completed',
      GuestSuiteReservationStatus.cancelled => 'Cancelled',
      GuestSuiteReservationStatus.rejected => 'Rejected',
    };
  }
}

GuestSuiteReservation? primaryGuestSuiteReservation(
  List<GuestSuiteReservation> reservations,
) {
  final visible =
      reservations.where((item) => item.status.isVisibleOnHome).toList();
  if (visible.isEmpty) return null;

  int priority(GuestSuiteReservation reservation) {
    if (reservation.isActiveStay ||
        reservation.status == GuestSuiteReservationStatus.checkedIn) {
      return 0;
    }
    if (reservation.status == GuestSuiteReservationStatus.pendingApproval) {
      return 1;
    }
    return 2;
  }

  visible.sort((a, b) {
    final byPriority = priority(a).compareTo(priority(b));
    if (byPriority != 0) return byPriority;
    return a.checkIn.compareTo(b.checkIn);
  });
  return visible.first;
}

GuestSuiteReservation? currentGuestSuiteReservation(
  List<GuestSuiteReservation> reservations,
) {
  for (final reservation in reservations) {
    if (reservation.isActiveStay ||
        reservation.status == GuestSuiteReservationStatus.checkedIn) {
      return reservation;
    }
  }
  return null;
}

GuestSuiteReservation? upcomingGuestSuiteReservation(
  List<GuestSuiteReservation> reservations,
) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final candidates = reservations.where((reservation) {
    if (reservation.status.isTerminal) return false;
    if (reservation.isActiveStay) return false;
    final start = DateTime(
      reservation.checkIn.year,
      reservation.checkIn.month,
      reservation.checkIn.day,
    );
    return !start.isBefore(today);
  }).toList()
    ..sort((a, b) => a.checkIn.compareTo(b.checkIn));
  return candidates.isEmpty ? null : candidates.first;
}

List<GuestSuiteReservation> guestSuiteReservationHistory(
  List<GuestSuiteReservation> reservations, {
  int limit = 3,
}) {
  final history = reservations
      .where((reservation) => reservation.status.isTerminal)
      .toList()
    ..sort((a, b) => b.checkOut.compareTo(a.checkOut));
  return history.take(limit).toList();
}

int _guestCountFromNotes(String? notes) {
  if (notes == null || notes.isEmpty) return 0;
  final match = RegExp(r'Guests:\s*(\d+)', caseSensitive: false).firstMatch(notes);
  if (match != null) {
    return int.tryParse(match.group(1) ?? '') ?? 0;
  }
  return 0;
}

List<String> _stringList(dynamic value) {
  if (value is List) return value.map((item) => item.toString()).toList();
  if (value is Map) {
    return value.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .toList();
  }
  return const [];
}

int _moneyToInt(dynamic value) {
  if (value is num) return value.round();
  return double.tryParse(value?.toString() ?? '')?.round() ?? 0;
}

String _isoDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String formatGuestSuiteDate(DateTime date) {
  return '${_month(date.month)} ${date.day}';
}

String _month(int month) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[month - 1];
}

String formatGuestSuiteMoney(int amount) => '\$$amount';

String guestSuiteNotesWithGuests(int guests, String? notes) {
  final trimmed = notes?.trim();
  final guestLine = 'Guests: $guests';
  if (trimmed == null || trimmed.isEmpty) return guestLine;
  if (trimmed.toLowerCase().contains('guests:')) return trimmed;
  return '$guestLine\n$trimmed';
}
