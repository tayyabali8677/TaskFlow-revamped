/// The notice that saving an edit creates a correction.
///
/// Shown only while a money-bearing field (amount, type, account, date) differs
/// from what is stored. A person fixing a typo should understand that nothing
/// is destroyed: the original stays visible in history.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

class CorrectionBanner extends StatelessWidget {
  const CorrectionBanner({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfBannerSlot(
      banner: visible
          ? TfBanner(
              key: const ValueKey('correction-banner'),
              kind: TfBannerKind.info,
              message: l10n.fformCorrectionBanner,
            )
          : null,
    );
  }
}
