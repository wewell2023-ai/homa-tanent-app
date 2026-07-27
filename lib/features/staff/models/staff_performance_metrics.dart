class StaffPerformanceMetrics {
  const StaffPerformanceMetrics({
    this.completedTasks = 0,
    this.completedInspections = 0,
    this.averageCompletionMinutes = 0,
    this.overdueCompletionCount = 0,
    this.shiftHours = 0,
  });

  final int completedTasks;
  final int completedInspections;
  final double averageCompletionMinutes;
  final int overdueCompletionCount;
  final double shiftHours;

  StaffPerformanceMetrics copyWith({
    int? completedTasks,
    int? completedInspections,
    double? averageCompletionMinutes,
    int? overdueCompletionCount,
    double? shiftHours,
  }) {
    return StaffPerformanceMetrics(
      completedTasks: completedTasks ?? this.completedTasks,
      completedInspections: completedInspections ?? this.completedInspections,
      averageCompletionMinutes:
          averageCompletionMinutes ?? this.averageCompletionMinutes,
      overdueCompletionCount:
          overdueCompletionCount ?? this.overdueCompletionCount,
      shiftHours: shiftHours ?? this.shiftHours,
    );
  }

  Map<String, dynamic> toJson() => {
        'completed_tasks': completedTasks,
        'completed_inspections': completedInspections,
        'average_completion_minutes': averageCompletionMinutes,
        'overdue_completion_count': overdueCompletionCount,
        'shift_hours': shiftHours,
      };

  factory StaffPerformanceMetrics.fromJson(Map<String, dynamic> json) {
    return StaffPerformanceMetrics(
      completedTasks: json['completed_tasks'] as int? ?? 0,
      completedInspections: json['completed_inspections'] as int? ?? 0,
      averageCompletionMinutes:
          (json['average_completion_minutes'] as num?)?.toDouble() ?? 0,
      overdueCompletionCount: json['overdue_completion_count'] as int? ?? 0,
      shiftHours: (json['shift_hours'] as num?)?.toDouble() ?? 0,
    );
  }
}
