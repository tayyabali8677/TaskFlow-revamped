/// ST-07: the notice shown when a write failed because the device is out of
/// space. No write can succeed until space is freed, so the notice stays at the
/// top of every screen (it cannot be dismissed, only resolved), says what
/// happened in plain words and offers a real "check again": a small write that
/// either works, and the notice goes, or fails again, and it stays.
///
/// What raises it is `ErrorReporter`, which every reported failure passes
/// through (`runWrite`, provider errors): a storage-full failure sets
/// `storageFull`. Nothing is shown for other failures.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/data_providers.dart' show preferenceStoreProvider;
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import 'error_reporter.dart';

/// Key of the probe written by "check again". A device preference, so it is
/// never synced or backed up.
const String storageProbeKey = 'health.storageProbe';

/// Tries one small write. True when it worked.
Future<bool> probeStorage(WidgetRef ref) async {
  try {
    final store = await ref.read(preferenceStoreProvider.future);
    await store.set(
      storageProbeKey,
      DateTime.now().millisecondsSinceEpoch.toString(),
    );
    return true;
  } on Object {
    return false;
  }
}

class StorageFullNotice extends ConsumerWidget {
  const StorageFullNotice({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reporter = ref.watch(errorReporterProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: reporter.storageFull,
          builder: (context, full, _) =>
              full ? _Banner(reporter: reporter) : const SizedBox.shrink(),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _Banner extends ConsumerStatefulWidget {
  const _Banner({required this.reporter});

  final ErrorReporter reporter;

  @override
  ConsumerState<_Banner> createState() => _BannerState();
}

class _BannerState extends ConsumerState<_Banner> {
  bool _checking = false;

  Future<void> _check() async {
    if (_checking) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    setState(() => _checking = true);
    final ok = await probeStorage(ref);
    if (!mounted) return;
    setState(() => _checking = false);
    if (ok) widget.reporter.clearStorageFull();
    scope?.showToast(
      TfToastData(
        message: ok ? l10n.sysstFullOk : l10n.sysstFullStill,
        dismissLabel: l10n.commonDismiss,
        kind: ok ? TfToastKind.success : TfToastKind.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TfBanner(
              kind: TfBannerKind.error,
              title: l10n.sysstFullBannerTitle,
              message: l10n.sysstFullBannerBody,
              actionLabel: l10n.sysstFullCheck,
              onAction: _checking ? () {} : _check,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s4),
                child: TfButton.tertiary(
                  label: l10n.sysstFullHealth,
                  onPressed: () => ref
                      .read(appRouterProvider)
                      .go('/settings/$databaseHealthPath'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
