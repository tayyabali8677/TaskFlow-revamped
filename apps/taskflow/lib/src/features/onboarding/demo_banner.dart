/// The dismissible "you are looking at sample data" banner on Today (ST-02,
/// P7-T41), with the way to remove it.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'onboarding_providers.dart';

/// Whether the banner was dismissed this run. Not stored: the sample data is
/// still there, and the banner is back next time the app opens.
class DemoBannerDismissed extends Notifier<bool> {
  @override
  bool build() => false;

  void dismiss() => state = true;
}

final demoBannerDismissedProvider =
    NotifierProvider<DemoBannerDismissed, bool>(DemoBannerDismissed.new);

class DemoDataBanner extends ConsumerWidget {
  const DemoDataBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sample = ref.watch(sampleDataProvider).asData?.value;
    if (sample == null || ref.watch(demoBannerDismissedProvider)) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s5),
      child: TfBanner(
        key: const ValueKey('demo-banner'),
        message: l10n.onboardDemoBanner,
        actionLabel: l10n.onboardDemoRemove,
        onAction: () =>
            unawaited(ref.read(onboardingActionsProvider).removeSampleData()),
        onDismiss: ref.read(demoBannerDismissedProvider.notifier).dismiss,
        dismissLabel: l10n.onboardDemoDismiss,
      ),
    );
  }
}
