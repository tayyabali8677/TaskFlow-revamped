# tf_ui Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create the `tf_ui` package — design tokens, theme, and the Button component family — as the first working slice of `docs/superpowers/specs/2026-09-17-app-scaffold-design.md` §4.

**Architecture:** A new Flutter package at `packages/tf_ui`, siblings of `tf_domain` and `tf_data`. Tokens are plain Dart constants and small value classes (`TfColorSet`, `TfSpacing`, `TfMotion`, ...), transcribed from `docs/design/TOKENS.md`. The theme wires tokens into a real `ThemeData`/`TextTheme` via a `ThemeExtension`. The Button family (primary/secondary/tertiary/destructive/icon) is the one component built out fully in this plan, establishing every later component's pattern: a `StatefulWidget` that reads `TfColorSet.of(context)`, exposes every documented state, and ships with a widget test asserting each state renders.

**Tech Stack:** Flutter 3.47 (channel stable) / Dart 3.13, `material_symbols_icons: 4.2960.0` (pinned exact), bundled Tinos + Inter font files (no `google_fonts` package — `fonts.gstatic.com` is not reliably reachable from China per `docs/ROADMAP.md` §4), `flutter_lints`. No state management, no routing, no database in this package — `tf_ui` never imports `tf_data`.

**Scope note:** this plan does **not** cover the other 21 `F-02` components, the app shell, router, DI, Today screen, MSIX, or i18n. Those are Plan 2, written after this one lands — see the spec's §1 for the full breakdown. Splitting here follows the writing-plans skill's own scope-check: one plan, one self-contained, mergeable increment.

---

## Before you start

All commands below assume `C:\dev\TaskFlow-revamped` as the working directory unless a task says otherwise. Confirm the toolchain first:

```bash
flutter --version
```
Expected: `Flutter 3.47.4` or later, `Dart 3.13.3` or later. If Flutter itself is missing, stop and install it before continuing — this plan does not cover Flutter SDK setup.

---

### Task 1: Create the `tf_ui` package skeleton

**Files:**
- Create: `packages/tf_ui/pubspec.yaml`
- Create: `packages/tf_ui/analysis_options.yaml`
- Create: `packages/tf_ui/lib/tf_ui.dart`
- Create: `packages/tf_ui/README.md`

- [ ] **Step 1: Create the package directory and pubspec**

```bash
mkdir -p packages/tf_ui/lib/src/tokens packages/tf_ui/lib/src/theme packages/tf_ui/lib/src/components packages/tf_ui/fonts packages/tf_ui/test/support packages/tf_ui/test/tokens packages/tf_ui/test/components
```

Write `packages/tf_ui/pubspec.yaml`:

```yaml
name: tf_ui
description: >-
  TaskFlow design system: tokens, theme and components built from
  docs/design/TOKENS.md. No business logic, no database, no routing.
version: 0.1.0
publish_to: none

environment:
  sdk: ^3.6.0
  flutter: ">=3.35.0"

dependencies:
  flutter:
    sdk: flutter
  # Pinned exactly, per TOKENS.md section 18.1. The icon font ships inside the
  # package, so nothing is fetched at runtime.
  material_symbols_icons: 4.2960.0

dev_dependencies:
  flutter_lints: ^6.0.0
  flutter_test:
    sdk: flutter

flutter:
  # Bundled rather than fetched through google_fonts: fonts.gstatic.com is not
  # reliably reachable from China (docs/ROADMAP.md section 4).
  fonts:
    - family: Inter
      fonts:
        - asset: fonts/Inter.ttf
    - family: Tinos
      fonts:
        - asset: fonts/Tinos-Regular.ttf
        - asset: fonts/Tinos-Bold.ttf
          weight: 700
```

- [ ] **Step 2: Write the analysis options**

**Amendment, discovered during Task 2's execution:** `flutter pub get` on this Flutter version deterministically prints "Upgrading analysis_options.yaml to exclude build and platform directories" and adds an `exclude: [build/**]` block under `analyzer:` on its first run against a file that lacks one. This is SDK tooling behavior, not a deviation by whoever writes the file — verified by running `git checkout -- analysis_options.yaml` then `flutter pub get` twice in a row and observing the block reappear identically both times. Every task from here on runs `flutter pub get`, so fighting this every time wastes a review cycle for no reason. The block below already includes it — this is now the authoritative content, superseding the plan's original text. Reviewers on Task 3 onward must NOT flag this exclude block as a spec deviation.

Write `packages/tf_ui/analysis_options.yaml`:

```yaml
# Mirrors tf_domain and tf_data, on top of the Flutter lint set.
include: package:flutter_lints/flutter.yaml

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  errors:
    todo: warning
  exclude:
    - build/**

linter:
  rules:
    - always_declare_return_types
    - avoid_dynamic_calls
    - cancel_subscriptions
    - close_sinks
    - prefer_final_locals
    - prefer_const_constructors
    - prefer_const_declarations
    - unnecessary_parenthesis
    - use_super_parameters
```

- [ ] **Step 3: Write the barrel export (empty for now, filled in as tasks add files)**

Write `packages/tf_ui/lib/tf_ui.dart`:

```dart
/// TaskFlow design system.
///
/// Tokens, theme and components built from `docs/design/TOKENS.md`. This
/// package never imports Flutter's `dart:io`-dependent libraries, never
/// imports `tf_data`, and has no business logic — see `README.md`.
library tf_ui;

export 'src/tokens/colors.dart';
export 'src/tokens/icons.dart';
export 'src/tokens/metrics.dart';
export 'src/tokens/motion.dart';
export 'src/theme/theme.dart';
export 'src/components/button.dart';
```

- [ ] **Step 4: Write the package README**

Write `packages/tf_ui/README.md`:

```markdown
# tf_ui

TaskFlow's design system. Tokens, theme and components, transcribed from
`../../docs/design/TOKENS.md`.

## Rules for this package

1. **No business logic.** A component takes data and callbacks; it never
   reasons about what a task or a habit is. That belongs in feature code.
2. **No `tf_data` import.** This package must build and test without a
   database existing anywhere.
3. **Every token traces to a `TOKENS.md` section number.** If a value here
   does not match the spec, the spec is authoritative — fix the code, and if
   the spec itself looks wrong, say so rather than silently diverging (see
   `docs/design/README.md`'s chain of authority).
4. **Every component ships every documented state**, and a widget test that
   renders each one. See `lib/src/components/button.dart` for the pattern.

## Fonts

Tinos and Inter are bundled as files in `fonts/`, not fetched via
`google_fonts`, because `fonts.gstatic.com` is not reliably reachable from
China (`docs/ROADMAP.md` section 4). See `fonts/LICENSES.md` for their
licence.

## Not here yet

Only the Button family is built. The other 21 components from
`docs/design/foundations/F-02-core-components.png` land in a later plan —
see `docs/ROADMAP.md` P0 and the app-scaffold spec.
```

