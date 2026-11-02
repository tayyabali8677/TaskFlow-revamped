/// First-time set-up of sync (pairing). Windows offers a shared folder or the
/// local network; Android offers the local network only (a folder that another
/// tool syncs is out of reach of an Android app in P2). Either way the first
/// device starts a group and shows a pairing code; every other device joins
/// with that code.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_sync/tf_sync.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../di/sync_providers.dart';
import '../../l10n/l10n.dart';
import '../settings/data_backup/file_gateway.dart';
import 'sync_settings.dart';
import 'sync_widgets.dart';

class SyncSetup extends ConsumerStatefulWidget {
  const SyncSetup({super.key});

  @override
  ConsumerState<SyncSetup> createState() => _SyncSetupState();
}

enum _Mode { start, join }

class _SyncSetupState extends ConsumerState<SyncSetup> {
  late final TextEditingController _name;
  final TextEditingController _code = TextEditingController();
  final PairingSecret _fresh = PairingSecret.generate();
  SyncTransportKind _kind = SyncTransportKind.lan;
  _Mode _mode = _Mode.start;
  String? _folder;
  String? _codeError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: ref.read(syncDefaultNameProvider));
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _android => ref.read(platformKindProvider) == TfPlatformKind.android;

  Future<void> _pickFolder() async {
    final l10n = context.l10n;
    final path = await ref
        .read(folderGatewayProvider)
        .pickFolder(dialogTitle: l10n.syncSetupFolderDialog);
    if (path != null && mounted) setState(() => _folder = path);
  }

  Future<void> _copyFresh() async {
    final l10n = context.l10n;
    await ref.read(textClipboardProvider).write(_fresh.code);
    if (!mounted) return;
    showSyncToast(context, l10n.syncCodeCopied);
  }

  Future<void> _paste() async {
    final text = await ref.read(textClipboardProvider).read();
    if (text != null && mounted) {
      setState(() {
        _code.text = text.trim();
        _codeError = null;
      });
    }
  }

  /// The reason the button is disabled, or null when set-up can go ahead.
  String? _missing(AppLocalizations l10n) {
    if (_kind == SyncTransportKind.folder && _folder == null) {
      return l10n.syncSetupNeedFolder;
    }
    if (_mode == _Mode.join && _code.text.trim().isEmpty) {
      return l10n.syncSetupNeedCode;
    }
    return null;
  }

  Future<void> _go() async {
    final l10n = context.l10n;
    final PairingSecret secret;
    if (_mode == _Mode.start) {
      secret = _fresh;
    } else {
      final parsed = PairingSecretParser.tryParse(_code.text);
      if (parsed == null) {
        setState(() => _codeError = l10n.syncCodeInvalid);
        return;
      }
      secret = parsed;
    }
    setState(() => _busy = true);
    try {
      await ref.read(syncSettingsProvider.notifier).setUp(
            transport: _kind,
            secret: secret,
            folderPath: _folder,
            deviceName: _name.text.trim(),
          );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final android = _android;
    final missing = _missing(l10n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SyncMuted(l10n.syncSetupIntro),
        const SizedBox(height: TfSpacing.s6),
        TfFormField(
          label: l10n.syncSetupNameLabel,
          child: TfTextField(
            controller: _name,
            semanticLabel: l10n.syncSetupNameLabel,
            hintText: l10n.syncSetupNameHint,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: TfSpacing.s2),
          child: SyncHeading(l10n.syncSetupHowTitle),
        ),
        SyncChoiceTile(
          title: l10n.syncSetupLanTitle,
          body: l10n.syncSetupLanBody,
          selected: _kind == SyncTransportKind.lan,
          onTap: () => setState(() => _kind = SyncTransportKind.lan),
        ),
        SyncChoiceTile(
          title: l10n.syncSetupFolderTitle,
          body:
              android ? l10n.syncSetupFolderAndroid : l10n.syncSetupFolderBody,
          selected: _kind == SyncTransportKind.folder,
          onTap: android
              ? null
              : () => setState(() => _kind = SyncTransportKind.folder),
        ),
        if (_kind == SyncTransportKind.folder) ...[
          const SizedBox(height: TfSpacing.s2),
          SyncMuted(
            _folder == null
                ? l10n.syncSetupFolderNone
                : l10n.syncSetupFolderPicked(_folder!),
          ),
          const SizedBox(height: TfSpacing.s3),
          SyncButtonRow(
            children: [
              TfButton.secondary(
                label: l10n.syncSetupFolderPick,
                onPressed: _pickFolder,
              ),
            ],
          ),
        ],
        const SyncDivider(),
        SyncHeading(l10n.syncSetupCodeTitle),
        SyncChoiceTile(
          title: l10n.syncSetupNewTitle,
          body: l10n.syncSetupNewBody,
          selected: _mode == _Mode.start,
          onTap: () => setState(() => _mode = _Mode.start),
        ),
        SyncChoiceTile(
          title: l10n.syncSetupJoinTitle,
          body: l10n.syncSetupJoinBody,
          selected: _mode == _Mode.join,
          onTap: () => setState(() => _mode = _Mode.join),
        ),
        const SizedBox(height: TfSpacing.s2),
        if (_mode == _Mode.start) ...[
          Semantics(
            label: l10n.syncSetupCodeTitle,
            child: SelectableText(
              _fresh.code,
              key: const ValueKey('sync-new-code'),
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          SyncMuted(l10n.syncSetupWarnCode),
          const SizedBox(height: TfSpacing.s3),
          SyncButtonRow(
            children: [
              TfButton.secondary(
                label: l10n.syncCodeCopy,
                onPressed: _copyFresh,
              ),
            ],
          ),
        ] else ...[
          TfFormField(
            label: l10n.syncSetupCodeLabel,
            errorText: _codeError,
            child: TfTextField(
              key: const ValueKey('sync-join-code'),
              controller: _code,
              semanticLabel: l10n.syncSetupCodeLabel,
              hintText: l10n.syncSetupCodeHint,
              hasError: _codeError != null,
              onChanged: (_) => setState(() => _codeError = null),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (missing == null) _go();
              },
            ),
          ),
          SyncButtonRow(
            children: [
              TfButton.secondary(
                label: l10n.syncCodePaste,
                onPressed: _paste,
              ),
            ],
          ),
        ],
        const SizedBox(height: TfSpacing.s6),
        SyncButtonRow(
          children: [
            TfButton.primary(
              label: l10n.syncSetupGo,
              onPressed: missing == null && !_busy ? _go : null,
              disabledReason: missing,
            ),
          ],
        ),
      ],
    );
  }
}
