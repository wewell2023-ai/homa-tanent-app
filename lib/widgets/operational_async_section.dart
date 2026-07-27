import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/cache/operational_fetch.dart';
import '../design_system/design_system.dart';
import '../core/cache/stale_data_provider.dart';
import 'error_state.dart';
import 'loading_indicator.dart';
import 'stale_data_banner.dart';

/// Async section with stale-cache banner and consistent error copy.
class OperationalAsyncSection<T> extends ConsumerWidget {
  const OperationalAsyncSection({
    super.key,
    required this.cacheKey,
    required this.asyncValue,
    required this.onRetry,
    required this.builder,
    this.loading,
    this.padding,
  });

  final String cacheKey;
  final AsyncValue<T> asyncValue;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;
  final Widget? loading;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isStale = ref.watch(staleDataFlagsProvider).contains(cacheKey);

    return asyncValue.when(
      loading: () =>
          loading ??
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: LoadingIndicator(variant: LoadingVariant.skeletonList),
          ),
      error: (error, _) => ErrorState(
        message: operationalErrorMessage(error, showingStale: isStale),
        onRetry: onRetry,
      ),
      data: (data) {
        return Padding(
          padding: padding ?? EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isStale) const StaleDataBanner(),
              builder(data),
            ],
          ),
        );
      },
    );
  }
}
