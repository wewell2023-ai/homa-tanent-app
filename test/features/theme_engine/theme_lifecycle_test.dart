import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/auth/models/auth_session.dart';
import 'package:building_management_app/features/auth/providers/auth_provider.dart';
import 'package:building_management_app/features/onboarding/models/resident_session.dart';
import 'package:building_management_app/features/theme_engine/domain/entities/building_theme.dart';
import 'package:building_management_app/features/theme_engine/domain/repositories/theme_engine_repository.dart';
import 'package:building_management_app/features/theme_engine/presentation/providers/theme_engine_providers.dart';
import 'package:building_management_app/core/connectivity/connectivity_service.dart';
import 'package:building_management_app/models/user.dart';
import 'package:building_management_app/services/api/dio_provider.dart';
import 'package:building_management_app/services/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final resident = ResidentSession(
    user: const User(
      id: 'user-1',
      name: 'Test User',
      email: 'test@test.invalid',
    ),
    onboardingState: 'verified_resident',
    activeBuildingId: 'building-1',
  );

  setUp(() => clearAllBuildingThemeCache());

  test('does not request while authentication is loading', () async {
    final repository = _FakeThemeRepository();
    final container = _container(
      auth: AuthSession(status: AuthStatus.loading, resident: resident),
      repository: repository,
    );
    addTearDown(container.dispose);

    expect(await container.read(buildingThemeProvider.future), isNull);
    expect(repository.fetchCount, 0);
  });

  test('does not request while unauthenticated', () async {
    final repository = _FakeThemeRepository();
    final container = _container(
      auth: const AuthSession(status: AuthStatus.unauthenticated),
      repository: repository,
    );
    addTearDown(container.dispose);

    expect(await container.read(buildingThemeProvider.future), isNull);
    expect(repository.fetchCount, 0);
  });

  test('requests after authenticated session and token are ready', () async {
    final repository = _FakeThemeRepository();
    final container = _container(
      auth: AuthSession(status: AuthStatus.authenticated, resident: resident),
      repository: repository,
    );
    addTearDown(container.dispose);

    final theme = await container.read(buildingThemeProvider.future);

    expect(theme?.id, 1);
    expect(repository.requestedBuildingIds, ['building-1']);
  });

  test('does not cache a 401 and retries after invalidation', () async {
    final repository = _FakeThemeRepository(failFirstWith401: true);
    final container = _container(
      auth: AuthSession(status: AuthStatus.authenticated, resident: resident),
      repository: repository,
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(buildingThemeProvider.future),
      throwsA(isA<DioException>()),
    );
    container.invalidate(buildingThemeProvider);

    final theme = await container.read(buildingThemeProvider.future);
    expect(theme?.id, 1);
    expect(repository.fetchCount, 2);
  });
}

ProviderContainer _container({
  required AuthSession auth,
  required _FakeThemeRepository repository,
}) {
  return ProviderContainer(
    overrides: [
      authProvider.overrideWith(() => _FakeAuthNotifier(auth)),
      tokenStorageProvider.overrideWith((ref) => _FakeTokenStorage()),
      connectivityOnlineProvider.overrideWith((ref) => Stream.value(true)),
      themeEngineRepositoryProvider.overrideWithValue(repository),
    ],
  );
}

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(this.session);

  final AuthSession session;

  @override
  AuthSession build() => session;
}

class _FakeTokenStorage extends TokenStorage {
  @override
  Future<String?> readToken() async => 'token-present';

  @override
  Future<void> deleteToken() async {}

  @override
  Future<void> writeToken(String token) async {}
}

class _FakeThemeRepository implements ThemeEngineRepository {
  _FakeThemeRepository({this.failFirstWith401 = false});

  final bool failFirstWith401;
  int fetchCount = 0;
  final requestedBuildingIds = <String>[];

  @override
  Future<BuildingTheme?> fetchThemeForBuilding(String buildingId) async {
    fetchCount++;
    requestedBuildingIds.add(buildingId);
    if (failFirstWith401 && fetchCount == 1) {
      throw DioException(
        requestOptions: RequestOptions(path: '/buildings/$buildingId/theme'),
        response: Response(
          requestOptions: RequestOptions(path: '/buildings/$buildingId/theme'),
          statusCode: 401,
        ),
      );
    }
    return const BuildingTheme(
      id: 1,
      name: 'Test theme',
      slug: 'test-theme',
      isActive: true,
      assets: {},
    );
  }

  @override
  Future<List<BuildingTheme>> fetchThemes() async => const [];

  @override
  Future<void> assignThemeToBuilding({
    required String buildingId,
    required int themeId,
  }) async {}
}
