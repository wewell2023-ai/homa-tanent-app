import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/active_building_provider.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../core/debug/trace_ui_error.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/utils/dashboard_navigation.dart';
import '../../services/providers/resident_services_provider.dart';
import '../../services/widgets/resident_services_section.dart';

class ServicesHubScreen extends ConsumerWidget {
  const ServicesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final activeBuildingId = ref.watch(activeBuildingIdProvider);
    final ready =
        auth.isAuthenticated &&
        activeBuildingId != null &&
        activeBuildingId.isNotEmpty;
    final servicesAsync = ready
        ? ref.watch(residentServicesProvider)
        : const AsyncValue.loading();

    void navigate(String deepLink) =>
        navigateResidentDeepLink(context, deepLink);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.surface.withValues(alpha: 0.88),
        border: null,
        middle: const Text('Services'),
      ),
      child: SafeArea(
        bottom: false,
        child: ready
            ? servicesAsync.when(
                loading: () =>
                    const Center(child: CupertinoActivityIndicator()),
                error: (error, stackTrace) {
                  log401UiTrace(
                    'ServicesHubScreen.services',
                    error,
                    stackTrace: stackTrace,
                  );
                  return Padding(
                    padding: TabShellPadding.scroll(context),
                    child: ErrorState(
                      message: 'Unable to load services right now.',
                      onRetry: () => ref.invalidate(residentServicesProvider),
                    ),
                  );
                },
                data: (catalog) {
                  final isEmpty =
                      catalog.building.isEmpty && catalog.unit.isEmpty;

                  if (isEmpty) {
                    return Padding(
                      padding: TabShellPadding.scroll(context),
                      child: Center(
                        child: Text(
                          'No services available for your account yet.',
                          style: AppTypography.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  return ListView(
                    padding: TabShellPadding.scroll(
                      context,
                      base: const EdgeInsets.all(AppSpacing.lg),
                    ),
                    children: [
                      ResidentServicesIconGrid(
                        title: 'Building services',
                        services: catalog.building,
                        onOpen: navigate,
                      ),
                      if (catalog.building.isNotEmpty &&
                          catalog.unit.isNotEmpty)
                        const SizedBox(height: AppSpacing.lg),
                      ResidentServicesSection(
                        title: 'Unit services',
                        services: catalog.unit,
                        onOpen: navigate,
                        onViewAll: () => context.go(RoutePaths.myUnit),
                      ),
                    ],
                  );
                },
              )
            : const Center(child: CupertinoActivityIndicator()),
      ),
    );
  }
}