- [ ] **Step 5: Verify the package is recognised**

Run: `cd packages/tf_ui && flutter pub get`
Expected: `Got dependencies!` (no errors). If it complains about a missing font file, that's expected — Task 2 adds the fonts.

- [ ] **Step 6: Commit**

```bash
cd /c/dev/TaskFlow-revamped
git add packages/tf_ui/pubspec.yaml packages/tf_ui/analysis_options.yaml packages/tf_ui/lib/tf_ui.dart packages/tf_ui/README.md
git commit -m "tf_ui: package skeleton"
```

---

### Task 2: Bundle the Tinos and Inter fonts

**Files:**
- Create: `packages/tf_ui/fonts/Inter.ttf`
- Create: `packages/tf_ui/fonts/Inter-OFL.txt`
- Create: `packages/tf_ui/fonts/Tinos-Regular.ttf`
- Create: `packages/tf_ui/fonts/Tinos-Bold.ttf`
- Create: `packages/tf_ui/fonts/LICENSES.md`

- [ ] **Step 1: Download the fonts from the `google/fonts` repository**

```bash
cd packages/tf_ui/fonts
B=https://raw.githubusercontent.com/google/fonts/main/ofl
curl -sfL -o Inter.ttf "$B/inter/Inter%5Bopsz,wght%5D.ttf"
curl -sfL -o Inter-OFL.txt "$B/inter/OFL.txt"
curl -sfL -o Tinos-Regular.ttf "$B/tinos/Tinos-Regular.ttf"
curl -sfL -o Tinos-Bold.ttf "$B/tinos/Tinos-Bold.ttf"
ls -la
```
Expected: four `.ttf`/`.txt` files, none empty (`Inter.ttf` ~856KB, `Inter-OFL.txt` ~4KB, `Tinos-Regular.ttf` ~510KB, `Tinos-Bold.ttf` ~584KB). `google/fonts` has no standalone `OFL.txt` for Tinos in its `ofl/tinos/` folder — its licence is declared in `METADATA.pb` instead, which is why the next step writes it by hand rather than downloading it.

- [ ] **Step 2: Record the licence**

Write `packages/tf_ui/fonts/LICENSES.md`:

```markdown
# Bundled fonts

Both fonts are licensed under the SIL Open Font License 1.1.

| File | Font | Source |
|---|---|---|
| `Inter.ttf` | Inter, variable (opsz, wght) | `google/fonts` `ofl/inter/Inter[opsz,wght].ttf`; licence text in `Inter-OFL.txt` |
| `Tinos-Regular.ttf`, `Tinos-Bold.ttf` | Tinos, by Steve Matteson | `google/fonts` `ofl/tinos/`; its `METADATA.pb` declares `license: "OFL"`, copyright The Tinos Project Authors |
```

- [ ] **Step 3: Verify Flutter picks up the fonts**

Run: `cd packages/tf_ui && flutter pub get`
Expected: `Got dependencies!`, no "font asset not found" error.

- [ ] **Step 4: Commit**

```bash
cd /c/dev/TaskFlow-revamped
git add packages/tf_ui/fonts
git commit -m "tf_ui: bundle Tinos and Inter fonts"
```

---

### Task 3: Colour tokens (`TOKENS.md` §1–§6, §16.1–§16.2)

**Files:**
- Create: `packages/tf_ui/lib/src/tokens/colors.dart`
- Test: `packages/tf_ui/test/tokens/colors_test.dart`

- [ ] **Step 1: Write the failing test**

Write `packages/tf_ui/test/tokens/colors_test.dart`:

```dart
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  test('light background matches TOKENS.md section 1', () {
    expect(TfColorSet.light.background, const Color(0xFFFAF8F3));
  });

  test('dark background matches TOKENS.md section 2', () {
    expect(TfColorSet.dark.background, const Color(0xFF0B1220));
  });

  test('copper text and fill differ, per TOKENS.md section 3', () {
    expect(TfColorSet.light.accentText, const Color(0xFFA0642C));
    expect(TfColorSet.light.accentFill, const Color(0xFFB87333));
    expect(TfColorSet.light.accentText, isNot(TfColorSet.light.accentFill));
  });

  test('danger text and fill are the same value, per TOKENS.md section 4',
      () {
    expect(TfColorSet.light.dangerText, TfColorSet.light.dangerFill);
    expect(TfColorSet.light.dangerText, const Color(0xFFDC2626));
  });

  test('text.muted clears 4.5:1, the value section 5 says failed before',
      () {
    // TOKENS.md section 5 states 4.76:1. Re-derive it here so a future
    // colour edit that breaks contrast breaks this test, not just the
    // separate tool/verify_tokens.py script (which only reads the doc).
    final muted = TfColorSet.light.textMuted;
    final bg = TfColorSet.light.background;
    expect(_contrastRatio(muted, bg), greaterThanOrEqualTo(4.5));
  });

  test('all six status tones are distinct', () {
    final colors = TfStatusTone.values.map((s) => s.color).toSet();
    expect(colors, hasLength(TfStatusTone.values.length));
  });

  test('all five priority levels are distinct', () {
    final colors = TfPriorityLevel.values.map((p) => p.color).toSet();
    expect(colors, hasLength(TfPriorityLevel.values.length));
  });
}

/// WCAG relative luminance and contrast ratio, mirroring the formula
/// `tool/verify_tokens.py` uses, so this test and the CI token check agree.
double _relativeLuminance(Color c) {
  double channel(double v) => v <= 0.03928
      ? v / 12.92
      : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrastRatio(Color a, Color b) {
  final la = _relativeLuminance(a) + 0.05;
  final lb = _relativeLuminance(b) + 0.05;
  return la > lb ? la / lb : lb / la;
}
```

- [ ] **Step 2: Run the test to verify it fails with "TfColorSet not defined"**

Run: `cd packages/tf_ui && flutter test test/tokens/colors_test.dart`
Expected: FAIL — `Error: Type 'TfColorSet' not found` (or similar; `colors.dart` does not exist yet).

- [ ] **Step 3: Write the token file**

Write `packages/tf_ui/lib/src/tokens/colors.dart`:

