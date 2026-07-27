import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/config/api_config.dart';
import 'package:building_management_app/config/app_environment.dart';

void main() {
  group('ApiConfig.resolve', () {
    test('uses the debug dart-define when provided', () {
      final resolved = ApiConfig.resolve(
        const AppEnvironment(
          buildMode: AppBuildMode.debug,
          apiBaseUrlDefine: 'https://staging.homai.ca/api/v1/',
          allowInsecureDevelopmentApi: false,
        ),
      );

      expect(resolved.baseUrl, 'https://staging.homai.ca/api/v1');
      expect(resolved.usedProductionDefault, isFalse);
    });

    test('keeps debug configuration error when define is missing', () {
      expect(
        () => ApiConfig.resolve(
          const AppEnvironment(
            buildMode: AppBuildMode.debug,
            apiBaseUrlDefine: '',
            allowInsecureDevelopmentApi: false,
          ),
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('API_BASE_URL is required in debug builds'),
          ),
        ),
      );
    });

    test('uses the production default in release without a define', () {
      final resolved = ApiConfig.resolve(
        const AppEnvironment(
          buildMode: AppBuildMode.release,
          apiBaseUrlDefine: '',
          allowInsecureDevelopmentApi: false,
        ),
      );

      expect(resolved.baseUrl, ApiConfig.productionBaseUrl);
      expect(resolved.usedProductionDefault, isTrue);
    });

    test('allows a secure release override from dart-define', () {
      final resolved = ApiConfig.resolve(
        const AppEnvironment(
          buildMode: AppBuildMode.release,
          apiBaseUrlDefine: 'https://edge.homai.ca/api/v1',
          allowInsecureDevelopmentApi: false,
        ),
      );

      expect(resolved.baseUrl, 'https://edge.homai.ca/api/v1');
      expect(resolved.usedProductionDefault, isFalse);
    });

    test('rejects insecure raw IPs in release overrides', () {
      expect(
        () => ApiConfig.resolve(
          const AppEnvironment(
            buildMode: AppBuildMode.release,
            apiBaseUrlDefine: 'http://35.230.71.5/api/v1',
            allowInsecureDevelopmentApi: false,
          ),
        ),
        throwsStateError,
      );
    });

    test('uses the production default in profile without a define', () {
      final resolved = ApiConfig.resolve(
        const AppEnvironment(
          buildMode: AppBuildMode.profile,
          apiBaseUrlDefine: '',
          allowInsecureDevelopmentApi: false,
        ),
      );

      expect(resolved.baseUrl, ApiConfig.productionBaseUrl);
      expect(resolved.usedProductionDefault, isTrue);
    });

    test('keeps insecure development override working in debug', () {
      final resolved = ApiConfig.resolve(
        const AppEnvironment(
          buildMode: AppBuildMode.debug,
          apiBaseUrlDefine: 'http://127.0.0.1:8000/api/v1',
          allowInsecureDevelopmentApi: true,
        ),
      );

      expect(resolved.baseUrl, 'http://127.0.0.1:8000/api/v1');
      expect(resolved.usedProductionDefault, isFalse);
    });

    test('rejects unrelated insecure hosts in release', () {
      expect(
        () => ApiConfig.resolve(
          const AppEnvironment(
            buildMode: AppBuildMode.release,
            apiBaseUrlDefine: 'http://192.168.1.10/api/v1',
            allowInsecureDevelopmentApi: false,
          ),
        ),
        throwsStateError,
      );
    });
  });
}
