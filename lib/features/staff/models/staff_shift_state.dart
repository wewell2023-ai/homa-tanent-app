enum StaffShiftStatus {
  offDuty('off_duty', 'Off duty'),
  onShift('on_shift', 'On shift'),
  onBreak('break', 'Break'),
  ended('ended', 'Shift ended');

  const StaffShiftStatus(this.value, this.label);

  final String value;
  final String label;

  static StaffShiftStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final s in StaffShiftStatus.values) {
      if (s.value == raw) return s;
    }
    return null;
  }
}

class StaffShiftRecord {
  const StaffShiftRecord({
    required this.status,
    this.startTime,
    this.breakTime,
    this.endTime,
    this.lastActiveAt,
  });

  final StaffShiftStatus status;
  final DateTime? startTime;
  final DateTime? breakTime;
  final DateTime? endTime;
  final DateTime? lastActiveAt;

  bool get isOnShift =>
      status == StaffShiftStatus.onShift || status == StaffShiftStatus.onBreak;

  Map<String, dynamic> toJson() => {
        'status': status.value,
        'start_time': startTime?.toIso8601String(),
        'break_time': breakTime?.toIso8601String(),
        'end_time': endTime?.toIso8601String(),
        'last_active_at': lastActiveAt?.toIso8601String(),
      };

  factory StaffShiftRecord.fromJson(Map<String, dynamic> json) {
    return StaffShiftRecord(
      status: StaffShiftStatus.tryParse(json['status'] as String?) ??
          StaffShiftStatus.offDuty,
      startTime: json['start_time'] != null
          ? DateTime.parse(json['start_time'] as String)
          : null,
      breakTime: json['break_time'] != null
          ? DateTime.parse(json['break_time'] as String)
          : null,
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'] as String)
          : null,
      lastActiveAt: json['last_active_at'] != null
          ? DateTime.parse(json['last_active_at'] as String)
          : null,
    );
  }

  StaffShiftRecord copyWith({
    StaffShiftStatus? status,
    DateTime? startTime,
    DateTime? breakTime,
    DateTime? endTime,
    DateTime? lastActiveAt,
  }) {
    return StaffShiftRecord(
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      breakTime: breakTime ?? this.breakTime,
      endTime: endTime ?? this.endTime,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
    );
  }
}
