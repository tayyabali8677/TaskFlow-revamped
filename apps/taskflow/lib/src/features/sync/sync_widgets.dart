/// Small building blocks of the Sync screen. Everything wraps at 360 px wide
/// and 2x text; nothing here has a fixed height that text could outgrow.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// The clipboard, behind an interface so tests need no platform channel.
abstract interface class TextClipboard {
  Future<void> write(String text);
  Future<String?> read();
}

final class SystemTextClipboard implements TextClipboard {
  const SystemTextClipboard();

  @override
  Future<void> write(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  @override
  Future<String?> read() async => (await Clipboard.getData('text/plain'))?.text;
}

/// Override in tests.
final textClipboardProvider = Provider<TextClipboard>(
  (ref) => const SystemTextClipboard(),
);

/// A section heading.
class SyncHeading extends StatelessWidget {
  const SyncHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: TfSpacing.s3),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      );
}

/// Secondary body text.
class SyncMuted extends StatelessWidget {
  const SyncMuted(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: TfColorSet.of(context).textSecondary,
            ),
      );
}

/// A hairline between sections.
class SyncDivider extends StatelessWidget {
  const SyncDivider({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s6),
        child: Divider(
          height: 1,
          thickness: 1,
          color: TfColorSet.of(context).borderDivider,
        ),
      );
}

/// One of several mutually exclusive choices, as a bordered tile. The state is
/// carried by a check glyph and the border, never by colour alone.
class SyncChoiceTile extends StatelessWidget {
  const SyncChoiceTile({
    super.key,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String body;
  final bool selected;

  /// Null disables the tile.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final enabled = onTap != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: Semantics(
        button: true,
        enabled: enabled,
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(TfRadius.md),
          child: Container(
            constraints: const BoxConstraints(minHeight: TfSize.xl),
            padding: const EdgeInsets.all(TfSpacing.s4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(TfRadius.md),
              border: Border.all(
                color: selected ? c.primary : c.borderDivider,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: TfIcons.standard,
                    color: enabled ? c.primary : c.textSecondary,
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: enabled ? c.textPrimary : c.textSecondary,
                        ),
                      ),
                      const SizedBox(height: TfSpacing.s1),
                      SyncMuted(body),
                    ],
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

/// Buttons that wrap to the next line instead of overflowing.
class SyncButtonRow extends StatelessWidget {
  const SyncButtonRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: TfSpacing.s3,
        runSpacing: TfSpacing.s3,
        children: children,
      );
}

/// A short confirmation toast (nothing happens in a screen without a scope).
void showSyncToast(BuildContext context, String message) {
  TfOverlayScope.maybeOf(context)?.showToast(
    TfToastData(message: message, dismissLabel: context.l10n.commonDismiss),
  );
}
