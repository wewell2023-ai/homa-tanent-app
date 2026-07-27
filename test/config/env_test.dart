import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/config/api_config.dart';
import 'package:building_management_app/config/env.dart';

void main() {
  group('Env.validateApiBaseUrl', () {
    test('accepts the explicit insecure development API', () {
      expect(
        Env.validateApiBaseUrl(
          'http://127.0.0.1:8000/api/v1/',
          allowInsecure: true,
        ),
        'http://127.0.0.1:8000/api/v1',
      );
    });

    test('rejects insecure API without the explicit override', () {
      expect(
        () => Env.validateApiBaseUrl('http://127.0.0.1:8000/api/v1'),
        throwsStateError,
      );
    });

    test('rejects insecure API in release and profile modes', () {
      expect(
        () => Env.validateApiBaseUrl(
          'http://127.0.0.1:8000/api/v1',
          allowInsecure: true,
          releaseMode: true,
        ),
        throwsStateError,
      );
      expect(
        () => Env.validateApiBaseUrl(
          'http://127.0.0.1:8000/api/v1',
          allowInsecure: true,
          profileMode: true,
        ),
        throwsStateError,
      );
    });

    test('rejects local and private hosts without the override', () {
      for (final host in [
        'localhost',
        '127.0.0.1',
        '10.0.2.2',
        '192.168.1.5',
      ]) {
        expect(
          () => Env.validateApiBaseUrl('http://$host/api/v1'),
          throwsStateError,
        );
      }
    });

    test('accepts an HTTPS hostname in production mode', () {
      expect(
        Env.validateApiBaseUrl('https://api.example.com/api/v1'),
        'https://api.example.com/api/v1',
      );
    });

    test('accepts the bundled production URL', () {
      expect(
        Env.validateApiBaseUrl(
          ApiConfig.productionBaseUrl,
        ),
        ApiConfig.productionBaseUrl,
      );
    });

    test('still rejects unrelated insecure hosts in release mode', () {
      expect(
        () => Env.validateApiBaseUrl(
          'http://203.0.113.10/api/v1',
          releaseMode: true,
        ),
        throwsStateError,
      );
    });
  });
}
