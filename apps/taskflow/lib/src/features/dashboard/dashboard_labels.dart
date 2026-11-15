/// The words of the dashboard editor, by kind (P7-T29).
library;

import '../../l10n/l10n.dart';
import 'dashboard_model.dart';

String dashboardKindName(AppLocalizations l10n, DashboardKind kind) =>
    switch (kind) {
      DashboardKind.quickAdd => l10n.dashwKindQuickAdd,
      DashboardKind.routine => l10n.dashwKindRoutine,
      DashboardKind.tasks => l10n.dashwKindTasks,
      DashboardKind.rituals => l10n.dashwKindRituals,
      DashboardKind.number => l10n.dashwKindNumber,
      DashboardKind.progress => l10n.dashwKindProgress,
      DashboardKind.countdown => l10n.dashwKindCountdown,
      DashboardKind.note => l10n.dashwKindNote,
      DashboardKind.url => l10n.dashwKindUrl,
      DashboardKind.focus => l10n.dashwKindFocus,
      DashboardKind.summary => l10n.dashwKindSummary,
      DashboardKind.schedule => l10n.dashwKindSchedule,
      DashboardKind.focusTimer => l10n.dashwKindFocusTimer,
      DashboardKind.calendar => l10n.dashwKindCalendar,
      DashboardKind.habits => l10n.dashwKindHabits,
      DashboardKind.projects => l10n.dashwKindProjects,
      DashboardKind.money => l10n.dashwKindMoney,
      DashboardKind.level => l10n.dashwKindLevel,
    };

String dashboardKindDescription(AppLocalizations l10n, DashboardKind kind) =>
    switch (kind) {
      DashboardKind.quickAdd => l10n.dashwDescQuickAdd,
      DashboardKind.routine => l10n.dashwDescRoutine,
      DashboardKind.tasks => l10n.dashwDescTasks,
      DashboardKind.rituals => l10n.dashwDescRituals,
      DashboardKind.number => l10n.dashwDescNumber,
      DashboardKind.progress => l10n.dashwDescProgress,
      DashboardKind.countdown => l10n.dashwDescCountdown,
      DashboardKind.note => l10n.dashwDescNote,
      DashboardKind.url => l10n.dashwDescUrl,
      DashboardKind.focus => l10n.dashwDescFocus,
      DashboardKind.summary => l10n.dashwDescSummary,
      DashboardKind.schedule => l10n.dashwDescSchedule,
      DashboardKind.focusTimer => l10n.dashwDescFocusTimer,
      DashboardKind.calendar => l10n.dashwDescCalendar,
      DashboardKind.habits => l10n.dashwDescHabits,
      DashboardKind.projects => l10n.dashwDescProjects,
      DashboardKind.money => l10n.dashwDescMoney,
      DashboardKind.level => l10n.dashwDescLevel,
    };

/// The name of a Today layout, in the screen's language.
String todayLayoutName(AppLocalizations l10n, TodayLayout layout) =>
    switch (layout) {
      TodayLayout.simple => l10n.tdashLayoutSimple,
      TodayLayout.balanced => l10n.tdashLayoutBalanced,
      TodayLayout.full => l10n.tdashLayoutFull,
      TodayLayout.custom => l10n.tdashLayoutCustom,
    };

/// One line on what a Today layout shows.
String todayLayoutDescription(AppLocalizations l10n, TodayLayout layout) =>
    switch (layout) {
      TodayLayout.simple => l10n.tdashLayoutSimpleBody,
      TodayLayout.balanced => l10n.tdashLayoutBalancedBody,
      TodayLayout.full => l10n.tdashLayoutFullBody,
      TodayLayout.custom => l10n.tdashLayoutCustomBody,
    };

String dashboardSizeName(AppLocalizations l10n, DashboardSize size) =>
    switch (size) {
      DashboardSize.small => l10n.dashwSizeSmall,
      DashboardSize.medium => l10n.dashwSizeMedium,
      DashboardSize.large => l10n.dashwSizeLarge,
    };

String numberSourceName(AppLocalizations l10n, NumberSource source) =>
    switch (source) {
      NumberSource.openTasks => l10n.dashwSourceOpen,
      NumberSource.overdue => l10n.dashwSourceOverdue,
      NumberSource.dueToday => l10n.dashwSourceDue,
      NumberSource.completedToday => l10n.dashwSourceDone,
    };

/// The short caption under a Number widget's figure.
String numberSourceCaption(AppLocalizations l10n, NumberSource source) =>
    switch (source) {
      NumberSource.openTasks => l10n.dashwNumberOpen,
      NumberSource.overdue => l10n.dashwNumberOverdue,
      NumberSource.dueToday => l10n.dashwNumberDue,
      NumberSource.completedToday => l10n.dashwNumberDone,
    };
