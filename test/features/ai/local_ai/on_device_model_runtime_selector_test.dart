import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/ai/local_ai/domain/mock_on_device_model_runtime.dart';
import 'package:building_management_app/features/ai/local_ai/domain/on_device_model_runtime_selector.dart';
import 'package:building_management_app/features/ai/local_ai/domain/unavailable_on_device_model_runtime.dart';

void main() {
  test('selector returns mock when enabled', () {
    final selector = OnDeviceModelRuntimeSelector(
      localModelEnabled: true,
      localModelRuntimeType: 'mock',
    );

    final runtime = selector.resolve();

    expect(runtime, isA<MockOnDeviceModelRuntime>());
  });

  test('selector returns unavailable when disabled', () {
    final selector = OnDeviceModelRuntimeSelector(
      localModelEnabled: false,
      localModelRuntimeType: 'mock',
    );

    final runtime = selector.resolve();

    expect(runtime, isA<UnavailableOnDeviceModelRuntime>());
  });
}
