import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';

class ResidentServiceVisual {
  const ResidentServiceVisual({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;
}

ResidentServiceVisual residentServiceVisual(String id) {
  return switch (id) {
    'amenities' => const ResidentServiceVisual(
      icon: CupertinoIcons.calendar,
      color: Color(0xFF14B8A6),
    ),
    'my_reservations' => const ResidentServiceVisual(
      icon: CupertinoIcons.clock_fill,
      color: Color(0xFF0EA5E9),
    ),
    'lost_found' => const ResidentServiceVisual(
      icon: CupertinoIcons.search_circle_fill,
      color: Color(0xFFF97316),
    ),
    'contact_management' => const ResidentServiceVisual(
      icon: CupertinoIcons.chat_bubble_2_fill,
      color: Color(0xFF0EA5E9),
    ),
    'announcements' => const ResidentServiceVisual(
      icon: CupertinoIcons.speaker_2_fill,
      color: AppColors.primary,
    ),
    'maintenance' => const ResidentServiceVisual(
      icon: CupertinoIcons.wrench_fill,
      color: Color(0xFF3B82F6),
    ),
    'visitor_parking' => const ResidentServiceVisual(
      icon: CupertinoIcons.car_fill,
      color: Color(0xFF22C55E),
    ),
    'billing' => const ResidentServiceVisual(
      icon: CupertinoIcons.money_dollar_circle_fill,
      color: Color(0xFF8B5CF6),
    ),
    'verifications' => const ResidentServiceVisual(
      icon: CupertinoIcons.shield_fill,
      color: Color(0xFF6366F1),
    ),
    'moves' => const ResidentServiceVisual(
      icon: CupertinoIcons.cube_box_fill,
      color: Color(0xFFF59E0B),
    ),
    'household' => const ResidentServiceVisual(
      icon: CupertinoIcons.person_2_fill,
      color: Color(0xFFEC4899),
    ),
    'my_units' => const ResidentServiceVisual(
      icon: CupertinoIcons.building_2_fill,
      color: AppColors.primary,
    ),
    _ => const ResidentServiceVisual(
      icon: CupertinoIcons.square_grid_2x2_fill,
      color: AppColors.accent,
    ),
  };
}
