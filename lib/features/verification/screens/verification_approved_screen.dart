import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/app_page_scaffold.dart';
import '../../../routes/app_router.dart';
import '../../../routes/route_paths.dart';

class VerificationApprovedScreen extends ConsumerWidget {
  final String verificationId;
  const VerificationApprovedScreen({super.key, required this.verificationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppPageScaffold(
      title: 'You\'re verified',
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 24),
            const Icon(
              CupertinoIcons.check_mark_circled_solid,
              size: 84,
              color: CupertinoColors.activeGreen,
            ),
            const SizedBox(height: 20),
            const Text(
              'Your building access is active.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            const Text(
              'You now have access to:',
              style: TextStyle(color: CupertinoColors.systemGrey),
            ),
            const SizedBox(height: 12),
            const SizedBox(height: 8),
            Row(
              children: const [
                Icon(CupertinoIcons.bell),
                SizedBox(width: 8),
                Text('Announcements'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: const [
                Icon(CupertinoIcons.building_2_fill),
                SizedBox(width: 8),
                Text('Amenities'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: const [
                Icon(CupertinoIcons.person_2),
                SizedBox(width: 8),
                Text('Visitor access'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: const [
                Icon(CupertinoIcons.doc_text),
                SizedBox(width: 8),
                Text('Requests'),
              ],
            ),
            const Spacer(),
            CupertinoButton.filled(
              onPressed: () {
                final router = ref.read(routerProvider);
                router.push(RoutePaths.home);
              },
              child: const Text('Continue'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
