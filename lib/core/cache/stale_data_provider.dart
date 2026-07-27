import 'package:flutter_riverpod/flutter_riverpod.dart';

final staleDataFlagsProvider =
    NotifierProvider<StaleDataFlagsNotifier, Set<String>>(
  StaleDataFlagsNotifier.new,
);

class StaleDataFlagsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void mark(String key) => state = {...state, key};

  void clear(String key) {
    if (!state.contains(key)) return;
    state = {...state}..remove(key);
  }

  bool isStale(String key) => state.contains(key);
}
