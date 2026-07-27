import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Local onboarding-only state.
///
/// This stays in Flutter until the ownership/occupancy onboarding payload is
/// wired to the backend.
final ownerLivesInUnitProvider = StateProvider<bool?>((ref) => null);
