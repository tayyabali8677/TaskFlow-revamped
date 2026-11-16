import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/appearance_providers.dart';
import '../../di/locale_providers.dart';
import '../../di/platform.dart';
import '../../di/voice_providers.dart';
import '../../di/sync_providers.dart';
import '../../l10n/l10n.dart';
import '../../l10n/locale_support.dart';
import '../../router/app_router.dart';
import '../../router/app_routes.dart' show EnergyZonesRoute;
import 'data_backup/backup_controller.dart';
import 'shortcuts/shortcuts_reference.dart';

/// One row of the hub: where it goes, what it says, and the words a person
/// might search for it by.
class _Entry {
  const _Entry({
    required this.title,
    required this.body,
    required this.keywords,
    required this.onTap,
    this.onLongPress,
    this.isWarning = false,
    this.more = false,
  });

  final String title;
  final String body;
  final String keywords;
  final VoidCallback onTap;

  /// A rarely used row (P16-K5): listed under "More settings", which is
  /// closed until opened, and always found by the search.
  final bool more;

  /// A hidden shortcut on the row (About: the notification check).
  final VoidCallback? onLongPress;
  final bool isWarning;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '$title $body $keywords'.toLowerCase().contains(q);
  }
}

/// A heading and the rows under it.
class _Group {
  const _Group(this.title, this.entries);

  final String title;
  final List<_Entry> entries;
}

