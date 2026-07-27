import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final service = ConnectivityService();
  ref.onDispose(service.dispose);
  return service;
});

final connectivityOnlineProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).onlineStream;
});

class ConnectivityService {
  ConnectivityService() {
    _subscription = Connectivity().onConnectivityChanged.listen((results) {
      final online = _isOnline(results);
      if (online != _online) {
        _online = online;
        _controller.add(online);
      }
    });
    _bootstrap();
  }

  final _controller = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _online = true;

  Stream<bool> get onlineStream => _controller.stream;

  bool get isOnline => _online;

  /// A successful API response proves the transport is reachable.
  /// HTTP authentication/authorization failures do not call this method.
  void markOnline() {
    if (_online) return;
    _online = true;
    _controller.add(true);
  }

  Future<void> _bootstrap() async {
    final results = await Connectivity().checkConnectivity();
    _online = _isOnline(results);
    _controller.add(_online);
  }

  bool _isOnline(List<ConnectivityResult> results) {
    return results.any(
      (r) =>
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet ||
          r == ConnectivityResult.vpn,
    );
  }

  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}
