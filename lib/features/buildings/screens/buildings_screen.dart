import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../routes/route_paths.dart';
import '../../../widgets/empty_state.dart';
import '../../auth/providers/auth_provider.dart';

class BuildingsScreen extends ConsumerWidget {
  const BuildingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final session = auth.resident;
    final buildings = session?.residentBuildings ?? [];
    final occupancies = session?.occupancies ?? [];

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Home'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.push(RoutePaths.joinBuilding),
          child: const FaIcon(FontAwesomeIcons.qrcode, size: 22),
        ),
      ),
      child: SafeArea(
        child: auth.isPendingApproval
            ? const EmptyState(
                title: 'Pending approval',
                message:
                    'Your residency request is pending approval. We will notify you when it is reviewed.',
                icon: CupertinoIcons.clock,
              )
            : buildings.isEmpty && occupancies.isEmpty
                ? EmptyState(
                    title: 'No buildings yet',
                    message: auth.needsOnboarding
                        ? 'You are not connected to a building yet.'
                        : 'Join a building with a QR code or invite link.',
                    icon: FontAwesomeIcons.building,
                    actionLabel: 'Join building',
                    onAction: () => context.push(RoutePaths.joinBuilding),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      ...buildings.map(
                        (b) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            b.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      ...occupancies.map(
                        (o) => Text(
                          'Unit ${o.unitNumber ?? o.unitId} · ${o.role}',
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