/// Settings (S-84): every section as a row with its current value in a line
/// under the title, grouped under headings, with a search box that filters the
/// rows by title, summary and keywords. Each row opens its section as a route,
/// so Android back and the desktop sidebar both behave. About carries the
/// hidden entry to the notification check (long-press the version row; plan
/// decision D16). One scrollable list, so a short window never overflows.
///
/// Fewer choices up front (P16-K5): the rows most people need are shown; the
/// rarely used ones (energy zones, export, database health, custom fields,
/// people, categories, keyboard shortcuts, voice input) sit under "More
/// settings", closed by default. Nothing is removed: the search looks at
/// every row, open or not, and every section keeps its own route.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.packageInfo});

  /// Test seam; defaults to the platform's package info (the pubspec version).
  final Future<PackageInfo>? packageInfo;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  /// One future for the life of the page: a new one per build would be
  /// dropped unheard when it fails, and the error would escape.
  String? _version;

  @override
  void initState() {
    super.initState();
    _readInfo().then((info) {
      if (mounted && info != null) setState(() => _version = info.version);
    });
  }

  /// The package info, or null when the platform cannot say (the row then
  /// simply is not shown).
  Future<PackageInfo?> _readInfo() async {
    try {
      return await (widget.packageInfo ?? PackageInfo.fromPlatform());
    } on Object {
      return null;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(BuildContext context, String relative) =>
      context.go('${destinationPath(TfDestination.settings)}/$relative');

  List<_Group> _groups(BuildContext context) {
    final l10n = context.l10n;
    final appearance = ref.watch(appearanceProvider);
    // A failed automatic backup surfaces here, quietly, as a second line on
    // the Data and backup row. Loading and errors show nothing.
    final failed = ref.watch(backupStatusProvider).asData?.value.lastFailure;
    final syncOn = ref.watch(syncSettingsProvider).value?.isSetUp ?? false;
    final themeLabel = switch (appearance.themeMode) {
      ThemeMode.light => l10n.appearThemeLight,
      ThemeMode.dark => l10n.appearThemeDark,
      ThemeMode.system => l10n.appearThemeSystem,
    };
    final language = ref.watch(languageProvider);
    final languageLabel = language.followsSystem
        ? l10n.langSystem
        : nativeNameOf(language.locale!);
    final numbersLabel = language.numberFormat == NumberFormatChoice.native
        ? l10n.langNumShortNative
        : l10n.langNumShortWestern;
    final densityLabel = switch (appearance.density) {
      TfDensity.comfortable => l10n.appearDensityComfortable,
      TfDensity.compact => l10n.appearDensityCompact,
    };
    return [
      _Group(l10n.settingsAppearanceTitle, [
        _Entry(
          title: l10n.shubAppearanceRowTitle,
          body: l10n.appearSummary(
            themeLabel,
            densityLabel,
            (appearance.textScale * 100).round(),
          ),
          keywords: l10n.shubKeywordsAppearance,
          onTap: () => _open(context, appearancePath),
        ),
        // Language lives with the appearance choices (S-84): same screen.
        _Entry(
          title: l10n.langHubTitle,
          body: l10n.langHubBody(languageLabel, numbersLabel),
          keywords: l10n.langKeywords,
          onTap: () => _open(context, appearancePath),
        ),
      ]),
      _Group(l10n.notifsSectionTitle, [
        _Entry(
          title: l10n.notifsRowSettingsTitle,
          body: l10n.notifsRowSettingsBody,
          keywords: l10n.shubKeywordsNotifications,
          onTap: () => _open(context, notificationSettingsPath),
        ),
        _Entry(
          title: l10n.notifsRowRemindersTitle,
          body: l10n.notifsRowRemindersBody,
          keywords: l10n.shubKeywordsNotifications,
          onTap: () => _open(context, remindersPath),
        ),
      ]),
      _Group(l10n.energySectionTitle, [
        _Entry(
          title: l10n.energyRowTitle,
          body: l10n.energyRowBody,
          keywords: l10n.shubKeywordsEnergy,
          more: true,
          onTap: () => const EnergyZonesRoute().go(context),
        ),
      ]),
      _Group(l10n.syncSectionTitle, [
        _Entry(
          title: l10n.syncRowTitle,
          body: syncOn ? l10n.syncRowBodyOn : l10n.syncRowBodyOff,
          keywords: l10n.shubKeywordsSync,
          onTap: () => _open(context, syncPath),
        ),
      ]),
      _Group(l10n.helpTitle, [
        _Entry(
          title: l10n.helpRowTitle,
          body: l10n.helpRowBody,
          keywords: l10n.helpKeywords,
          onTap: () => _open(context, helpPath),
        ),
        // Reachable from Help on a phone, not promoted: it needs a keyboard.
        if (ref.watch(platformKindProvider) != TfPlatformKind.android)
          _Entry(
            title: l10n.kbdRowTitle,
            body: l10n.kbdRowBody,
            keywords: l10n.kbdKeywords,
            more: true,
            onTap: () => showShortcutsReference(context),
          ),
      ]),
      _Group(l10n.settingsDataTitle, [
        _Entry(
          title: l10n.settingsDataRowTitle,
          body: failed != null
              ? l10n.settingsDataRowBackupFailed
              : l10n.settingsDataRowBody,
          keywords: l10n.shubKeywordsData,
          isWarning: failed != null,
          onTap: () => _open(context, dataBackupPath),
        ),
        _Entry(
          title: l10n.exportRowTitle,
          body: l10n.exportRowBody,
          keywords: l10n.exportRowTitle,
          more: true,
          onTap: () => _open(context, exportPath),
        ),
        _Entry(
          title: l10n.dbhRowTitle,
          body: l10n.dbhRowBody,
          keywords: l10n.dbhKeywords,
          more: true,
          onTap: () => _open(context, databaseHealthPath),
        ),
      ]),
      _Group(l10n.cfieldSectionTitle, [
        _Entry(
          title: l10n.cfieldRowTitle,
          body: l10n.cfieldRowBody,
          keywords: l10n.cfieldKeywords,
          more: true,
          onTap: () => _open(context, customFieldsPath),
        ),
        _Entry(
          title: l10n.peopleRowTitle,
          body: l10n.peopleRowBody,
          keywords: l10n.peopleKeywords,
          more: true,
          onTap: () => _open(context, peoplePath),
        ),
        _Entry(
          title: l10n.cateditRowTitle,
          body: l10n.cateditRowBody,
          keywords: l10n.cateditKeywords,
          more: true,
          onTap: () => _open(context, categoriesPath),
        ),
      ]),
      // Voice input and its downloadable model, where this build can hear
      // speech (Android; P15-T10).
      if (ref.watch(voiceSupportedProvider))
        _Group(l10n.vmodelTitle, [
          _Entry(
            title: l10n.vmodelRowTitle,
            body: l10n.vmodelRowBody,
            keywords: l10n.vmodelKeywords,
            more: true,
            onTap: () => _open(context, voiceSettingsPath),
          ),
        ]),
      _Group(l10n.modulesSectionTitle, [
        _Entry(
          title: l10n.modulesRowTitle,
          body: l10n.modulesRowBody,
          keywords: l10n.modulesRowTitle,
          onTap: () => _open(context, modulesPath),
        ),
      ]),
      _Group(l10n.settingsAboutTitle, [
        _Entry(
          title: l10n.aboutRowTitle,
          body: _version == null
              ? l10n.aboutRowBody
              : l10n.settingsVersionRow(_version!),
          keywords: l10n.aboutKeywords,
          onTap: () => _open(context, aboutPath),
          // Decision D16: a long press on About opens the notification check.
          onLongPress: () => _open(context, notificationSpikePath),
        ),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final groups = _groups(context);
    final searching = _query.trim().isNotEmpty;
    final matches = [
      for (final g in groups)
        for (final e in g.entries)
          if (e.matches(_query)) e,
    ];

    Widget row(_Entry e) => _NavRow(
          title: e.title,
          body: e.body,
          isWarning: e.isWarning,
          onTap: e.onTap,
          onLongPress: e.onLongPress,
        );

    void clearSearch() {
      _search.clear();
      setState(() => _query = '');
    }

    final moreOpen = ref.watch(settingsMoreOpenProvider);
    List<Widget> heading(_Group g, bool Function(_Entry) keep) => [
          const SizedBox(height: TfSpacing.s3),
          Semantics(
            header: true,
            child: Text(g.title, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: TfSpacing.s2),
          for (final e in g.entries)
            if (keep(e)) row(e),
        ];

    return ListView(
      key: const ValueKey(TfDestination.settings),
      padding: const EdgeInsets.all(TfSpacing.s6),
      children: [
        Text(
          destinationLabel(context, TfDestination.settings),
          style: theme.textTheme.headlineLarge,
        ),
        const SizedBox(height: TfSpacing.s5),
        TfSearchField(
          controller: _search,
          hintText: l10n.shubSearchHint,
          semanticLabel: l10n.shubSearchLabel,
          clearLabel: l10n.shubSearchClear,
          onChanged: (v) => setState(() => _query = v),
          onCleared: clearSearch,
        ),
        const SizedBox(height: TfSpacing.s3),
        if (searching && matches.isEmpty)
          TfEmptyState.noResults(
            title: l10n.shubNoMatchTitle(_query.trim()),
            message: l10n.shubNoMatchBody,
            clearLabel: l10n.shubNoMatchClear,
            onClear: clearSearch,
          )
        else if (searching)
          for (final e in matches) row(e)
        else ...[
          for (final g in groups)
            if (g.entries.any((e) => !e.more)) ...heading(g, (e) => !e.more),
          const SizedBox(height: TfSpacing.s3),
          _MoreToggle(
            open: moreOpen,
            count: [
              for (final g in groups)
                for (final e in g.entries)
                  if (e.more) e,
            ].length,
            onToggle: () =>
                ref.read(settingsMoreOpenProvider.notifier).toggle(),
          ),
          if (moreOpen)
            for (final g in groups)
              if (g.entries.any((e) => e.more)) ...heading(g, (e) => e.more),
        ],
      ],
    );
  }
}

/// Whether "More settings" is open. Kept for the app session, so coming back
/// from a section that lives there finds it still open; closed at start.
class SettingsMoreOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final settingsMoreOpenProvider =
    NotifierProvider<SettingsMoreOpen, bool>(SettingsMoreOpen.new);

/// The "More settings" row: opens and closes the rarely used rows, says how
/// many there are, and tells a screen reader whether it is open.
class _MoreToggle extends StatelessWidget {
  const _MoreToggle({
    required this.open,
    required this.count,
    required this.onToggle,
  });

  final bool open;
  final int count;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        key: const ValueKey('settings-more'),
        onTap: onToggle,
        borderRadius: BorderRadius.circular(TfRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TfSize.xl),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shubMoreTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        open ? l10n.shubMoreBodyOpen : l10n.shubMoreBody(count),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: TfMotion.of(context).fast,
                  child: Icon(
                    TfIcons.expandMore,
                    size: TfIcons.standard,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A full-width tappable row with a title, a line of detail and a chevron.
/// At least 48px tall (the Android touch target), with a focus ring.
class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.title,
    required this.body,
    required this.onTap,
    this.onLongPress,
    this.isWarning = false,
  });

  final String title;
  final String body;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(TfRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TfSize.xl),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.bodyLarge),
                      Text(
                        body,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isWarning ? c.dangerText : c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Icon(
                  TfIcons.chevronRight,
                  size: TfIcons.standard,
                  color: c.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
