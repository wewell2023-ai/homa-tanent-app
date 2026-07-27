import 'package:shared_preferences/shared_preferences.dart';

import 'app_role.dart';

class AppRoleStorage {
  static const _key = 'app_current_role';

  Future<AppRole?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return AppRole.tryParse(prefs.getString(_key));
  }

  Future<void> write(AppRole role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, role.value);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
