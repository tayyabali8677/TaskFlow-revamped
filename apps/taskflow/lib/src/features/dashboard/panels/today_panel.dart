/// Draws a Today v2 panel (P12-T01) by its kind.
library;

import 'package:flutter/widgets.dart';

import '../dashboard_model.dart';
import 'calendar_panel.dart';
import 'focus_panel.dart';
import 'habits_panel.dart';
import 'level_panel.dart';
import 'money_panel.dart';
import 'projects_panel.dart';
import 'schedule_panel.dart';
import 'summary_panel.dart';

class TodayPanel extends StatelessWidget {
  const TodayPanel({super.key, required this.item});

  final DashboardItem item;

  @override
  Widget build(BuildContext context) => switch (item.kind) {
        DashboardKind.summary => SummaryPanel(
            compact: item.config.values[summaryCompactKey] == true,
          ),
        DashboardKind.schedule => const SchedulePanel(),
        DashboardKind.focusTimer => const FocusTimerPanel(),
        DashboardKind.calendar => const CalendarPanel(),
        DashboardKind.habits => const HabitsPanel(),
        DashboardKind.projects => const ProjectsPanel(),
        DashboardKind.money => const MoneyPanel(),
        DashboardKind.level => const LevelPanel(),
        _ => const SizedBox.shrink(),
      };
}
