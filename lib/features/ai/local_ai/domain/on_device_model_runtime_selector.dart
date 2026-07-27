import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mock_on_device_model_runtime.dart';
import 'on_device_model_runtime.dart';
import 'unavailable_on_device_model_runtime.dart';

abstract final class OnDeviceModelRuntimeConfig {
  static const bool localModelEnabled = bool.fromEnvironment(
    'LOCAL_MODEL_ENABLED',
    defaultValue: kDebugMode,
  );

  static const String localModelRuntimeType = String.fromEnvironment(
    'LOCAL_MODEL_RUNTIME_TYPE',
    defaultValue: 'mock',
  );
}

class OnDeviceModelRuntimeSelector {
  const OnDeviceModelRuntimeSelector({
    this.localModelEnabled = OnDeviceModelRuntimeConfig.localModelEnabled,
    this.localModelRuntimeType =
        OnDeviceModelRuntimeConfig.localModelRuntimeType,
  });

  final bool localModelEnabled;
  final String localModelRuntimeType;

  OnDeviceModelRuntime resolve() {
    if (!localModelEnabled) {
      return const UnavailableOnDeviceModelRuntime(
        reason: 'Local model runtime is disabled by config.',
      );
    }

    switch (localModelRuntimeType) {
      case 'mock':
        return MockOnDeviceModelRuntime();
      case 'none':
        return const UnavailableOnDeviceModelRuntime(
          reason: 'Local model runtime type is none.',
        );
      case 'future_gemma':
      case 'future_mlc':
      case 'future_mimik':
        return UnavailableOnDeviceModelRuntime(
          reason:
              'Local model runtime type "$localModelRuntimeType" is not implemented yet.',
          runtimeName: localModelRuntimeType,
          modelName: localModelRuntimeType,
        );
      default:
        return UnavailableOnDeviceModelRuntime(
          reason: 'Unknown local model runtime type: $localModelRuntimeType',
          runtimeName: localModelRuntimeType,
          modelName: localModelRuntimeType,
        );
    }
  }
}

final onDeviceModelRuntimeSelectorProvider =
    Provider<OnDeviceModelRuntimeSelector>((ref) {
      return const OnDeviceModelRuntimeSelector();
    });

final onDeviceModelRuntimeProvider = Provider<OnDeviceModelRuntime>((ref) {
  return ref.watch(onDeviceModelRuntimeSelectorProvider).resolve();
});