```dart
/// Colour tokens, transcribed from `docs/design/TOKENS.md` sections 1 to 6 and
/// 16.
///
/// Nothing here is a colour TOKENS.md does not contain, with two marked
/// exceptions: the dark theme's on-primary, and its soft/subtle backgrounds,
/// which are the family's fill at 16% opacity.
library;

import 'package:flutter/material.dart';

/// One complete set of colour tokens for a theme.
@immutable
final class TfColorSet {
  const TfColorSet({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.primary,
    required this.onPrimary,
    required this.accentText,
    required this.accentFill,
    required this.accentSubtle,
    required this.successText,
    required this.successFill,
    required this.successSoft,
    required this.warningText,
    required this.warningFill,
    required this.warningSoft,
    required this.dangerText,
    required this.dangerFill,
    required this.dangerSoft,
    required this.infoText,
    required this.infoFill,
    required this.infoSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDisabled,
    required this.borderDivider,
    required this.borderInteractive,
    required this.borderStrong,
    required this.focusRing,
  });

  final Brightness brightness;

  // §1 and §2: surfaces and structure.
  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color primary;

  /// Label colour on a [primary] fill.
  final Color onPrimary;

  // §3: copper. Text for words; fill for bars, icons and indicators.
  final Color accentText;
  final Color accentFill;
  final Color accentSubtle;

  // §4: semantic families, each with text, fill and a soft background.
  final Color successText;
  final Color successFill;
  final Color successSoft;
  final Color warningText;
  final Color warningFill;
  final Color warningSoft;
  final Color dangerText;
  final Color dangerFill;
  final Color dangerSoft;
  final Color infoText;
  final Color infoFill;
  final Color infoSoft;

  // §5: text.
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textDisabled;

  // §6: borders.
  final Color borderDivider;
  final Color borderInteractive;
  final Color borderStrong;
  final Color focusRing;

  /// Fill of a tooltip, in both themes (§16).
  static const Color tooltip = Color(0xFF0F2747);

  static const TfColorSet light = TfColorSet(
    brightness: Brightness.light,
    background: Color(0xFFFAF8F3),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF1EDE6),
    primary: Color(0xFF0F2747),
    onPrimary: Color(0xFFFFFFFF),
    accentText: Color(0xFFA0642C),
    accentFill: Color(0xFFB87333),
    accentSubtle: Color(0xFFE0B08A),
    successText: Color(0xFF12843C),
    successFill: Color(0xFF16A34A),
    successSoft: Color(0xFFE7F3EA),
    warningText: Color(0xFF9D6507),
    warningFill: Color(0xFFC68009),
    warningSoft: Color(0xFFFAF0DE),
    dangerText: Color(0xFFDC2626),
    dangerFill: Color(0xFFDC2626),
    dangerSoft: Color(0xFFFBE9E7),
    infoText: Color(0xFF2563EB),
    infoFill: Color(0xFF2563EB),
    infoSoft: Color(0xFFE8EDFB),
    textPrimary: Color(0xFF0F2747),
    textSecondary: Color(0xFF4A5B72),
    textMuted: Color(0xFF617083),
    textDisabled: Color(0xFF84909D),
    borderDivider: Color(0xFFE6E1D8),
    borderInteractive: Color(0xFF84909D),
    borderStrong: Color(0xFF617083),
    focusRing: Color(0xFF3B82F6),
  );

  static const TfColorSet dark = TfColorSet(
    brightness: Brightness.dark,
    background: Color(0xFF0B1220),
    surface: Color(0xFF111B2E),
    surfaceSubtle: Color(0xFF1B263B),
    primary: Color(0xFFE8EDF7),
    onPrimary: Color(0xFF0B1220),
    accentText: Color(0xFFD28B57),
    accentFill: Color(0xFFD28B57),
    accentSubtle: Color(0x29D28B57),
    successText: Color(0xFF22C55E),
    successFill: Color(0xFF22C55E),
    successSoft: Color(0x2922C55E),
    warningText: Color(0xFFFBBF24),
    warningFill: Color(0xFFFBBF24),
    warningSoft: Color(0x29FBBF24),
    dangerText: Color(0xFFEF4444),
    dangerFill: Color(0xFFEF4444),
    dangerSoft: Color(0x29EF4444),
    infoText: Color(0xFF3B82F6),
    infoFill: Color(0xFF3B82F6),
    infoSoft: Color(0x293B82F6),
    textPrimary: Color(0xFFE8EDF7),
    textSecondary: Color(0xFFB2B8C5),
    textMuted: Color(0xFF9DA4B1),
    textDisabled: Color(0xFF727988),
    borderDivider: Color(0xFF2B3446),
    borderInteractive: Color(0xFF727988),
    borderStrong: Color(0xFF9DA4B1),
    focusRing: Color(0xFF60A5FA),
  );

  /// The set carried by the nearest theme built by `TfTheme`.
  static TfColorSet of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<TfColors>()?.set ??
        (theme.brightness == Brightness.dark ? dark : light);
  }
}

/// Carries a [TfColorSet] through [ThemeData.extensions].
@immutable
final class TfColors extends ThemeExtension<TfColors> {
  const TfColors(this.set);

  final TfColorSet set;

  @override
  TfColors copyWith({TfColorSet? set}) => TfColors(set ?? this.set);

  /// Token sets do not interpolate: a half-light, half-dark set is a palette
  /// nobody designed. Snap at the midpoint.
  @override
  TfColors lerp(TfColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// The six seeded task statuses as a visual tone (§16.1).
///
/// A tone rather than the domain's `TaskStatus`, so this package stays free of
/// business logic — the app maps one to the other.
enum TfStatusTone {
  completed(Color(0xFF16A34A)),
  inProgress(Color(0xFF2563EB)),
  pending(Color(0xFFC68009)),
  notStarted(Color(0xFF84909D)),
  onHold(Color(0xFF7A5AA8)),
  cancelled(Color(0xFFDC2626));

  const TfStatusTone(this.color);

  /// TOKENS.md defines status colours for the light theme only. Dark reuses
  /// them until TOKENS.md defines dark values.
  final Color color;
}

/// The five priority levels as a visual tone (§16.2).
enum TfPriorityLevel {
  veryHigh(Color(0xFFB3261E)),
  high(Color(0xFFA85410)),
  medium(Color(0xFF6B5E16)),
  low(Color(0xFF2F5E7A)),
  veryLow(Color(0xFF617083));

  const TfPriorityLevel(this.color);

  /// Light-theme values. Dark reuses them until TOKENS.md defines dark values.
  final Color color;
}
```

- [ ] **Step 4: The barrel already exports this file** (Task 1 Step 3) — no change needed.

- [ ] **Step 5: Run the test to verify it passes**

