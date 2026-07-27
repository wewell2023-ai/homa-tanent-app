import 'package:firebase_core/firebase_core.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Colors;
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/api_config.dart';
import 'config/push_config.dart';
import 'core/app.dart';
import 'core/cache/operational_cache.dart';
import 'core/debug/trace_ui_error.dart';
import 'core/debug/auth_debug.dart';
import 'firebase_options.dart';
import 'services/push/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? configurationError;
  ResolvedApiConfig? resolvedApiConfig;
  try {
    resolvedApiConfig = ApiConfig.current;
    final apiUri = Uri.parse(resolvedApiConfig.baseUrl);
    if (kDebugMode) {
      debugPrint(
        '[STARTUP] api scheme=${apiUri.scheme} host=${apiUri.host} '
        'path=${apiUri.path} build=debug',
      );
      debugPrint(
        '[STARTUP] firebaseProject=${DefaultFirebaseOptions.currentPlatform.projectId}',
      );
    } else if (resolvedApiConfig.usedProductionDefault) {
      debugPrint('[STARTUP] using bundled production API base URL');
    }
  } catch (error) {
    configurationError = error.toString();
    debugPrint('[STARTUP] configuration error: $configurationError');
  }

  if (configurationError != null) {
    runApp(_ConfigurationErrorApp(message: configurationError));
    return;
  }
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e, st) {
    debugPrint('Firebase initialization failed: $e');
    debugPrintStack(stackTrace: st);
  }

  if (PushConfig.enabled) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  final operationalCache = await OperationalCache.create();

  ErrorWidget.builder = (details) {
    final exception = details.exception;
    debugPrint(
      '[ERROR_WIDGET_TRACE] exception=${exception.runtimeType} details=$exception',
    );
    log401UiTrace('ErrorWidget.builder', exception, stackTrace: details.stack);
    _logFlutterError(
      exception,
      details.stack ?? StackTrace.current,
      source: 'ErrorWidget.builder',
    );
    return const ColoredBox(
      color: CupertinoColors.systemGroupedBackground,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Something went wrong while loading this screen.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  };

  FlutterError.onError = (details) {
    _logFlutterError(
      details.exception,
      details.stack ?? StackTrace.current,
      source: 'FlutterError.onError',
    );
    if (details.exception is DioException) {
      return;
    }
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    _logFlutterError(error, stack, source: 'PlatformDispatcher.onError');
    return true;
  };

  runApp(
    ProviderScope(
      overrides: [operationalCacheProvider.overrideWithValue(operationalCache)],
      child: const BuildingManagementApp(),
    ),
  );
}

class _ConfigurationErrorApp extends StatelessWidget {
  const _ConfigurationErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      debugShowCheckedModeBanner: false,
      home: CupertinoPageScaffold(
        navigationBar: const CupertinoNavigationBar(
          middle: Text('Configuration required'),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                '$message\n\nDevelopment launch example:\n'
                'flutter run --dart-define=API_BASE_URL=https://management-api.myhoma.ca/api/v1 '
                '--dart-define=ALLOW_INSECURE_DEVELOPMENT_API=true',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void _logFlutterError(
  Object error,
  StackTrace stack, {
  required String source,
}) {
  if (!kDebugMode) return;

  debugPrint('[$source] ${error.runtimeType}: $error');
  debugPrintStack(stackTrace: stack);

  if (error is DioException) {
    logDioException(error, stack);
  }
}
