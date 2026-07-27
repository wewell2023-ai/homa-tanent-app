import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/active_building_provider.dart';
import '../../amenities/services/amenities_service.dart';
import '../../announcements/services/announcements_service.dart';
import '../../announcements/widgets/announcement_badges.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';
import '../../onboarding/models/resident_session.dart';
import '../../guest_suites/models/guest_suite.dart';
import '../../guest_suites/services/guest_suite_service.dart';
import '../../maintenance/models/maintenance_request.dart';
import '../../maintenance/services/maintenance_service.dart';
import '../../moves/models/move_models.dart';
import '../../moves/services/move_service.dart';
import '../../moves/utils/move_helpers.dart';
import '../../visitor_parking/services/visitor_parking_service.dart';
import '../models/resident_calendar_event.dart';
import '../models/resident_calendar_reminder.dart';
import '../services/resident_calendar_reminder_storage.dart';
import '../../../core/debug/auth_debug.dart';

final residentCalendarRemindersProvider =
    AsyncNotifierProvider.autoDispose<
      ResidentCalendarReminderController,
      List<ResidentCalendarReminder>
    >(ResidentCalendarReminderController.new);

final residentCalendarEventsProvider =
    FutureProvider.autoDispose<List<ResidentCalendarEvent>>((ref) async {
      final auth = ref.watch(authProvider);
      final buildingId = ref.watch(activeBuildingIdProvider);
      final unitId = ref.watch(activeUnitIdProvider);
      final session = auth.resident;
      if (!auth.isAuthenticated || session == null || buildingId == null) {
        return const [];
      }

      final access = PropertyAccess.fromSession(
        session: session,
        buildingId: buildingId,
        unitId: unitId,
      );
      final roleLabel = access.productRoleLabel.toLowerCase();
      final unitNumber = _selectedUnitNumber(session, buildingId, unitId);
      final announcementsQuery = <String, dynamic>{
        'building_id': buildingId,
        'occupancy_role': roleLabel,
      };
      if (unitId != null && unitId.isNotEmpty) {
        announcementsQuery['unit_id'] = unitId;
      }

      final remindersFuture = ref.watch(
        residentCalendarRemindersProvider.future,
      );

      final announcements = await _safeLoad(() async {
        final service = ref.read(announcementsServiceProvider);
        return service.list(queryParameters: announcementsQuery);
      }, source: 'announcements');

      final amenities = await _safeLoad(
        () => ref.read(amenitiesServiceProvider).listMy(),
        source: 'amenity-reservations',
      );

      final guestSuites = await _safeLoad(
        () => ref.read(guestSuiteServiceProvider).listMyReservations(),
        source: 'guest-suite-reservations',
      );

      final visitorPasses = await _safeLoad(
        () => ref.read(visitorParkingServiceProvider).listMy(),
        source: 'visitor-parking-passes',
      );

      final moves = await _safeLoad(
        () => ref.read(moveServiceProvider).listMy(),
        source: 'moves',
      );

      final maintenance = await _safeLoad(
        () => ref.read(maintenanceServiceProvider).listMy(),
        source: 'maintenance-requests',
      );

      final reminders = await remindersFuture;

      final events =
          <ResidentCalendarEvent>[
            ..._announcementEvents(
              announcements,
              buildingId: buildingId,
              unitId: unitId,
              unitNumber: unitNumber,
              roleLabel: roleLabel,
            ),
            ..._amenityEvents(amenities, unitNumber: unitNumber),
            ..._guestSuiteEvents(guestSuites, unitNumber: unitNumber),
            ..._visitorParkingEvents(visitorPasses, unitNumber: unitNumber),
            ..._moveEvents(moves, unitNumber: unitNumber),
            ..._maintenanceEvents(maintenance, unitNumber: unitNumber),
            ..._reminderEvents(reminders),
          ]..sort((a, b) {
            final byDate = a.startLocal.compareTo(b.startLocal);
            if (byDate != 0) return byDate;
            return a.title.compareTo(b.title);
          });

      return events;
    });