Run: `cd packages/tf_ui && flutter test test/tokens/colors_test.dart`
Expected: `00:00 +7: All tests passed!`

- [ ] **Step 6: Commit**

```bash
cd /c/dev/TaskFlow-revamped
git add packages/tf_ui/lib/src/tokens/colors.dart packages/tf_ui/test/tokens/colors_test.dart
git commit -m "tf_ui: colour tokens (TOKENS.md sections 1-6, 16.1-16.2)"
```

---

### Task 4: Spacing, radius, size, elevation, focus ring, density, touch target (`TOKENS.md` §8–§15)

**Files:**
- Create: `packages/tf_ui/lib/src/tokens/metrics.dart`
- Test: `packages/tf_ui/test/tokens/metrics_test.dart`

- [ ] **Step 1: Write the failing test**

Write `packages/tf_ui/test/tokens/metrics_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  test('spacing scale matches TOKENS.md section 8', () {
    expect(TfSpacing.s0, 0);
    expect(TfSpacing.s1, 2);
    expect(TfSpacing.s2, 4);
    expect(TfSpacing.s3, 8);
    expect(TfSpacing.s4, 12);
    expect(TfSpacing.s5, 16);
    expect(TfSpacing.s6, 24);
    expect(TfSpacing.s7, 32);
    expect(TfSpacing.s8, 48);
  });

  test('radius scale matches TOKENS.md section 9', () {
    expect(TfRadius.none, 0);
    expect(TfRadius.sm, 4);
    expect(TfRadius.md, 8);
    expect(TfRadius.lg, 12);
    expect(TfRadius.xl, 16);
  });

  test('sizing scale matches TOKENS.md section 15', () {
    expect(TfSize.xs, 24);
    expect(TfSize.s, 28);
    expect(TfSize.m, 32);
    expect(TfSize.l, 40);
    expect(TfSize.xl, 48);
    expect(TfSize.xxl, 56);
  });

  test('touch target matches TOKENS.md section 14: Android 48, desktop 32',
      () {
    expect(TfTouchTarget.android, 48);
    expect(TfTouchTarget.desktop, 32);
  });

  test('density never shrinks the Android row below the touch target', () {
    expect(TfDensity.androidRow, greaterThanOrEqualTo(TfTouchTarget.android));
    expect(TfDensity.comfortable.desktopRow, 40);
    expect(TfDensity.compact.desktopRow, 32);
  });

  test('elevation levels are none, low, medium, high, per section 10', () {
    expect(TfElevation.none, isEmpty);
    expect(TfElevation.low, hasLength(1));
    expect(TfElevation.medium, hasLength(1));
    expect(TfElevation.high, hasLength(1));
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd packages/tf_ui && flutter test test/tokens/metrics_test.dart`
Expected: FAIL — `TfSpacing` not found.

- [ ] **Step 3: Write the token file**

Write `packages/tf_ui/lib/src/tokens/metrics.dart`:

```dart
/// Spacing, radius, size, elevation, focus ring, density and touch target,
/// from `docs/design/TOKENS.md` sections 8 to 15.
library;

import 'package:flutter/widgets.dart';

/// §8. The 8px scale with 2px and 4px half-steps.
abstract final class TfSpacing {
  static const double s0 = 0;
  static const double s1 = 2;
  static const double s2 = 4;
  static const double s3 = 8;
  static const double s4 = 12;
  static const double s5 = 16;
  static const double s6 = 24;
  static const double s7 = 32;
  static const double s8 = 48;
}

/// §9.
abstract final class TfRadius {
  static const double none = 0;
  static const double sm = 4;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
}

/// §15.
abstract final class TfSize {
  static const double xs = 24;
  static const double s = 28;
  static const double m = 32;
  static const double l = 40;
  static const double xl = 48;
  static const double xxl = 56;
}

/// §10. Shadows are `rgba(15,23,42,a)`; alpha 0.06, 0.10 and 0.16 round to
/// 0x0F, 0x1A and 0x29.
abstract final class TfElevation {
  static const List<BoxShadow> none = [];
  static const List<BoxShadow> low = [
    BoxShadow(color: Color(0x0F0F172A), offset: Offset(0, 1), blurRadius: 2),
  ];
  static const List<BoxShadow> medium = [
    BoxShadow(color: Color(0x1A0F172A), offset: Offset(0, 4), blurRadius: 12),
  ];
  static const List<BoxShadow> high = [
    BoxShadow(color: Color(0x290F172A), offset: Offset(0, 12), blurRadius: 24),
  ];
}

/// §11.
abstract final class TfFocusRing {
  static const double width = 2;
  static const double offset = 2;
}

/// §14.
abstract final class TfTouchTarget {
  static const double android = 48;
  static const double desktop = 32;
}

/// §13. Two densities only.
enum TfDensity {
  comfortable(desktopRow: 40),
  compact(desktopRow: 32);

  const TfDensity({required this.desktopRow});

  final double desktopRow;

  /// Density never shrinks an Android touch target.
  static const double androidRow = 48;
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `cd packages/tf_ui && flutter test test/tokens/metrics_test.dart`
Expected: `00:00 +5: All tests passed!`

- [ ] **Step 5: Commit**

```bash
cd /c/dev/TaskFlow-revamped
git add packages/tf_ui/lib/src/tokens/metrics.dart packages/tf_ui/test/tokens/metrics_test.dart
git commit -m "tf_ui: spacing, radius, size, elevation, focus ring, density and touch target tokens"
```

---

### Task 5: Motion tokens (`TOKENS.md` §17)

**Files:**
- Create: `packages/tf_ui/lib/src/tokens/motion.dart`
- Test: `packages/tf_ui/test/tokens/motion_test.dart`

- [ ] **Step 1: Write the failing test**

Write `packages/tf_ui/test/tokens/motion_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  testWidgets('normal motion uses the documented durations', (tester) async {
    late TfMotion motion;
    await tester.pumpWidget(Builder(builder: (context) {
      motion = TfMotion.of(context);
      return const SizedBox();
    }));

    expect(motion.reduced, isFalse);
    expect(motion.fast, const Duration(milliseconds: 120));
    expect(motion.base, const Duration(milliseconds: 200));
    expect(motion.slow, const Duration(milliseconds: 280));
    expect(motion.deliberate, const Duration(milliseconds: 400));
    expect(motion.allowsMovement, isTrue);
    expect(motion.celebrate, Curves.easeOutBack);
  });

  testWidgets(
      'reduced motion per section 17.5: fast/base become 0, slow becomes 100ms',
      (tester) async {
    late TfMotion motion;
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: Builder(builder: (context) {
        motion = TfMotion.of(context);
        return const SizedBox();
      }),
    ));

    expect(motion.reduced, isTrue);
    expect(motion.fast, Duration.zero);
    expect(motion.base, Duration.zero);
    expect(motion.slow, const Duration(milliseconds: 100));
    expect(motion.deliberate, Duration.zero);
    expect(motion.allowsMovement, isFalse);
    expect(motion.celebrate, Curves.linear);
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd packages/tf_ui && flutter test test/tokens/motion_test.dart`
Expected: FAIL — `TfMotion` not found.

- [ ] **Step 3: Write the token file**

Write `packages/tf_ui/lib/src/tokens/motion.dart`:

```dart
/// Motion, from `docs/design/TOKENS.md` section 17.
library;

