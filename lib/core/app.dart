import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../routes/app_router.dart';
import '../widgets/operational_shell.dart';
import '../features/theme_engine/presentation/providers/theme_engine_providers.dart';
import 'constants.dart';
import 'push_lifecycle.dart';
import 'invite_deep_link_lifecycle.dart';
import 'theme.dart';

class BuildingManagementApp extends ConsumerWidget {
  const BuildingManagementApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return InviteDeepLinkLifecycle(
      child: PushLifecycle(
        child: CupertinoApp.router(
          title: AppConstants.appName,
          theme: AppTheme.cupertinoTheme(),
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          builder: (context, child) => ThemeLifecycleObserver(
            child: ColoredBox(
              color: AppColors.background,
              child: OperationalShell(child: child ?? const SizedBox.shrink()),
            ),
          ),
        ),
      ),
    );
  }
}
