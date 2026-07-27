import 'dart:convert';

class ResidentCalendarReminder {
  const ResidentCalendarReminder({
    required this.id,
    required this.title,
    required this.date,
    this.time,
    this.notes,
    this.createdAt,
  });

  final String id;
  final String title;
  final String date;
  final String? time;
  final String? notes;
  final String? createdAt;

  bool get hasTime => time != null && time!.trim().isNotEmpty;

  DateTime get startsAt {
    final dateParts = date.split('-').map(int.parse).toList();
    final base = DateTime(dateParts[0], dateParts[1], dateParts[2]);
    if (!hasTime) return base;

    final timeParts = time!.split(':').map(int.parse).toList();
    return DateTime(
      base.year,
      base.month,
      base.day,
      timeParts[0],
      timeParts.length > 1 ? timeParts[1] : 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'date': date,
      if (time != null && time!.trim().isNotEmpty) 'time': time,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
    };
  }

  factory ResidentCalendarReminder.fromJson(Map<String, dynamic> json) {
    return ResidentCalendarReminder(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      time: json['time']?.toString(),
      notes: json['notes']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  String toStorageString() => jsonEncode(toJson());

  static ResidentCalendarReminder? fromStorageString(String value) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map<String, dynamic>) {
        return ResidentCalendarReminder.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }
}

class ResidentCalendarReminderDraft {
  const ResidentCalendarReminderDraft({
    required this.title,
    required this.date,
    this.time,
    this.notes,
  });

  final String title;
  final DateTime date;
  final DateTime? time;
  final String? notes;

  String get dateKey =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String? get timeKey => time == null
      ? null
      : '${time!.hour.toString().padLeft(2, '0')}:${time!.minute.toString().padLeft(2, '0')}';
}
