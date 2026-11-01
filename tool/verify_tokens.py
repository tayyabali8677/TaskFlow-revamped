#!/usr/bin/env python3
"""
Verify every colour token in docs/design/TOKENS.md meets its contrast requirement.

Run:  python3 tool/verify_tokens.py
Exit: 0 if every token passes, 1 if any fails.

The token table below must be kept in step with TOKENS.md. If you change a
colour there, change it here and re-run. A token that is not in this file is
a token nobody has checked.

Requirements applied (WCAG 2.2):
  1.4.3  Text                     4.5:1   (3:1 for >=24px or >=19px bold)
  1.4.11 Non-text UI + states     3:1
  1.4.3  Disabled controls        exempt, but we still want it visible
         Purely decorative parts  exempt (dividers that carry no meaning)
"""

import sys

# ── colour maths ──────────────────────────────────────────────────────────

def _lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def luminance(hex_colour):
    h = hex_colour.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return 0.2126 * _lin(r) + 0.7152 * _lin(g) + 0.0722 * _lin(b)


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


# ── backgrounds ───────────────────────────────────────────────────────────
# Light text is checked against the CANVAS, not the white surface. The canvas
# is the darker of the two, so it is the harder test. Passing there passes
# everywhere.

LIGHT_CANVAS = "#FAF8F3"
LIGHT_SURFACE = "#FFFFFF"
DARK_CANVAS = "#0B1220"
DARK_SURFACE = "#111B2E"

TEXT = 4.5      # 1.4.3
UI = 3.0        # 1.4.11
EXEMPT = 0.0    # decorative or disabled: recorded, never enforced

# ── the tokens ────────────────────────────────────────────────────────────
# (name, value, background, minimum, note)

