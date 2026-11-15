/// The quiet link on Today that opens today's note. Hidden with the Notes
/// module: the module's data is untouched, the way in just is not offered.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../onboarding/modules.dart';
import '../onboarding/onboarding_providers.dart';

/// Whether the Notes module is shown (it is, until a stored choice says not).
final notesModuleShownProvider = Provider<bool>((ref) {
  final selection = ref.watch(moduleSelectionProvider).asData?.value;
  return selection == null || selection.isEnabled(AppModule.notes);
});

class DailyNoteLink extends ConsumerWidget {
  const DailyNoteLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(notesModuleShownProvider)) return const SizedBox.shrink();
    return IntrinsicWidth(
      child: TfButton.tertiary(
        key: const ValueKey('today-daily-note'),
        label: context.l10n.dnoteLink,
        onPressed: () => const DailyNoteRoute().go(context),
      ),
    );
  }
}
