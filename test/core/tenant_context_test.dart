import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/core/tenant_context.dart';
import 'package:building_management_app/core/roles/app_role.dart';
import 'package:building_management_app/core/roles/app_role_provider.dart';
import 'package:building_management_app/core/roles/app_role_storage.dart';
import 'package:building_management_app/features/auth/models/auth_session.dart';
import 'package:building_management_app/features/auth/providers/auth_provider.dart';
import 'package:building_management_app/features/onboarding/models/resident_session.dart';
import 'package:building_management_app/models/user.dart';
import 'package:building_management_app/services/api/dio_provider.dart';
import 'package:building_management_app/services/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('tenant context headers', () {
    test('includes building header from the frozen session contract', () {
      final container = ProviderContainer(
        overrides: [
          appRoleStorageProvider.overrideWith((ref) => _FakeAppRoleStorage()),
          authProvider.overrideWith(
            () => _FakeAuthNotifier(
              AuthSession(
                status: AuthStatus.authenticated,
                resident: ResidentSession(
                  user: const User(
                    id: 'u1',
                    name: 'Test User',
                    email: 'test@example.com',
                  ),
                  onboardingState: 'verified_resident',
                  residentBuildings: const [
                    ResidentBuilding(
                      id: 'bld-1',
                      name: 'Tower',
                      membershipStatus: 'active',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final tenant = container.read(tenantContextProvider);
      expect(tenant.buildingId, 'bld-1');
      expect(tenant.organizationId, isNull);
      expect(tenant.toHeaders(), {'X-Building-Id': 'bld-1'});
    });

    test(
      'dio interceptor attaches tenant headers to outgoing requests',
      () async {
        final container = ProviderContainer(
          overrides: [
            appRoleStorageProvider.overrideWith((ref) => _FakeAppRoleStorage()),
            tokenStorageProvider.overrideWith((ref) => _FakeTokenStorage()),
            authProvider.overrideWith(
              () => _FakeAuthNotifier(
                AuthSession(
                  status: AuthStatus.authenticated,
                  resident: ResidentSession(
                    user: const User(
                      id: 'u1',
                      name: 'Test User',
                      email: 'test@example.com',
                    ),
                    onboardingState: 'verified_resident',
                    residentBuildings: const [
                      ResidentBuilding(
                        id: 'bld-9',
                        name: 'Tower',
                        membershipStatus: 'active',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        final dio = container.read(dioProvider);
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              expect(options.headers['X-Building-Id'], 'bld-9');
              expect(options.headers.containsKey('X-Organization-Id'), isFalse);
              expect(options.headers['Authorization'], 'Bearer test-token');
              expect(options.headers['Accept'], 'application/json');
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.cancel,
                ),
              );
            },
          ),
        );

        await expectLater(
          dio.get('/announcements'),
          throwsA(isA<DioException>()),
        );
      },
    );
  });
}

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(this._session);

  final AuthSession _session;

  @override
  AuthSession build() => _session;
}

class _FakeTokenStorage extends TokenStorage {
  @override
  Future<void> deleteToken() async {}

  @override
  Future<String?> readToken() async => 'test-token';

  @override
  Future<void> writeToken(String token) async {}
}

class _FakeAppRoleStorage extends AppRoleStorage {
  @override
  Future<void> clear() async {}

  @override
  Future<AppRole?> read() async => null;

  @override
  Future<void> write(AppRole role) async {}
}
