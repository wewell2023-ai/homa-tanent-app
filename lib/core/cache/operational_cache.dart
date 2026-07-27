import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final operationalCacheProvider = Provider<OperationalCache>((ref) {
  throw UnimplementedError('Override in main');
});

/// Lightweight JSON list cache for operational reads (not a sync engine).
class OperationalCache {
  OperationalCache(this._prefs);

  final SharedPreferences _prefs;

  static Future<OperationalCache> create() async {
    return OperationalCache(await SharedPreferences.getInstance());
  }

  String _key(String id) => 'operational_cache_$id';

  Future<void> saveList(String id, List<Map<String, dynamic>> items) async {
    await _prefs.setString(_key(id), jsonEncode(items));
    await _prefs.setInt('${_key(id)}_at', DateTime.now().millisecondsSinceEpoch);
  }

  Future<List<Map<String, dynamic>>?> loadList(String id) async {
    final raw = _prefs.getString(_key(id));
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! List) return null;
    return decoded
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> clear(String id) async {
    await _prefs.remove(_key(id));
    await _prefs.remove('${_key(id)}_at');
  }
}

abstract final class OperationalCacheKeys {
  static const announcements = 'announcements';
  static const residentDashboard = 'resident_dashboard';
  static const maintenance = 'maintenance';
  static const reservations = 'reservations';
  static const notifications = 'notifications';

  static String householdMembers(String unitId) => 'household_members_$unitId';
  static String householdInvites(String unitId) => 'household_invites_$unitId';
}