CHECKS = [
    # ---- light: text ----
    ("text.primary",        "#0F2747", LIGHT_CANVAS, TEXT,   ""),
    ("text.secondary",      "#4A5B72", LIGHT_CANVAS, TEXT,   ""),
    ("text.muted",          "#617083", LIGHT_CANVAS, TEXT,   "timestamps, counts, metadata"),
    ("text.disabled",       "#84909D", LIGHT_CANVAS, EXEMPT, "1.4.3 exempts disabled controls"),

    # ---- light: accent, text vs fill ----
    ("copper.text",         "#A0642C", LIGHT_CANVAS, TEXT,   ""),
    ("copper.fill",         "#B87333", LIGHT_CANVAS, UI,     "bars, dots, icons, borders"),
    ("success.text",        "#12843C", LIGHT_CANVAS, TEXT,   ""),
    ("success.fill",        "#16A34A", LIGHT_CANVAS, UI,     ""),
    ("warning.text",        "#9D6507", LIGHT_CANVAS, TEXT,   ""),
    ("warning.fill",        "#C68009", LIGHT_CANVAS, UI,     ""),
    ("danger.text",         "#DC2626", LIGHT_CANVAS, TEXT,   ""),
    ("danger.fill",         "#DC2626", LIGHT_CANVAS, UI,     ""),
    ("info.text",           "#2563EB", LIGHT_CANVAS, TEXT,   ""),
    ("info.fill",           "#2563EB", LIGHT_CANVAS, UI,     ""),

    # ---- light: structure ----
    ("border.divider",      "#E6E1D8", LIGHT_CANVAS, EXEMPT, "decorative only, carries no state"),
    ("border.interactive",  "#84909D", LIGHT_CANVAS, UI,     "input and control outlines"),
    ("border.strong",       "#617083", LIGHT_CANVAS, UI,     ""),
    ("focus.ring",          "#3B82F6", LIGHT_CANVAS, UI,     ""),

    # ---- light: status (the six real statuses) ----
    ("status.completed",    "#16A34A", LIGHT_CANVAS, UI,     ""),
    ("status.inProgress",   "#2563EB", LIGHT_CANVAS, UI,     ""),
    ("status.pending",      "#C68009", LIGHT_CANVAS, UI,     ""),
    ("status.notStarted",   "#84909D", LIGHT_CANVAS, UI,     ""),
    ("status.onHold",       "#7A5AA8", LIGHT_CANVAS, UI,     ""),
    ("status.cancelled",    "#DC2626", LIGHT_CANVAS, UI,     ""),

    # ---- light: priority (5 levels, each also needs a distinct glyph) ----
    ("priority.veryHigh",   "#B3261E", LIGHT_CANVAS, TEXT,   ""),
    ("priority.high",       "#A85410", LIGHT_CANVAS, TEXT,   ""),
    ("priority.medium",     "#6B5E16", LIGHT_CANVAS, TEXT,   ""),
    ("priority.low",        "#2F5E7A", LIGHT_CANVAS, TEXT,   ""),
    ("priority.veryLow",    "#617083", LIGHT_CANVAS, TEXT,   ""),

    # ---- dark: text ----
    ("dark.text.primary",   "#E8EDF7", DARK_SURFACE, TEXT,   ""),
    ("dark.text.secondary", "#B2B8C5", DARK_SURFACE, TEXT,   ""),
    ("dark.text.muted",     "#9DA4B1", DARK_SURFACE, TEXT,   ""),
    ("dark.text.disabled",  "#727988", DARK_SURFACE, EXEMPT, ""),

    # ---- dark: accent ----
    ("dark.copper",         "#D28B57", DARK_SURFACE, TEXT,   ""),
    ("dark.success",        "#22C55E", DARK_SURFACE, TEXT,   ""),
    ("dark.warning",        "#FBBF24", DARK_SURFACE, TEXT,   ""),
    ("dark.danger",         "#EF4444", DARK_SURFACE, TEXT,   ""),
    ("dark.info",           "#3B82F6", DARK_SURFACE, TEXT,   ""),

    # ---- dark: structure ----
    ("dark.border.divider",     "#2B3446", DARK_SURFACE, EXEMPT, "decorative only"),
    ("dark.border.interactive", "#727988", DARK_SURFACE, UI,     ""),
    ("dark.focus.ring",         "#60A5FA", DARK_SURFACE, UI,     ""),

    # ---- labels sitting ON a filled control ----
    # A filled button's own label is text and needs 4.5:1 against the fill it
    # sits on, which is a different test from the fill against the canvas.
    # The bright fills fail this: white on copper #B87333 is only 3.79:1.
    # So a white-label button uses the family's TEXT value as its fill.
    ("white on navy",           "#FFFFFF", "#0F2747", TEXT, "primary button"),
    ("white on copper.text",    "#FFFFFF", "#A0642C", TEXT, "copper button fill"),
    ("white on success.text",   "#FFFFFF", "#12843C", TEXT, ""),
    ("white on warning.text",   "#FFFFFF", "#9D6507", TEXT, ""),
    ("white on danger",         "#FFFFFF", "#DC2626", TEXT, "destructive button"),
    ("white on info",           "#FFFFFF", "#2563EB", TEXT, ""),
    ("white on copper.fill",    "#FFFFFF", "#B87333", UI,   "icon only, never a label"),
    ("white on tooltip",        "#FFFFFF", "#0F2747", TEXT, ""),
    ("onCopper dark icon",      "#0B1220", "#D28B57", UI,   "icon on dark copper.fill (TfColorSet.onCopper)"),

    # ---- desktop sidebar: fixed navy in both themes (TOKENS section 19) ----
    ("sidebar.text",            "#E8EDF7", "#0F2747", TEXT, "idle label and icon"),
    ("sidebar.textActive",      "#E0B08A", "#0F2747", TEXT, "active label and icon"),
    ("sidebar.textActive pill", "#E0B08A", "#1B3A63", TEXT, "active on its pill"),
    ("sidebar.text on pill",    "#E8EDF7", "#1B3A63", TEXT, "pressed row"),
    ("sidebar.text on hover",   "#E8EDF7", "#16314F", TEXT, "hovered row"),
    ("sidebar.wordmark",        "#FFFFFF", "#0F2747", TEXT, ""),
    ("sidebar.focusRing",       "#60A5FA", "#0F2747", UI,   ""),
    ("sidebar.textDisabled",    "#8798B0", "#0F2747", EXEMPT, "kept visible anyway, 5.1:1"),
    ("sidebar.divider",         "#2B4468", "#0F2747", EXEMPT, "decorative only"),

    # ---- destructive button states and dark priority glyphs (tf_ui) ----
    ("dark label on danger",    "#0B1220", "#EF4444", TEXT, "dark destructive button (onDanger)"),
    ("light destructive hover label", "#FFFFFF", "#CC2629", TEXT, "light button label on hover fill"),
    ("light destructive pressed label", "#FFFFFF", "#BB262B", TEXT, "light button label on pressed fill"),
    ("dark destructive hover label", "#0B1220", "#EE5252", TEXT, "dark button label on hover fill"),
    ("dark destructive pressed label", "#0B1220", "#EE5F61", TEXT, "dark button label on pressed fill"),
    ("dark priority veryHigh", "#F0746C", DARK_SURFACE, UI, "glyph; TfPriorityLevel.darkColor"),
    ("dark priority high", "#E39052", DARK_SURFACE, UI, "glyph; TfPriorityLevel.darkColor"),
    ("dark priority medium", "#CDB84C", DARK_SURFACE, UI, "glyph; TfPriorityLevel.darkColor"),
    ("dark priority low", "#6AA6C8", DARK_SURFACE, UI, "glyph; TfPriorityLevel.darkColor"),
    ("dark priority veryLow", "#617083", DARK_SURFACE, UI, "glyph; TfPriorityLevel.darkColor"),
]


def main():
    failures = []
    print(f"{'token':26} {'value':9} {'on':9} {'ratio':>7}  {'need':>6}  result")
    print("-" * 78)

    for name, value, bg, need, note in CHECKS:
        ratio = contrast(value, bg)
        if need == EXEMPT:
            result = "exempt"
        elif ratio >= need:
            result = "pass"
        else:
            result = "FAIL"
            failures.append((name, value, bg, ratio, need))
        need_str = "-" if need == EXEMPT else f"{need:.1f}"
        print(f"{name:26} {value:9} {bg:9} {ratio:6.2f}:1  {need_str:>6}  {result}"
              + (f"   ({note})" if note else ""))

    print("-" * 78)
    if failures:
        print(f"\n{len(failures)} token(s) FAILED:\n")
        for name, value, bg, ratio, need in failures:
            print(f"  {name} = {value} on {bg}: {ratio:.2f}:1, needs {need:.1f}:1")
        print("\nDarken the foreground or lighten the background until it passes.")
        return 1

    print(f"\nAll {len(CHECKS)} tokens pass.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
