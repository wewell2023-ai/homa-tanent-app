import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';

final unitsServiceProvider = Provider<UnitsService>((ref) {
  return UnitsService(ref.watch(dioProvider));
});

class UnitsService {
  UnitsService(this._dio);

  final Dio _dio;

  Future<void> claimUnit({required int unitId}) async {
    await _dio.post<void>('/units/$unitId/claim');
  }

  Future<List<Map<String, dynamic>>> listMyUnits() async {
    final response = await _dio.get<Map<String, dynamic>>('/auth/me');
    final body = response.data ?? {};
    debugPrint(
      '[/auth/me] status=${response.statusCode} '
      'payloadKeys=${body.keys.toList(growable: false)}',
    );

    final payload = body['data'] ?? body;
    final occ = payload['occupancies'];

    String? userName;
    try {
      userName = (payload['user'] != null && payload['user']['name'] != null)
          ? payload['user']['name'].toString()
          : null;
    } catch (_) {
      userName = null;
    }

    debugPrint('[/auth/me] occupanciesCount=${occ is List ? occ.length : 0}');

    if (occ is List) {
      final mapped = <Map<String, dynamic>>[];
      for (final entry in occ) {
        final item = normalizeUnitOccupancy(
          Map<String, dynamic>.from(entry as Map<String, dynamic>),
        );
        if (userName != null && userName.isNotEmpty) {
          final parts = userName.split(' ');
          item['first_name'] = parts.isNotEmpty ? parts.first : userName;
        }

        if (item['parking_stalls'] is Iterable) {
          item['parking_stalls'] = (item['parking_stalls'] as Iterable)
              .map((x) => Map<String, dynamic>.from(x as Map))
              .toList();
        }

        if (item['storage_lockers'] is Iterable) {
          item['storage_lockers'] = (item['storage_lockers'] as Iterable)
              .map((x) => Map<String, dynamic>.from(x as Map))
              .toList();
        }

        await _ensureUnitLockers(item);
        mapped.add(item);
      }

      debugPrint('[/auth/me] mappedOccupanciesCount=${mapped.length}');

      return mapped;
    }

    return const [];
  }

  Future<void> _ensureUnitLockers(Map<String, dynamic> item) async {
    final existing = item['storage_lockers'];
    if (existing is List && existing.isNotEmpty) {
      return;
    }

    final unitId = item['unit_id']?.toString();
    if (unitId == null || unitId.isEmpty) {
      return;
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/lockers/units/$unitId/lockers',
      );
      final data = response.data?['data'];
      if (data is! List || data.isEmpty) {
        return;
      }

      item['storage_lockers'] = data
          .whereType<Map>()
          .map(
            (locker) => {
              'locker_id': locker['id']?.toString(),
              'locker_number': locker['locker_number']?.toString(),
              'label': locker['label']?.toString(),
            },
          )
          .toList();
    } on DioException {
      // Older backends may not expose unit locker routes yet.
    }
  }
}

/// Flattens the unit resource used by newer `/auth/me` responses into the
/// shape consumed by the resident Unit screen. Top-level values are retained
/// when present, except empty lists are replaced by populated nested values.
Map<String, dynamic> normalizeUnitOccupancy(Map<String, dynamic> input) {
  final item = Map<String, dynamic>.from(input);
  final nestedUnit = _mapValue(item['unit']);
  if (nestedUnit == null) return item;

  for (final key in const [
    'unit_id',
    'unit_number',
    'building_id',
    'building_name',
    'buzzer_code',
    'parking_slot_number',
    'parking_stalls',
    'storage_lockers',
  ]) {
    final nestedValue = nestedUnit[key];
    if (_isMissingUnitValue(item[key]) && !_isMissingUnitValue(nestedValue)) {
      item[key] = nestedValue;
    }
  }

  if (_isMissingUnitValue(item['unit_id']) &&
      !_isMissingUnitValue(nestedUnit['id'])) {
    item['unit_id'] = nestedUnit['id'];
  }

  final nestedBuilding = _mapValue(nestedUnit['building']);
  if (_isMissingUnitValue(item['building_id']) && nestedBuilding != null) {
    item['building_id'] = nestedBuilding['id'];
  }
  if (_isMissingUnitValue(item['building_name']) && nestedBuilding != null) {
    item['building_name'] = nestedBuilding['name'];
  }

  for (final key in const [
    'parking_assignments',
    'parking_stall_assignments',
  ]) {
    if (_isMissingUnitValue(item['parking_stalls']) &&
        !_isMissingUnitValue(nestedUnit[key])) {
      item['parking_stalls'] = nestedUnit[key];
      break;
    }
  }
  for (final key in const ['lockers', 'storage_locker_assignments']) {
    if (_isMissingUnitValue(item['storage_lockers']) &&
        !_isMissingUnitValue(nestedUnit[key])) {
      item['storage_lockers'] = nestedUnit[key];
      break;
    }
  }

  return item;
}

Map<String, dynamic>? _mapValue(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

bool _isMissingUnitValue(Object? value) {
  if (value == null) return true;
  if (value is String) return value.trim().isEmpty;
  if (value is Iterable) return value.isEmpty;
  return false;
}
