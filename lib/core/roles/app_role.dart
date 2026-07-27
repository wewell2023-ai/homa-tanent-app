/// UI shell selector for switching between resident, staff, and manager app chrome.
/// This is not used for resident feature authorization.
enum AppRole {
  resident('resident'),
  staff('staff'),
  manager('manager');

  const AppRole(this.value);

  final String value;

  static AppRole? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final role in AppRole.values) {
      if (role.value == raw) return role;
    }
    return null;
  }

  String get label => switch (this) {
    AppRole.resident => 'Resident',
    AppRole.staff => 'Staff',
    AppRole.manager => 'Manager',
  };
}