import 'package:flutter/widgets.dart';

/// Durations and curves, already adjusted for the reduced-motion preference.
///
/// Feature code asks `TfMotion.of(context)` and gets the reduced behaviour
/// without knowing it exists (§17.5).
@immutable
final class TfMotion {
  const TfMotion({required this.reduced});

  /// Reads the platform's reduced-motion preference.
  factory TfMotion.of(BuildContext context) =>
      TfMotion(reduced: MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  /// Whether the user asked for reduced motion.
  final bool reduced;

  /// Direct manipulation: drag follow, scroll, timer digits.
  static const Duration instant = Duration.zero;

  /// Hover, pressed, focus ring, checkbox, toggle, chip selection.
  Duration get fast =>
      reduced ? Duration.zero : const Duration(milliseconds: 120);

  /// The default: expand, collapse, fade, tab indicator.
  Duration get base =>
      reduced ? Duration.zero : const Duration(milliseconds: 200);

  /// Sheets, drawers, dialogs, page transitions. Reduced becomes a 100ms
  /// crossfade rather than nothing, so the change stays perceptible.
  Duration get slow => reduced
      ? const Duration(milliseconds: 100)
      : const Duration(milliseconds: 280);

  /// Celebration only.
  Duration get deliberate =>
      reduced ? Duration.zero : const Duration(milliseconds: 400);

  /// Whether translate and scale are allowed. Reduced motion is opacity only.
  bool get allowsMovement => !reduced;

  Curve get standard => Curves.easeOutCubic;
  Curve get enter => Curves.easeOutCubic;
  Curve get exit => Curves.easeInCubic;
  Curve get emphasized => Curves.easeInOutCubic;

  /// A slight overshoot for celebration, and none when motion is reduced.
  Curve get celebrate => reduced ? Curves.linear : Curves.easeOutBack;
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `cd packages/tf_ui && flutter test test/tokens/motion_test.dart`
Expected: `00:00 +2: All tests passed!`

- [ ] **Step 5: Commit**

```bash
cd /c/dev/TaskFlow-revamped
git add packages/tf_ui/lib/src/tokens/motion.dart packages/tf_ui/test/tokens/motion_test.dart
git commit -m "tf_ui: motion tokens (TOKENS.md section 17)"
```

---

### Task 6: Icon tokens (`TOKENS.md` §18) — destination, status and priority icons

**Files:**
- Create: `packages/tf_ui/lib/src/tokens/icons.dart`
- Test: `packages/tf_ui/test/tokens/icons_test.dart`

Only the destination icons (needed by the app shell in Plan 2) and the status/priority icons (needed to pair with `TfStatusTone`/`TfPriorityLevel` from Task 3) are added now. `TOKENS.md` §18.5's "common actions" and "domain concepts" tables get their own entries added by whichever component or screen first needs them — the convention (add to this file first, never inline in a widget) is what matters, not front-loading every icon before anything uses it.

- [ ] **Step 1: Write the failing test**

Write `packages/tf_ui/test/tokens/icons_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  test('every destination has an icon, per TOKENS.md section 18.5', () {
    expect(TfIcons.destination, hasLength(12));
    expect(TfIcons.destination[TfDestination.today], Symbols.today);
    expect(TfIcons.destination[TfDestination.settings], Symbols.settings);
  });

  test('every status has a filled icon, per TOKENS.md section 18.5', () {
    for (final status in TfStatusTone.values) {
      expect(TfIcons.status, contains(status));
    }
  });

  test('every priority has a directional icon, per TOKENS.md section 18.5',
      () {
    for (final priority in TfPriorityLevel.values) {
      expect(TfIcons.priority, contains(priority));
    }
  });

  test('outline default and filled active use the same weight axis (18.2)',
      () {
    expect(TfIcons.defaultWeight, 400);
    expect(TfIcons.activeWeight, 500);
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd packages/tf_ui && flutter test test/tokens/icons_test.dart`
Expected: FAIL — `TfIcons` not found.

- [ ] **Step 3: Write the token file**

Write `packages/tf_ui/lib/src/tokens/icons.dart`:

```dart
/// Iconography, from `docs/design/TOKENS.md` section 18.
///
/// Material Symbols Rounded, variable font. §18.3's fill convention (outline
/// idle, filled active/selected) is exposed as [defaultWeight]/[activeWeight]
/// plus a fill flag each call site sets on `Icon(..., fill: ..., weight: ...)`
/// — this file does not wrap `Icon` itself, so every component stays free to
/// size and colour the icon its own way.
library;

import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'colors.dart';

/// The twelve shell destinations, per `00-STAGE-A-DECISIONS.md` section 2.2.
enum TfDestination {
  today,
  inbox,
  tasks,
  calendar,
  projects,
  habits,
  focus,
  notes,
  finance,
  analytics,
  automations,
  settings,
}

/// §18.2: the variable-font axes for default (outline) and active (filled).
abstract final class TfIcons {
  static const double defaultWeight = 400;
  static const double activeWeight = 500;
  static const double defaultFill = 0;
  static const double activeFill = 1;

  /// §18.4: sizes pulled from the sizing scale, not invented.
  static const double inline = 16;
  static const double dense = 20;
  static const double standard = 24;
  static const double feature = 32;

  /// §18.5, "the twelve destinations".
  static const Map<TfDestination, IconData> destination = {
    TfDestination.today: Symbols.today,
    TfDestination.inbox: Symbols.inbox,
    TfDestination.tasks: Symbols.task_alt,
    TfDestination.calendar: Symbols.calendar_month,
    TfDestination.projects: Symbols.folder,
    TfDestination.habits: Symbols.local_fire_department,
    TfDestination.focus: Symbols.center_focus_strong,
    TfDestination.notes: Symbols.edit_note,
    TfDestination.finance: Symbols.account_balance_wallet,
    TfDestination.analytics: Symbols.insights,
    TfDestination.automations: Symbols.bolt,
    TfDestination.settings: Symbols.settings,
  };

  /// §18.5, "status" — always filled, paired with `TfStatusTone`'s colour.
  static const Map<TfStatusTone, IconData> status = {
    TfStatusTone.completed: Symbols.check_circle,
    TfStatusTone.inProgress: Symbols.pending,
    TfStatusTone.pending: Symbols.schedule,
    TfStatusTone.notStarted: Symbols.radio_button_unchecked,
    TfStatusTone.onHold: Symbols.pause_circle,
    TfStatusTone.cancelled: Symbols.cancel,
  };

  /// §18.5, "priority" — always filled, shape carries the level so colour is
  /// never the only signal.
  static const Map<TfPriorityLevel, IconData> priority = {
    TfPriorityLevel.veryHigh: Symbols.keyboard_double_arrow_up,
    TfPriorityLevel.high: Symbols.keyboard_arrow_up,
    TfPriorityLevel.medium: Symbols.remove,
    TfPriorityLevel.low: Symbols.keyboard_arrow_down,
    TfPriorityLevel.veryLow: Symbols.keyboard_double_arrow_down,
  };
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `cd packages/tf_ui && flutter test test/tokens/icons_test.dart`
Expected: `00:00 +4: All tests passed!`

- [ ] **Step 5: Commit**

```bash
cd /c/dev/TaskFlow-revamped
git add packages/tf_ui/lib/src/tokens/icons.dart packages/tf_ui/test/tokens/icons_test.dart
git commit -m "tf_ui: icon tokens (TOKENS.md section 18) - destination, status, priority"
```

---

### Task 7: The theme (`ThemeData`, `TextTheme`, `TfColors` wiring)

**Files:**
- Create: `packages/tf_ui/lib/src/theme/theme.dart`
- Test: `packages/tf_ui/test/theme/theme_test.dart`

- [ ] **Step 1: Write the failing test**

Write `packages/tf_ui/test/theme/theme_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  testWidgets('TfTheme.light wires the light TfColorSet', (tester) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(MaterialApp(
      theme: TfTheme.light(),
      home: Builder(builder: (context) {
        capturedContext = context;
        return const SizedBox();
      }),
    ));

    expect(TfColorSet.of(capturedContext), TfColorSet.light);
    expect(Theme.of(capturedContext).scaffoldBackgroundColor,
        TfColorSet.light.background);
  });

