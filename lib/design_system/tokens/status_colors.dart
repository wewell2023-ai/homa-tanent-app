import 'package:flutter/cupertino.dart';

enum StatusTone { success, warning, error, pending, urgent, info }

class StatusColors {
  const StatusColors({
    required this.background,
    required this.foreground,
    required this.border,
  });

  final Color background;
  final Color foreground;
  final Color border;

  static const success = StatusColors(
    background: Color(0xFFE8F5EF),
    foreground: Color(0xFF1F7A55),
    border: Color(0xFFB8E0CE),
  );

  static const warning = StatusColors(
    background: Color(0xFFFEF6E8),
    foreground: Color(0xFF9A6700),
    border: Color(0xFFF5DFA8),
  );

  static const error = StatusColors(
    background: Color(0xFFFDECEC),
    foreground: Color(0xFFB42318),
    border: Color(0xFFF5C4C4),
  );

  static const pending = StatusColors(
    background: Color(0xFFF0F2F6),
    foreground: Color(0xFF5C6578),
    border: Color(0xFFD8DCE4),
  );

  static const urgent = StatusColors(
    background: Color(0xFFFDF0EB),
    foreground: Color(0xFFC45C3E),
    border: Color(0xFFF5C9BA),
  );

  static const info = StatusColors(
    background: Color(0xFFEDF3FE),
    foreground: Color(0xFF3D6BB3),
    border: Color(0xFFC5D9F7),
  );

  static StatusColors forTone(StatusTone tone) => switch (tone) {
        StatusTone.success => success,
        StatusTone.warning => warning,
        StatusTone.error => error,
        StatusTone.pending => pending,
        StatusTone.urgent => urgent,
        StatusTone.info => info,
      };

  static StatusTone toneForStatus(String status) {
    final key = status.toLowerCase().replaceAll(' ', '_');
    return switch (key) {
      'pending' ||
      'inactive' ||
      'closed' ||
      'waiting_parts' ||
      'low' ||
      'normal' ||
      'draft' ||
      'invited' ||
      'expired' =>
        StatusTone.pending,
      'open' ||
      'suspended' ||
      'high' ||
      'important' =>
        StatusTone.warning,
      'approved' ||
      'active' ||
      'resolved' ||
      'completed' ||
      'validated' ||
      'confirmed' ||
      'verified' ||
      'published' =>
        StatusTone.success,
      'rejected' ||
      'cancelled' ||
      'revoked' ||
      'removed' ||
      'failed' =>
        StatusTone.error,
      'urgent' || 'emergency' => StatusTone.urgent,
      'assigned' ||
      'in_progress' ||
      'scheduled' ||
      'booked' =>
        StatusTone.info,
      _ => StatusTone.pending,
    };
  }

  static StatusTone toneForTimelineSeverity(String severity) {
    return switch (severity.toLowerCase()) {
      'success' => StatusTone.success,
      'warning' => StatusTone.warning,
      'info' => StatusTone.info,
      _ => StatusTone.pending,
    };
  }

  static String formatStatusLabel(String status) {
    return status
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
