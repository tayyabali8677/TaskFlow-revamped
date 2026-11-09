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
