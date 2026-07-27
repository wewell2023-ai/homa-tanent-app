import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/verification_models.dart';
import '../services/verification_service.dart';

final myVerificationsProvider =
    FutureProvider<List<OperationalVerification>>((ref) async {
  return ref.watch(verificationServiceProvider).listMy();
});
