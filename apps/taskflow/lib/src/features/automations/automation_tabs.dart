/// Which part of the Automations screen is open: the rules (S-79), the
/// scheduled triggers (S-81) or the run log (S-82). A provider so "View logs"
/// on a rule can open the log filtered to it from anywhere on the screen.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AutomationTab { rules, scheduled, logs }

class AutomationTabNotifier extends Notifier<AutomationTab> {
  @override
  AutomationTab build() => AutomationTab.rules;

  void select(AutomationTab tab) => state = tab;
}

final automationTabProvider =
    NotifierProvider<AutomationTabNotifier, AutomationTab>(
  AutomationTabNotifier.new,
);
