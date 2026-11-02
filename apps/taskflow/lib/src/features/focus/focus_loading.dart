/// The loading line of the focus screens.
///
/// Deliberately still: a skeleton animates for as long as it is shown, and a
/// screen that waits on the database (as in a test that settles without
/// giving the database time) would then never settle. The timer is instant in
/// the app (`01 S-46`, "Loading: minimal"), so a line of text is enough.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

class FocusLoading extends StatelessWidget {
  const FocusLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s5),
      child: Text(
        l10n.commonLoading,
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(color: TfColorSet.of(context).textSecondary),
      ),
    );
  }
}
