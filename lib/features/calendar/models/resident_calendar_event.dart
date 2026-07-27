import 'package:flutter/cupertino.dart';

enum ResidentCalendarEventSource { building, unit, personal }

enum ResidentCalendarEventKind {
  announcement,
  maintenance,
  move,
  amenityReservation,
  guestSuiteReservation,
  visitorParking,
  reminder,
}

class ResidentCalendarEvent {
  const ResidentCalendarEvent({
    required this.id,
    required this.title,
    required this.kind,
    required this.source,
    required this.startsAt,
    this.endsAt,
    this.category,
    this.location,
    this.status,
    this.summary,
    this.unitId,
    this.buildingId,
    this.allDay = false,
  });

  final String id;
  final String title;
  final ResidentCalendarEventKind kind;
  final ResidentCalendarEventSource source;
  final DateTime startsAt;
  final DateTime? endsAt;
  final String? category;
  final String? location;
  final String? status;
  final String? summary;
  final String? unitId;
  final String? buildingId;
  final bool allDay;

  DateTime get startLocal => startsAt.toLocal();

  DateTime get endLocal => (endsAt ?? startsAt).toLocal();

  DateTime get dayStart =>
      DateTime(startLocal.year, startLocal.month, startLocal.day);

  DateTime get dayEnd => DateTime(endLocal.year, endLocal.month, endLocal.day);

  bool occursOn(DateTime day) {
    final localDay = DateTime(day.year, day.month, day.day);
    return !localDay.isBefore(dayStart) && !localDay.isAfter(dayEnd);
  }

  bool occursInMonth(DateTime month) {
    final monthStart = DateTime(month.year, month.month);
    final monthEnd = DateTime(
      month.year,
      month.month + 1,
    ).subtract(const Duration(days: 1));
    return !dayEnd.isBefore(monthStart) && !dayStart.isAfter(monthEnd);
  }

  String get sourceLabel => residentCalendarSourceLabel(source);

  String get kindLabel => residentCalendarKindLabel(kind);

  String get displayTimeLabel => allDay ? 'All day' : _formatTime(startLocal);

  String get sourceBadgeLabel => sourceLabel;

  Color get sourceColor => residentCalendarSourceColor(source);
}

String residentCalendarSourceLabel(ResidentCalendarEventSource source) {
  return switch (source) {
    ResidentCalendarEventSource.building => 'Building',
    ResidentCalendarEventSource.unit => 'Unit',
    ResidentCalendarEventSource.personal => 'Personal',
  };
}

extension ResidentCalendarEventSourceLabel on ResidentCalendarEventSource {
  String get label => residentCalendarSourceLabel(this);
}

String residentCalendarKindLabel(ResidentCalendarEventKind kind) {
  return switch (kind) {
    ResidentCalendarEventKind.announcement => 'Announcement',
    ResidentCalendarEventKind.maintenance => 'Maintenance',
    ResidentCalendarEventKind.move => 'Move',
    ResidentCalendarEventKind.amenityReservation => 'Amenity reservation',
    ResidentCalendarEventKind.guestSuiteReservation => 'Guest suite',
    ResidentCalendarEventKind.visitorParking => 'Visitor parking',
    ResidentCalendarEventKind.reminder => 'Reminder',
  };
}

Color residentCalendarSourceColor(ResidentCalendarEventSource source) {
  return switch (source) {
    ResidentCalendarEventSource.building => const Color(0xFF2E6BFF),
    ResidentCalendarEventSource.unit => const Color(0xFF7C5CFF),
    ResidentCalendarEventSource.personal => const Color(0xFF0E9384),
  };
}

String _formatTime(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}
