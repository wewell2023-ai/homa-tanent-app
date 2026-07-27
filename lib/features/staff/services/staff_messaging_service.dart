import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/conversations/models/service_conversation.dart';
import '../../../services/api/dio_provider.dart';

final staffMessagingServiceProvider = Provider<StaffMessagingService>((ref) {
  final userId = ref.watch(authProvider).resident?.user.id;
  return StaffMessagingService(ref.watch(dioProvider), userId);
});

class StaffMessageBuckets {
  const StaffMessageBuckets({
    this.manager = const [],
    this.staff = const [],
    this.buildingOffice = const [],
  });

  final List<ServiceConversation> manager;
  final List<ServiceConversation> staff;
  final List<ServiceConversation> buildingOffice;
}

class StaffMessagingService {
  StaffMessagingService(this._dio, this._currentUserId);

  final Dio _dio;
  final String? _currentUserId;

  Future<StaffMessageBuckets> listAssignedConversations() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/manager/conversations');
    final data = response.data?['data'];
    if (data is! List) {
      return const StaffMessageBuckets();
    }

    final all = data
        .map((e) => ServiceConversation.fromJson(e as Map<String, dynamic>))
        .toList();

    final mine = all.where((c) => _isAssignedToMe(c)).toList();
    final manager = <ServiceConversation>[];
    final staff = <ServiceConversation>[];
    final office = <ServiceConversation>[];

    for (final conversation in mine) {
      final role = conversation.assignedRole?.toLowerCase() ?? '';
      if (role.contains('manager') || role.contains('assistant')) {
        manager.add(conversation);
      } else if (role.contains('maintenance') || role.contains('staff')) {
        staff.add(conversation);
      } else {
        office.add(conversation);
      }
    }

    return StaffMessageBuckets(
      manager: manager,
      staff: staff,
      buildingOffice: office,
    );
  }

  bool _isAssignedToMe(ServiceConversation conversation) {
    if (_currentUserId == null) return false;
    final assignedId = conversation.assignedToUserId;
    if (assignedId == null || assignedId.isEmpty) return false;
    return assignedId == _currentUserId;
  }
}
