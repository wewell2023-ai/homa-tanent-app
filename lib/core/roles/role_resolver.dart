import '../../features/onboarding/models/resident_session.dart';
import 'app_role.dart';

List<AppRole> resolveAvailableRoles(ResidentSession? session) {
  if (session == null) return const [];

  final roles = <AppRole>[];

  final hasResidentAccess = session.isVerified &&
      (session.occupancies.isNotEmpty || session.residentBuildings.isNotEmpty);
  if (hasResidentAccess) {
    roles.add(AppRole.resident);
  }

  var hasStaff = false;
  var hasManager = false;
  for (final building in session.staffBuildings) {
    if (building.isManager) {
      hasManager = true;
    } else {
      hasStaff = true;
    }
  }

  if (hasStaff) roles.add(AppRole.staff);
  if (hasManager) roles.add(AppRole.manager);

  return roles;
}

AppRole resolveDefaultRole(ResidentSession? session, AppRole? persisted) {
  final available = resolveAvailableRoles(session);
  if (available.isEmpty) return AppRole.resident;
  if (persisted != null && available.contains(persisted)) {
    return persisted;
  }
  if (available.contains(AppRole.resident)) return AppRole.resident;
  if (available.contains(AppRole.staff)) return AppRole.staff;
  return available.first;
}
