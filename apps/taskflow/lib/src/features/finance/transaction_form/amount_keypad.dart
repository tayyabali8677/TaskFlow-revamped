/// The numeric keypad of the transaction form (S-60, Android).
///
/// Amount entry is the most repeated action in the module, so on a phone a
/// keypad replaces the system keyboard on the amount field only: digits, a
/// decimal point (disabled for a currency without decimals), backspace (hold
/// to clear). Keys are at least 48 dp. The same keys work from a hardware
/// keyboard (digits, the numpad, period, backspace), so a tablet with a
/// keyboard and the Windows build behave the same way.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/shortcuts/shortcut_registry.dart';
import '../../../l10n/l10n.dart';

/// A key of the amount keypad.
sealed class AmountKey {
  const AmountKey();
}

final class DigitKey extends AmountKey {
  const DigitKey(this.digit);
  final int digit;
}

final class DecimalKey extends AmountKey {
  const DecimalKey();
}

final class BackspaceKey extends AmountKey {
  const BackspaceKey();
}

final class ClearKey extends AmountKey {
  const ClearKey();
}

/// The amount key a hardware [key] stands for, or null when it is not one.
AmountKey? amountKeyOf(LogicalKeyboardKey key) {
  // Which keys are the keypad's is the registry's to say (and the shortcut
  // reference's to list).
  if (!AppShortcutRegistry.keypadDigits.usesKey(key) &&
      !AppShortcutRegistry.keypadDecimal.usesKey(key) &&
      !AppShortcutRegistry.keypadBackspace.usesKey(key) &&
      !AppShortcutRegistry.keypadClear.usesKey(key)) {
    return null;
  }
  const digits = [
    LogicalKeyboardKey.digit0,
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];
  const numpad = [
    LogicalKeyboardKey.numpad0,
    LogicalKeyboardKey.numpad1,
    LogicalKeyboardKey.numpad2,
    LogicalKeyboardKey.numpad3,
    LogicalKeyboardKey.numpad4,
    LogicalKeyboardKey.numpad5,
    LogicalKeyboardKey.numpad6,
    LogicalKeyboardKey.numpad7,
    LogicalKeyboardKey.numpad8,
    LogicalKeyboardKey.numpad9,
  ];
  final d = digits.indexOf(key);
  if (d >= 0) return DigitKey(d);
  final n = numpad.indexOf(key);
  if (n >= 0) return DigitKey(n);
  if (AppShortcutRegistry.keypadDecimal.usesKey(key)) return const DecimalKey();
  if (AppShortcutRegistry.keypadBackspace.usesKey(key)) {
    return const BackspaceKey();
  }
  if (AppShortcutRegistry.keypadClear.usesKey(key)) return const ClearKey();
  return null;
}

/// Smallest a key is: the touch target of the Android density.
const double amountKeyHeight = 56;

class AmountKeypad extends StatelessWidget {
  const AmountKeypad({
    super.key,
    required this.decimalsAllowed,
    required this.onKey,
  });

  /// False for a currency without decimal places: the point is disabled.
  final bool decimalsAllowed;
  final ValueChanged<AmountKey> onKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget digit(int d) => _Key(
          label: '$d',
          semanticLabel: '$d',
          onTap: () => onKey(DigitKey(d)),
        );
    return Semantics(
      container: true,
      label: l10n.fformKeypadLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in const [
            [1, 2, 3],
            [4, 5, 6],
            [7, 8, 9],
          ])
            _Row([for (final d in row) digit(d)]),
          _Row([
            _Key(
              label: '.',
              semanticLabel: decimalsAllowed
                  ? l10n.fformKeypadDecimal
                  : l10n.fformKeypadDecimalOff,
              onTap: decimalsAllowed ? () => onKey(const DecimalKey()) : null,
            ),
            digit(0),
            _Key(
              icon: Icons.backspace_outlined,
              semanticLabel: l10n.fformKeypadBackspace,
              onTap: () => onKey(const BackspaceKey()),
              onLongPress: () => onKey(const ClearKey()),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.keys);

  final List<Widget> keys;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: Row(
        children: [
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) const SizedBox(width: TfSpacing.s3),
            Expanded(child: keys[i]),
          ],
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.semanticLabel,
    required this.onTap,
    this.label,
    this.icon,
    this.onLongPress,
  });

  final String? label;
  final IconData? icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Material(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.md),
        child: InkWell(
          // A key press must not take the caret away from the amount field.
          canRequestFocus: false,
          borderRadius: BorderRadius.circular(TfRadius.md),
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: amountKeyHeight),
            child: Center(
              child: icon != null
                  ? Icon(icon, color: c.textPrimary)
                  : Text(
                      label!,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: enabled ? c.textPrimary : c.textDisabled,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
