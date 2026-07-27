import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lightweight signal for 401 responses without coupling Dio to auth state.
final authEventsProvider =
    NotifierProvider<AuthEventsNotifier, int>(AuthEventsNotifier.new);

class AuthEventsNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void notifyUnauthorized() => state++;
}