class ResidentCalendarReminderController
    extends AutoDisposeAsyncNotifier<List<ResidentCalendarReminder>> {
  final _storage = ResidentCalendarReminderStorage();

  @override
  Future<List<ResidentCalendarReminder>> build() async {
    final auth = ref.watch(authProvider);
    final buildingId = ref.watch(activeBuildingIdProvider);
    final session = auth.resident;
    if (!auth.isAuthenticated || session == null || buildingId == null) {
      return const [];
    }
    return _storage.read(userId: session.user.id, buildingId: buildingId);
  }

  Future<void> addReminder(ResidentCalendarReminderDraft draft) async {
    final auth = ref.read(authProvider);
    final buildingId = ref.read(activeBuildingIdProvider);
    final session = auth.resident;
    if (!auth.isAuthenticated ||
        session == null ||
        buildingId == null ||
        buildingId.isEmpty) {
      return;
    }

    final current = state.valueOrNull ?? const [];
    final reminder = ResidentCalendarReminder(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: draft.title.trim(),
      date: draft.dateKey,
      time: draft.timeKey,
      notes: (() {
        final value = draft.notes?.trim();
        if (value == null || value.isEmpty) return null;
        return value;
      })(),
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    final updated = [...current, reminder];
    state = AsyncData(updated);
    await _storage.write(
      userId: session.user.id,
      buildingId: buildingId,
      reminders: updated,
    );
  }
}

Future<List<T>> _safeLoad<T>(
  Future<List<T>> Function() loader, {
  required String source,
}) async {
  try {
    return await loader();
  } on DioException catch (error, stackTrace) {
    logDioException(error, stackTrace);
    if (kDebugMode) {
      debugPrint('[Calendar] $source failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    return <T>[];
  } catch (error, stackTrace) {
    if (kDebugMode) {
      debugPrint('[Calendar] $source failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    return <T>[];
  }
}

String? _selectedUnitNumber(
  ResidentSession session,
  String buildingId,
  String? unitId,
) {
  if (unitId == null || unitId.isEmpty) return null;

  for (final occupancy in session.occupancies) {
    if (occupancy.unitId == unitId && occupancy.buildingId == buildingId) {
      return occupancy.unitNumber;
    }
  }

  return null;
}

List<ResidentCalendarEvent> _announcementEvents(
  List<BuildingAnnouncement> announcements, {
  required String buildingId,
  required String? unitId,
  required String? unitNumber,
  required String roleLabel,
}) {
  return announcements
      .where((announcement) => announcement.startsAt != null)
      .where(
        (announcement) =>
            announcement.allUnits ||
            (unitId != null && announcement.unitIds.contains(unitId)),
      )
      .where(
        (announcement) => _announcementAudienceMatches(announcement, roleLabel),
      )
      .map(
        (announcement) => ResidentCalendarEvent(
          id: 'announcement-${announcement.id}',
          title: announcement.title.trim().isEmpty
              ? 'Announcement'
              : announcement.title.trim(),
          kind: ResidentCalendarEventKind.announcement,
          source: announcement.allUnits
              ? ResidentCalendarEventSource.building
              : ResidentCalendarEventSource.unit,
          startsAt:
              DateTime.tryParse(announcement.startsAt!)?.toLocal() ??
              DateTime.now(),
          endsAt: DateTime.tryParse(announcement.expiresAt ?? ''),
          category: announcementTypeLabel(announcement.type),
          location: announcement.allUnits
              ? 'Building'
              : (unitNumber != null ? 'Unit $unitNumber' : 'Unit'),
          status: announcement.isScheduled ? 'Scheduled' : 'Published',
          summary: announcement.preview ?? announcement.body,
          unitId: unitId,
          buildingId: buildingId,
          allDay: false,
        ),
      )
      .toList();
}

bool _announcementAudienceMatches(
  BuildingAnnouncement announcement,
  String roleLabel,
) {
  final audience = announcement.audiences
      .map((item) => item.toLowerCase())
      .toSet();
  final roleAudiences = switch (roleLabel) {
    'owner' => const {'owners'},
    _ => const {'tenants', 'residents'},
  };

  if (audience.isEmpty) return true;
  return audience.intersection(roleAudiences).isNotEmpty;
}

List<ResidentCalendarEvent> _amenityEvents(
  List<AmenityReservation> reservations, {
  required String? unitNumber,
}) {
  return reservations
      .where((reservation) => reservation.startsAt.isNotEmpty)
      .map(
        (reservation) => ResidentCalendarEvent(
          id: 'amenity-${reservation.id}',
          title: reservation.displayAmenityName,
          kind: ResidentCalendarEventKind.amenityReservation,
          source: ResidentCalendarEventSource.unit,
          startsAt:
              DateTime.tryParse(reservation.startsAt)?.toLocal() ??
              DateTime.now(),
          endsAt: DateTime.tryParse(reservation.endsAt)?.toLocal(),
          category: amenityTypeLabel(reservation.displayAmenityType),
          location: unitNumber != null ? 'Unit $unitNumber' : 'Unit',
          status: reservationStatusLabel(reservation.status),
          summary: reservation.notes,
          allDay: false,
        ),
      )
      .toList();
}

List<ResidentCalendarEvent> _guestSuiteEvents(
  List<GuestSuiteReservation> reservations, {
  required String? unitNumber,
}) {
  return reservations
      .map(
        (reservation) => ResidentCalendarEvent(
          id: 'guest-suite-${reservation.id}',
          title: reservation.suiteName,
          kind: ResidentCalendarEventKind.guestSuiteReservation,
          source: ResidentCalendarEventSource.unit,
          startsAt: DateTime(
            reservation.checkIn.year,
            reservation.checkIn.month,
            reservation.checkIn.day,
          ),
          endsAt: DateTime(
            reservation.checkOut.year,
            reservation.checkOut.month,
            reservation.checkOut.day,
          ),
          category: 'Guest suite',
          location: unitNumber != null ? 'Unit $unitNumber' : 'Unit',
          status: reservation.status.label,
          summary: reservation.notes,
          allDay: true,
        ),
      )
      .toList();
}

List<ResidentCalendarEvent> _visitorParkingEvents(
  List<VisitorParkingPass> passes, {
  required String? unitNumber,
}) {
  return passes
      .where((pass) => pass.startsAt.isNotEmpty)
      .map(
        (pass) => ResidentCalendarEvent(
          id: 'visitor-parking-${pass.id}',
          title: pass.licensePlate.isNotEmpty
              ? pass.licensePlate
              : 'Visitor pass',
          kind: ResidentCalendarEventKind.visitorParking,
          source: ResidentCalendarEventSource.unit,
          startsAt:
              DateTime.tryParse(pass.startsAt)?.toLocal() ?? DateTime.now(),
          endsAt: DateTime.tryParse(pass.expiresAt)?.toLocal(),
          category: 'Visitor parking',
          location: unitNumber != null ? 'Unit $unitNumber' : 'Unit',
          status: visitorPassHomeStatusLabel(pass),
          summary: pass.visitorName,
          allDay: false,
        ),
      )
      .toList();
}

List<ResidentCalendarEvent> _moveEvents(
  List<ResidentMoveRequest> moves, {
  required String? unitNumber,
}) {
  return moves
      .where((move) => move.requestedDate.isNotEmpty)
      .map(
        (move) => ResidentCalendarEvent(
          id: 'move-${move.id}',
          title: move.moveTypeLabel,
          kind: ResidentCalendarEventKind.move,
          source: ResidentCalendarEventSource.unit,
          startsAt:
              DateTime.tryParse(move.scheduledDate ?? move.requestedDate) ??
              DateTime.now(),
          category: 'Move',
          location: unitNumber != null ? 'Unit $unitNumber' : 'Unit',
          status: moveStatusLabel(move.status),
          summary: move.residentNotes,
          allDay: true,
        ),
      )
      .toList();
}

List<ResidentCalendarEvent> _maintenanceEvents(
  List<MaintenanceRequest> requests, {
  required String? unitNumber,
}) {
  return requests
      .where((request) => request.requestedAt.isNotEmpty)
      .map(
        (request) => ResidentCalendarEvent(
          id: 'maintenance-${request.id}',
          title: request.title.trim().isEmpty
              ? 'Maintenance request'
              : request.title.trim(),
          kind: ResidentCalendarEventKind.maintenance,
          source: request.scope == 'building'
              ? ResidentCalendarEventSource.building
              : ResidentCalendarEventSource.unit,
          startsAt:
              DateTime.tryParse(
                request.confirmedAt ??
                    request.assignedAt ??
                    request.publishedAt ??
                    request.requestedAt,
              )?.toLocal() ??
              DateTime.now(),
          category: _label(request.category),
          location: request.scope == 'building'
              ? 'Building / Common Area'
              : (unitNumber != null ? 'Unit $unitNumber' : 'Unit'),
          status: _maintenanceStatusLabel(request),
          summary: request.description,
          unitId: request.unitId,
          buildingId: request.buildingId,
          allDay: false,
        ),
      )
      .toList();
}

List<ResidentCalendarEvent> _reminderEvents(
  List<ResidentCalendarReminder> reminders,
) {
  return reminders.map((reminder) {
    return ResidentCalendarEvent(
      id: 'reminder-${reminder.id}',
      title: reminder.title.trim().isEmpty ? 'Reminder' : reminder.title.trim(),
      kind: ResidentCalendarEventKind.reminder,
      source: ResidentCalendarEventSource.personal,
      startsAt: reminder.startsAt,
      category: 'Reminder',
      location: 'Personal',
      status: reminder.hasTime ? 'Scheduled' : 'All day',
      summary: reminder.notes,
      allDay: !reminder.hasTime,
    );
  }).toList();
}

String _label(String value) {
  return value
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}

String _maintenanceStatusLabel(MaintenanceRequest request) {
  if (request.status == 'resolved' || request.status == 'closed') {
    return 'Completed';
  }
  if (request.status == 'in_progress') return 'In progress';
  if (_maintenanceLifecycleIndex(request) >= 3) return 'Scheduled';
  if (_maintenanceLifecycleIndex(request) >= 2) return 'Work order';
  if (_maintenanceLifecycleIndex(request) >= 1) return 'Under review';
  return 'Submitted';
}

int _maintenanceLifecycleIndex(MaintenanceRequest request) {
  if (request.status == 'resolved' || request.status == 'closed') return 5;
  if (request.status == 'in_progress') return 4;
  final events = request.events;
  if (events.any((event) => event.type == 'scheduled') ||
      events.any(
        (event) => (event.message ?? '').toLowerCase().contains('scheduled'),
      )) {
    return 3;
  }
  if (request.workOrderId != null ||
      request.triageStatus == 'converted' ||
      request.triageStatus == 'merged' ||
      events.any((event) => event.type == 'assigned')) {
    return 2;
  }
  if (request.confirmedAt != null ||
      request.triageStatus == 'under_review' ||
      events.any((event) => event.type == 'confirmed')) {
    return 1;
  }
  return 0;
}
