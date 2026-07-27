import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/providers/auth_provider.dart';
import '../../core/roles/app_role.dart';
import '../../core/roles/app_role_provider.dart';
import '../auth/models/auth_session.dart';
import '../../routes/route_paths.dart';
import 'widgets/animated_building.dart';
import 'widgets/atmosphere_painter.dart';
import 'widgets/building_window_controller.dart';
import 'widgets/floating_particles.dart';
import 'widgets/loading_label.dart';
import 'widgets/logo_fade.dart';
import 'widgets/splash_timeline_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _minimumAuthenticatedDisplay = Duration(milliseconds: 3800);
  static const _minimumUnauthenticatedDisplay = Duration(milliseconds: 1400);

  late final SplashTimelineController _timelineController;
  late final BuildingWindowController _buildingWindowController;
  late final int _backgroundSeed;
  late final DateTime _launchedAt;
  ProviderSubscription<AuthSession>? _authSubscription;
  Timer? _navigationTimer;
  bool _hasNavigated = false;
  String? _lastCompletedAuthSignature;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _launchedAt = DateTime.now();
    _timelineController = SplashTimelineController(vsync: this);
    _buildingWindowController = BuildingWindowController(random: _random);
    _backgroundSeed = _random.nextInt(1 << 31);
    _authSubscription = ref.listenManual<AuthSession>(
      authProvider,
      (previous, next) => _handleAuthUpdate(),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _authSubscription?.close();
    _timelineController.dispose();
    _buildingWindowController.dispose();
    super.dispose();
  }

  void _handleAuthUpdate() {
    final auth = ref.read(authProvider);
    if (auth.isLoading) {
      _navigationTimer?.cancel();
      return;
    }

    final signature = '${auth.status.name}:${auth.resident?.user.id ?? 'none'}';
    if (_hasNavigated || _lastCompletedAuthSignature == signature) {
      return;
    }
    _lastCompletedAuthSignature = signature;

    final minimumDelay = auth.isAuthenticated
        ? _minimumAuthenticatedDisplay
        : _minimumUnauthenticatedDisplay;
    final elapsed = DateTime.now().difference(_launchedAt);
    final remaining = minimumDelay - elapsed;
    final wait = remaining.isNegative ? Duration.zero : remaining;

    _navigationTimer?.cancel();
    _navigationTimer = Timer(wait, () {
      if (!mounted || _hasNavigated) return;
      _hasNavigated = true;

      if (!auth.isAuthenticated) {
        context.go(RoutePaths.login);
        return;
      }

      final role = ref.read(appRoleProvider);
      final destination = switch (role) {
        AppRole.resident => RoutePaths.home,
        AppRole.staff => RoutePaths.staffHome,
        AppRole.manager => RoutePaths.managerHome,
      };
      context.go(destination);
    });
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: const Color(0xFF08111F),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final paddingX = width < 390 ? 22.0 : 30.0;
            final availableWidth = width - (paddingX * 2);
            final logoTop = (height * 0.095).clamp(12.0, 56.0).toDouble();
            final logoHeight = (height * 0.11).clamp(70.0, 102.0).toDouble();
            final loadingHeight = 24.0;
            final loadingBottom = (height * 0.085).clamp(18.0, 46.0).toDouble();
            final buildingHeight = math
                .min(
                  height * 0.48,
                  math.max(
                    230.0,
                    height -
                        logoTop -
                        logoHeight -
                        loadingHeight -
                        loadingBottom -
                        84.0,
                  ),
                )
                .toDouble();
            final buildingWidth = math
                .min(availableWidth, math.max(170.0, buildingHeight * 0.71))
                .toDouble();
            final buildingTop = math.max(
              logoTop + logoHeight + (height * 0.022),
              (height * 0.25)
                  .clamp(84.0, height - buildingHeight - 88.0)
                  .toDouble(),
            );
            final loadingTop = math
                .min(
                  buildingTop + buildingHeight + (height * 0.03),
                  height - loadingHeight - loadingBottom,
                )
                .toDouble();

            return Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: AtmospherePainter(
                      animation: _timelineController.animation,
                      seed: _backgroundSeed,
                      buildingGlow: _timelineController.ambientReveal,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                Positioned.fill(
                  child: RepaintBoundary(
                    child: FloatingParticles(
                      animation: _timelineController.animation,
                      seed: _backgroundSeed,
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: logoTop,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: paddingX),
                    child: LogoFade(animation: _timelineController.animation),
                  ),
                ),
                Positioned(
                  left: (width - buildingWidth) / 2,
                  top: buildingTop + 4.0,
                  child: AnimatedBuilding(
                    width: buildingWidth,
                    height: buildingHeight,
                    animation: _timelineController.animation,
                    controller: _buildingWindowController,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: loadingTop,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: paddingX),
                    child: LoadingLabel(
                      animation: _timelineController.animation,
                      text: 'Connecting your home...',
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