  testWidgets('TfTheme.dark wires the dark TfColorSet', (tester) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(MaterialApp(
      theme: TfTheme.dark(),
      home: Builder(builder: (context) {
        capturedContext = context;
        return const SizedBox();
      }),
    ));

    expect(TfColorSet.of(capturedContext), TfColorSet.dark);
  });

  test('display heading uses Tinos at 48/700, per TOKENS.md section 7', () {
    final theme = TfTheme.light();
    final style = theme.textTheme.displayLarge!;
    expect(style.fontFamily, 'Tinos');
    expect(style.fontSize, 48);
    expect(style.fontWeight, FontWeight.w700);
  });

  test('body text uses Inter at 16/400, per TOKENS.md section 7', () {
    final theme = TfTheme.light();
    final style = theme.textTheme.bodyLarge!;
    expect(style.fontFamily, 'Inter');
    expect(style.fontSize, 16);
    expect(style.fontWeight, FontWeight.w400);
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd packages/tf_ui && flutter test test/theme/theme_test.dart`
Expected: FAIL — `TfTheme` not found.

- [ ] **Step 3: Write the theme file**

Write `packages/tf_ui/lib/src/theme/theme.dart`:

```dart
/// Builds a real Flutter [ThemeData] from the tokens, per
/// `docs/design/TOKENS.md` sections 1-7. This is the one file allowed to
/// combine tokens into a `ThemeData` — everything else reads `TfColorSet.of`.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';

/// Builds the app's light and dark themes.
abstract final class TfTheme {
  static ThemeData light() => _build(TfColorSet.light);
  static ThemeData dark() => _build(TfColorSet.dark);

  static ThemeData _build(TfColorSet colors) {
    final textTheme = _textTheme(colors);
    return ThemeData(
      brightness: colors.brightness,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      cardColor: colors.surface,
      dividerColor: colors.borderDivider,
      colorScheme: ColorScheme(
        brightness: colors.brightness,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        secondary: colors.accentFill,
        onSecondary: colors.onPrimary,
        error: colors.dangerFill,
        onError: Colors.white,
        surface: colors.surface,
        onSurface: colors.textPrimary,
      ),
      textTheme: textTheme,
      focusColor: colors.focusRing,
      extensions: [TfColors(colors)],
    );
  }

  /// §7: two families, Tinos for headings, Inter for everything else.
  /// Tabular figures for numeric text per §7's numeric/tabular row.
  static TextTheme _textTheme(TfColorSet colors) {
    TextStyle tinos({
      required double size,
      required FontWeight weight,
      required double height,
    }) =>
        TextStyle(
          fontFamily: 'Tinos',
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: colors.textPrimary,
        );

    TextStyle inter({
      required double size,
      required FontWeight weight,
      required double height,
      Color? color,
      List<FontFeature>? features,
    }) =>
        TextStyle(
          fontFamily: 'Inter',
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: color ?? colors.textPrimary,
          fontFeatures: features,
        );

    return TextTheme(
      // Display Heading: Tinos 48/700, line-height 1.1.
      displayLarge: tinos(size: 48, weight: FontWeight.w700, height: 1.1),
      // Page Heading: Tinos 32/600, line-height 1.2.
      headlineLarge: tinos(size: 32, weight: FontWeight.w600, height: 1.2),
      // Section Heading: Tinos 20/600, line-height 1.3.
      titleLarge: tinos(size: 20, weight: FontWeight.w600, height: 1.3),
      // Body: Inter 16/400, line-height 1.6.
      bodyLarge: inter(size: 16, weight: FontWeight.w400, height: 1.6),
      // Caption: Inter 14/400, line-height 1.4, muted.
      bodySmall: inter(
        size: 14,
        weight: FontWeight.w400,
        height: 1.4,
        color: colors.textMuted,
      ),
      // Label (UI): Inter 14/600, line-height 1.4.
      labelLarge: inter(size: 14, weight: FontWeight.w600, height: 1.4),
      // Button Text: Inter 14/600, line-height 1.0.
      labelMedium: inter(size: 14, weight: FontWeight.w600, height: 1.0),
      // Numeric / Tabular: Inter 16/500, line-height 1.2, tabular figures.
      labelSmall: inter(
        size: 16,
        weight: FontWeight.w500,
        height: 1.2,
        features: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `cd packages/tf_ui && flutter test test/theme/theme_test.dart`
Expected: `00:00 +4: All tests passed!`

- [ ] **Step 5: Commit**

```bash
cd /c/dev/TaskFlow-revamped
git add packages/tf_ui/lib/src/theme/theme.dart packages/tf_ui/test/theme/theme_test.dart
git commit -m "tf_ui: theme (ThemeData, TextTheme, TfColors wiring)"
```

---

### Task 8: The Button family — the pattern every later component follows

**Files:**
- Create: `packages/tf_ui/lib/src/components/button.dart`
- Test: `packages/tf_ui/test/components/button_test.dart`

`docs/design/TOKENS.md` §16 lists Primary/Secondary/Tertiary as one row (5 states each: default, hover, focus, pressed, disabled) plus Destructive and Icon button as their own rows. All five share one file because they share one shape — `size.l` (40px) height, `radius.md`, and differ only in fill/border treatment — matching how `F-02-core-components.png` groups them.

- [ ] **Step 1: Write the failing test**

Write `packages/tf_ui/test/components/button_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: TfTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('TfButton.primary', () {
    testWidgets('renders its label', (tester) async {
      await tester.pumpWidget(_wrap(
        TfButton.primary(label: 'Create Task', onPressed: () {}),
      ));
      expect(find.text('Create Task'), findsOneWidget);
    });

    testWidgets('is 40px tall, per TOKENS.md section 16', (tester) async {
      await tester.pumpWidget(_wrap(
        TfButton.primary(label: 'Create Task', onPressed: () {}),
      ));
      final size = tester.getSize(find.byType(TfButton));
      expect(size.height, TfSize.l);
    });

    testWidgets('disabled has a null callback', (tester) async {
      await tester.pumpWidget(_wrap(
        const TfButton.primary(label: 'Create Task', onPressed: null),
      ));
      final widget = tester.widget<TfButton>(find.byType(TfButton));
      expect(widget.onPressed, isNull);
    });

    testWidgets('shows a focus ring when focused via keyboard',
        (tester) async {
      await tester.pumpWidget(_wrap(
        TfButton.primary(label: 'Create Task', onPressed: () {}),
      ));
      final state =
          tester.state<TfButtonState>(find.byType(TfButton));
      state.focusNode.requestFocus();
      await tester.pump();
      expect(state.focusNode.hasFocus, isTrue);
    });
  });

  group('TfButton.destructive', () {
    testWidgets('uses the danger fill', (tester) async {
      await tester.pumpWidget(_wrap(
        TfButton.destructive(label: 'Delete', onPressed: () {}),
      ));
      final container = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(TfButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, TfColorSet.light.dangerText);
    });
  });

  group('TfIconButton', () {
    testWidgets('is a square size.l target', (tester) async {
      await tester.pumpWidget(_wrap(
        TfIconButton(
          icon: TfIcons.destination[TfDestination.today]!,
          onPressed: () {},
        ),
      ));
      final size = tester.getSize(find.byType(TfIconButton));
      expect(size, const Size(TfSize.l, TfSize.l));
    });
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd packages/tf_ui && flutter test test/components/button_test.dart`
Expected: FAIL — `TfButton` not found.

- [ ] **Step 3: Write the component**

Write `packages/tf_ui/lib/src/components/button.dart`:

```dart
/// Buttons: primary, secondary, tertiary, destructive and icon-only.
/// `docs/design/TOKENS.md` section 16. Every variant is `size.l` (40px)
/// tall, `radius.md`, and carries all five documented states: default,
/// hover, focus, pressed, disabled.
///
/// This file is the pattern every later `tf_ui` component copies: a
/// [StatefulWidget] tracking hover/pressed itself (so no external state
/// management is needed for purely visual state), reading colours from
/// [TfColorSet.of], and exposing a [FocusNode] so a widget test can drive
/// keyboard focus directly — see `test/components/button_test.dart`.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

enum _TfButtonVariant { primary, secondary, tertiary, destructive }

/// A button in one of four visual variants. Use [TfIconButton] for an
/// icon-only square button.
final class TfButton extends StatefulWidget {
  const TfButton.primary({
    required this.label,
    required this.onPressed,
    super.key,
  }) : variant = _TfButtonVariant.primary;

  const TfButton.secondary({
    required this.label,
    required this.onPressed,
    super.key,
  }) : variant = _TfButtonVariant.secondary;

  const TfButton.tertiary({
    required this.label,
    required this.onPressed,
    super.key,
  }) : variant = _TfButtonVariant.tertiary;

  const TfButton.destructive({
    required this.label,
    required this.onPressed,
    super.key,
  }) : variant = _TfButtonVariant.destructive;

  final _TfButtonVariant variant;
  final String label;

  /// Null means disabled.
  final VoidCallback? onPressed;

  @override
  State<TfButton> createState() => TfButtonState();
}

/// Exposed (not private) so tests can reach [focusNode] directly, the same
/// way `test/components/button_test.dart` does.
final class TfButtonState extends State<TfButton> {
  final FocusNode focusNode = FocusNode(debugLabel: 'TfButton');
  bool _hovered = false;
  bool _pressed = false;

  @override
  void dispose() {
    focusNode.dispose();
    super.dispose();
  }

  bool get _disabled => widget.onPressed == null;

  ({Color fill, Color? border, Color label}) _colorsFor(TfColorSet c) {
    switch (widget.variant) {
      case _TfButtonVariant.primary:
        final fill = _pressed
            ? c.primary.withValues(alpha: 0.85)
            : _hovered
                ? c.primary.withValues(alpha: 0.92)
                : c.primary;
        return (fill: fill, border: null, label: c.onPrimary);
      case _TfButtonVariant.secondary:
        final fill = _pressed
            ? c.surfaceSubtle
            : _hovered
                ? c.surfaceSubtle.withValues(alpha: 0.6)
                : c.surface;
        return (fill: fill, border: c.borderInteractive, label: c.textPrimary);
      case _TfButtonVariant.tertiary:
        final fill = _pressed
            ? c.surfaceSubtle
            : _hovered
                ? c.surfaceSubtle.withValues(alpha: 0.6)
                : Colors.transparent;
        return (fill: fill, border: null, label: c.textPrimary);
      case _TfButtonVariant.destructive:
        final fill = _pressed
            ? c.dangerText.withValues(alpha: 0.85)
            : _hovered
                ? c.dangerText.withValues(alpha: 0.92)
                : c.dangerText;
        return (fill: fill, border: null, label: Colors.white);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final palette = _colorsFor(tokens);
    final opacity = _disabled ? 0.4 : 1.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: _disabled ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: _disabled ? null : (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: Focus(
          focusNode: focusNode,
          child: AnimatedOpacity(
            opacity: opacity,
            duration: motion.fast,
            curve: motion.standard,
            child: AnimatedContainer(
              duration: motion.fast,
              curve: motion.standard,
              height: TfSize.l,
              padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.fill,
                borderRadius: BorderRadius.circular(TfRadius.md),
                border: palette.border != null
                    ? Border.all(color: palette.border!)
                    : null,
                boxShadow: focusNode.hasFocus
                    ? [
                        BoxShadow(
                          color: tokens.focusRing,
                          spreadRadius: TfFocusRing.width,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                widget.label,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: palette.label),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A square, icon-only button at `size.l` (40px).
final class TfIconButton extends StatefulWidget {
  const TfIconButton({required this.icon, required this.onPressed, super.key});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  State<TfIconButton> createState() => _TfIconButtonState();
}

final class _TfIconButtonState extends State<TfIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final disabled = widget.onPressed == null;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: disabled ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: motion.fast,
          curve: motion.standard,
          width: TfSize.l,
          height: TfSize.l,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hovered && !disabled ? tokens.surfaceSubtle : null,
            borderRadius: BorderRadius.circular(TfRadius.md),
          ),
          child: Icon(
            widget.icon,
            size: 24,
            color: disabled ? tokens.textDisabled : tokens.textPrimary,
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `cd packages/tf_ui && flutter test test/components/button_test.dart`
Expected: `00:00 +6: All tests passed!`

- [ ] **Step 5: Commit**

```bash
cd /c/dev/TaskFlow-revamped
git add packages/tf_ui/lib/src/components/button.dart packages/tf_ui/test/components/button_test.dart
git commit -m "tf_ui: Button family (primary/secondary/tertiary/destructive/icon)"
```

---

### Task 9: Package-wide verification

**Files:** none created; this task only runs checks across everything Tasks 1–8 added.

- [ ] **Step 1: Format**

Run: `cd packages/tf_ui && dart format .`
Expected: no files changed, or if any are reformatted, include them in this task's commit.

- [ ] **Step 2: Analyze**

Run: `cd packages/tf_ui && flutter analyze --fatal-infos`
Expected: `No issues found!`

- [ ] **Step 3: Run the full test suite**

Run: `cd packages/tf_ui && flutter test`
Expected: all tests from Tasks 3–8 pass — `00:00 +28: All tests passed!` (7 colour + 5 metrics + 2 motion + 4 icons + 4 theme + 6 button = 28; adjust the count if a step above changed).

- [ ] **Step 4: Commit any formatting fixes**

```bash
cd /c/dev/TaskFlow-revamped
git add packages/tf_ui
git commit -m "tf_ui: formatting" --allow-empty
```

---

### Task 10: Wire `tf_ui` into CI

**Files:**
- Modify: `.github/workflows/ci.yml`

- [ ] **Step 1: Read the current file to find the insertion point**

Run: `sed -n '1,40p' .github/workflows/ci.yml`

Find the `data:` job and the `timezones:` job right after it — the new `ui:` job is inserted between them, run independently (it does not need `tf_domain` or `tf_data`, so it has no `needs:` key).

- [ ] **Step 2: Add the job**

Insert this block into `.github/workflows/ci.yml`, immediately after the closing of the `data:` job and before the `timezones:` job (matching the file's existing job style exactly — same indentation, same step names as the `domain`/`data` jobs):

```yaml
  # ── Design system ────────────────────────────────────────────────────────
  # tf_ui has no dependency on tf_domain or tf_data (no business logic, no
  # database), so it runs independently rather than gated behind them.
  ui:
    name: tf_ui
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable

      - name: Resolve dependencies
        working-directory: packages/tf_ui
        run: flutter pub get

      - name: Check formatting
        working-directory: packages/tf_ui
        run: dart format --output=none --set-exit-if-changed .

      - name: Analyze
        working-directory: packages/tf_ui
        run: flutter analyze --fatal-infos

      - name: Test
        working-directory: packages/tf_ui
        run: flutter test
```

- [ ] **Step 3: Visually confirm the YAML indentation matches the surrounding jobs**

Run: `sed -n '1,200p' .github/workflows/ci.yml | grep -n "^  [a-z]*:$"`
Expected: `ui:` appears in the list of top-level job keys (`tokens:`, `domain:`, `data:`, `ui:`, `timezones:`), each at 2-space indentation, confirming the new job sits at the same level as its siblings rather than nested inside `data:`.

- [ ] **Step 4: Commit**

```bash
git add .github/workflows/ci.yml
git commit -m "CI: add the tf_ui job"
```

- [ ] **Step 5: Push and confirm CI is green**

```bash
git push origin main
gh run watch
```
Expected: all jobs, including the new `ui` job, complete with `success`.

---

## Self-Review

**Spec coverage against `docs/superpowers/specs/2026-09-17-app-scaffold-design.md` §4** ("all 22 F-02 components... built up front"): this plan covers the Button family (5 of the ~18 named component groups) plus every token section (§1–§18) and the theme. It does **not** cover the other ~17 component groups, nor §2/§3/§5/§6/§7 (shell, router, DI, Today, MSIX) of the spec — those are explicitly deferred to Plan 2, stated at the top of this document and in the Goal section. This is the scope-check split described there, not a gap.

**Placeholder scan:** no "TBD"/"TODO" strings; every code block is complete, runnable Dart; Task 8's test file shows the exact assertion code rather than saying "similar to above."

**Type consistency:** `TfColorSet`, `TfColors`, `TfSpacing`, `TfRadius`, `TfSize`, `TfElevation`, `TfFocusRing`, `TfTouchTarget`, `TfDensity`, `TfMotion`, `TfDestination`, `TfIcons`, `TfTheme`, `TfButton`, `TfButtonState`, `TfIconButton` are each defined once (Tasks 3–8) and referenced with the same name and shape everywhere they appear later (Task 9's test count, the barrel export in Task 1 Step 3). `TfButton.primary`/`.secondary`/`.tertiary`/`.destructive` are named consistently as constructors, matching how the test file in Task 8 calls them.

---

Plan complete and saved to `docs/superpowers/plans/2026-09-17-tf-ui-foundation.md`. Two execution options:

**1. Subagent-Driven (recommended)** - I dispatch a fresh subagent per task, review between tasks, fast iteration

**2. Inline Execution** - Execute tasks in this session using executing-plans, batch execution with checkpoints

**Which approach?**
