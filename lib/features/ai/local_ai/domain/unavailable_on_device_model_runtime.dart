import 'on_device_model_runtime.dart';

class UnavailableOnDeviceModelRuntime implements OnDeviceModelRuntime {
  const UnavailableOnDeviceModelRuntime({
    this.reason = 'On-device model runtime is disabled.',
    this.modelName = 'unavailable',
    this.runtimeName = 'none',
  });

  final String reason;
  final String modelName;
  final String runtimeName;

  @override
  Future<OnDeviceModelStatus> getStatus() async {
    return OnDeviceModelStatus(
      available: false,
      downloaded: false,
      warmingUp: false,
      ready: false,
      unsupported: true,
      reason: reason,
      modelName: modelName,
      runtimeName: runtimeName,
      metadata: const {'kind': 'unavailable'},
    );
  }

  @override
  Future<OnDeviceModelResponse> generate(OnDeviceModelRequest request) async {
    throw StateError(reason);
  }

  @override
  Future<void> warmUp() async {}

  @override
  Future<void> cancel() async {}
}
