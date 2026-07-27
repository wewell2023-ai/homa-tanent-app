import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../models/move_models.dart';
import '../services/move_service.dart';

final myMoveRequestsProvider = FutureProvider<List<ResidentMoveRequest>>((
  ref,
) async {
  final auth = ref.watch(authProvider);
  if (!auth.isAuthenticated) return const [];
  try {
    return await ref.watch(moveServiceProvider).listMy();
  } on DioException catch (error, stackTrace) {
    logDioException(error, stackTrace);
    log401Trace('myMoveRequestsProvider', error, stackTrace: stackTrace);
    rethrow;
  }
});
