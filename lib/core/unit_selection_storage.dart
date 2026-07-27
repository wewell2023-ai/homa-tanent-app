import 'package:shared_preferences/shared_preferences.dart';

class ResidentUnitSelectionStorage {
  static const _prefix = 'resident_selected_unit';

  String _key({required String userId, required String buildingId}) {
    return '$_prefix:$userId:$buildingId';
  }

  Future<String?> read({
    required String userId,
    required String buildingId,
  }) async {
    if (userId.isEmpty || buildingId.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key(userId: userId, buildingId: buildingId));
  }

  Future<void> write({
    required String userId,
    required String buildingId,
    required String unitId,
  }) async {
    if (userId.isEmpty || buildingId.isEmpty || unitId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(userId: userId, buildingId: buildingId),
      unitId,
    );
  }
}
