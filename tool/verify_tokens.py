#!/usr/bin/env python3
"""
Verify the colour tokens meet their contrast requirements, in light AND dark.

Run:  python3 tool/verify_tokens.py
Exit: 0 if every pair passes, 1 if any fails.

The values are READ from packages/tf_ui/lib/src/tokens/colors.dart (the
`TfColorSet.light` / `.dark`, `TfSidebarSet.light` / `.dark`, `TfStatusTone`
and `TfPriorityLevel` blocks), so this script tests what the app ships and
cannot drift from it. docs/design/TOKENS.md must still be kept in step by
hand; packages/tf_ui/test/tokens/colors_test.dart pins the values.

Every foreground/background pair the app really draws is listed below, per
theme. Requirements (WCAG 2.2):
  1.4.3  Text                     4.5:1   (3:1 for >=24px or >=19px bold)
  1.4.11 Non-text UI + states     3:1
  1.4.3  Disabled controls        exempt, recorded
         Purely decorative parts  exempt (dividers that carry no meaning),
                                  but separation targets below still apply
"""

import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
COLORS_DART = os.path.join(HERE, "..", "packages", "tf_ui", "lib", "src", "tokens", "colors.dart")

# ── colour maths ──────────────────────────────────────────────────────────


def _lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _rgb(hex_colour):
    h = hex_colour.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def luminance(hex_colour):
    r, g, b = _rgb(hex_colour)
    return 0.2126 * _lin(r) + 0.7152 * _lin(g) + 0.0722 * _lin(b)


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def mix(fg, bg, alpha):
    """fg at `alpha` opacity over opaque bg."""
    f, b = _rgb(fg), _rgb(bg)
    return "#%02X%02X%02X" % tuple(round(f[i] * alpha + b[i] * (1 - alpha)) for i in range(3))


def lerp(a, b, t):
    """Flutter's Color.lerp(a, b, t) for opaque colours."""
    return mix(b, a, t)


# ── read the tokens from colors.dart ──────────────────────────────────────

_SRC = open(COLORS_DART, encoding="utf-8").read()
_COLOR = re.compile(r"Color\(0x([0-9A-Fa-f]{8})\)")


def _hex(argb):
    assert argb[:2].upper() == "FF", "tokens checked here must be opaque: " + argb
    return "#" + argb[2:].upper()


def _block(start_marker):
    i = _SRC.index(start_marker)
    j = _SRC.index("\n  );", i)
    return _SRC[i:j]


def _fields(block):
    out = {}
    for m in re.finditer(r"^\s+(\w+): Color\(0x([0-9A-Fa-f]{8})\),", block, re.M):
        out[m.group(1)] = _hex(m.group(2))
    chart = re.search(r"chart: \[(.*?)\]", block, re.S)
    if chart:
        out["chart"] = [_hex(x) for x in _COLOR.findall(chart.group(1))]
    return out


def _enum_pairs(name):
    i = _SRC.index("enum %s {" % name)
    j = _SRC.index(";", i)
    rows = {}
    for m in re.finditer(r"(\w+)\(Color\(0x(\w{8})\), Color\(0x(\w{8})\)\)", _SRC[i:j]):
        rows[m.group(1)] = (_hex(m.group(2)), _hex(m.group(3)))
    return rows


LIGHT = _fields(_block("static const TfColorSet light"))
DARK = _fields(_block("static const TfColorSet dark"))
SIDE_L = _fields(_block("static const TfSidebarSet light"))
SIDE_D = _fields(_block("static const TfSidebarSet dark"))
STATUS = _enum_pairs("TfStatusTone")
PRIORITY = _enum_pairs("TfPriorityLevel")

TOOLTIP = _hex(re.search(r"static const Color tooltip = Color\(0x(\w{8})\)", _SRC).group(1))
ON_TOOLTIP = _hex(re.search(r"static const Color onTooltip = Color\(0x(\w{8})\)", _SRC).group(1))

TEXT = 4.5      # 1.4.3
UI = 3.0        # 1.4.11
EXEMPT = 0.0    # decorative or disabled: recorded, never enforced

CHECKS = []  # (name, fg, bg, minimum, note)


def add(name, fg, bg, need, note=""):
    CHECKS.append((name, fg, bg, need, note))


def theme_checks(tag, t, side, dark):
    """Every pair one theme draws. `t` is the TfColorSet map."""
    p = lambda s: "%s %s" % (tag, s)

    canvas, surface, subtle, raised = t["background"], t["surface"], t["surfaceSubtle"], t["surfaceRaised"]
    selected, accent_subtle = t["selected"], t["copperSubtle"]
    backgrounds = [
        ("canvas", canvas), ("surface", surface), ("raised", raised),
        ("subtle", subtle), ("selected row", selected),
    ]

    # ---- text roles on every neutral background ----
    for role, key in (("text.primary", "textPrimary"), ("text.secondary", "textSecondary"),
                      ("text.muted", "textMuted")):
        for bgname, bg in backgrounds:
            add(p("%s on %s" % (role, bgname)), t[key], bg, TEXT)
        add(p("%s on accent.subtle" % role), t[key], accent_subtle, TEXT, "chip, tinted tile")
    add(p("text.disabled on canvas"), t["textDisabled"], canvas, EXEMPT, "1.4.3 exempts disabled controls")

    # ---- the accent: words, marks, and labels on a filled control ----
    for bgname, bg in backgrounds + [("accent.subtle", accent_subtle)]:
        add(p("accent.text on %s" % bgname), t["copperText"], bg, TEXT, "due-today label, links, empty-state icon")
    add(p("primary (checkbox, tab underline) on canvas"), t["primary"], canvas, UI)
    add(p("primary on surface"), t["primary"], surface, UI)
    add(p("accent.fill on canvas"), t["copperFill"], canvas, UI, "bars, dots, icons")
    add(p("accent.fill on surface"), t["copperFill"], surface, UI)
    add(p("accent.fill on subtle (progress track)"), t["copperFill"], subtle, UI, "TfProgressBar")
    add(p("onPrimary on primary"), t["onPrimary"], t["primary"], TEXT, "primary button label")
    add(p("onPrimary on primary hover"), t["onPrimary"], t["primaryHover"], TEXT, "label on hover fill")
    add(p("onPrimary on primary pressed"), t["onPrimary"], t["primaryPressed"], TEXT, "label on pressed fill")
    add(p("onCopper icon on accent.fill"), t["onCopper"], t["copperFill"], UI, "FAB glyph, icon only")
    # Selected chip: primary at 12% over the surface, label text.primary.
    chip = mix(t["primary"], surface, 0.12)
    add(p("text.primary on selected chip"), t["textPrimary"], chip, TEXT, "primary 12% over surface")
    for tint, a in (("data-table/month-grid tint", 0.10),):
        add(p("text.primary on primary %d%% tint" % round(a * 100)), t["textPrimary"],
            mix(t["primary"], surface, a), TEXT, tint)

    # ---- semantic families ----
    for fam in ("success", "warning", "danger", "info"):
        text, fill, soft = t[fam + "Text"], t[fam + "Fill"], t[fam + "Soft"]
        add(p("%s.text on canvas" % fam), text, canvas, TEXT)
        add(p("%s.text on surface" % fam), text, surface, TEXT)
        add(p("%s.text on %s.soft" % (fam, fam)), text, soft, TEXT, "semantic text on its soft background")
        add(p("%s.fill on canvas" % fam), fill, canvas, UI)
        add(p("%s.fill on surface" % fam), fill, surface, UI)
        add(p("%s.text icon on %s.soft" % (fam, fam)), text, soft, UI, "banner and error card icon")
        add(p("text.primary on %s.soft" % fam), t["textPrimary"], soft, TEXT, "banner text")
        add(p("text.secondary on %s.soft" % fam), t["textSecondary"], soft, TEXT, "error card message")
        add(p("text.muted on %s.soft" % fam), t["textMuted"], soft, TEXT, "banner meta")
    add(p("onDanger on danger.text"), t["onDanger"], t["dangerText"], TEXT, "destructive button")
    add(p("onDanger on danger hover"), t["onDanger"], lerp(t["dangerText"], t["textPrimary"], 0.08), TEXT,
        "TfButton.destructive hover")
    add(p("onDanger on danger pressed"), t["onDanger"], lerp(t["dangerText"], t["textPrimary"], 0.16), TEXT,
        "TfButton.destructive pressed")

    # ---- structure ----
    for bgname, bg in (("canvas", canvas), ("surface", surface), ("raised", raised)):
        add(p("border.interactive on %s" % bgname), t["borderInteractive"], bg, UI, "input and control outlines")
    add(p("border.strong on canvas"), t["borderStrong"], canvas, UI)
    add(p("border.strong on surface"), t["borderStrong"], surface, UI)
    for bgname, bg in (("canvas", canvas), ("surface", surface), ("subtle", subtle), ("selected row", selected)):
        add(p("focus.ring on %s" % bgname), t["focusRing"], bg, UI)
    add(p("border.divider on canvas"), t["borderDivider"], canvas, EXEMPT, "decorative only, carries no state")
    # Separation targets (not WCAG: a card must read as a card).
    if dark:
        add(p("separation: canvas to surface"), surface, canvas, 1.15, "audit finding 6/7: was 1.09")
        add(p("separation: surface to raised"), raised, surface, 1.10)
        add(p("separation: divider on surface"), t["borderDivider"], surface, 1.4, "hairline replaces shadow")
    else:
        add(p("separation: divider on surface"), t["borderDivider"], surface, 1.2, "hairline")
    add(p("skeleton block on canvas"), subtle, canvas, EXEMPT, "placeholder, carries no meaning")

    # ---- status (dot or glyph) and priority (glyph and text) ----
    idx = 1 if dark else 0
    for name, pair in STATUS.items():
        add(p("status.%s on canvas" % name), pair[idx], canvas, UI)
        add(p("status.%s on surface" % name), pair[idx], surface, UI)
    for name, pair in PRIORITY.items():
        add(p("priority.%s on canvas" % name), pair[idx], canvas, TEXT, "glyph and label")
        add(p("priority.%s on surface" % name), pair[idx], surface, TEXT)
        add(p("priority.%s on selected row" % name), pair[idx], selected, TEXT)

    # ---- chart marks: lead accent plus neutral steps ----
    for i, col in enumerate(t["chart"]):
        add(p("chart %s on surface" % ("lead" if i == 0 else "step %d" % i)), col, surface, UI)
        add(p("chart %s on raised" % ("lead" if i == 0 else "step %d" % i)), col, raised, UI)

    # ---- sidebar ----
    sb = side["background"]
    add(p("sidebar.text on sidebar"), side["text"], sb, TEXT, "idle label and icon")
    add(p("sidebar.textActive on sidebar"), side["textActive"], sb, TEXT)
    add(p("sidebar.textActive on active pill"), side["textActive"], side["pillActive"], TEXT)
    add(p("sidebar.text on active pill"), side["text"], side["pillActive"], TEXT, "pressed row")
    add(p("sidebar.text on hover"), side["text"], side["pillHover"], TEXT, "hovered row")
    add(p("sidebar.textMuted on sidebar"), side["textMuted"], sb, TEXT, "counts on the rail")
    add(p("sidebar.textMuted on active pill"), side["textMuted"], side["pillActive"], TEXT)
    add(p("sidebar.textMuted on hover"), side["textMuted"], side["pillHover"], TEXT)
    add(p("sidebar.wordmark on sidebar"), side["wordmark"], sb, TEXT)
    add(p("sidebar.focusRing on sidebar"), side["focusRing"], sb, UI)
    add(p("sidebar.focusRing on active pill"), side["focusRing"], side["pillActive"], UI)
    add(p("sidebar.textDisabled on sidebar"), side["textDisabled"], sb, EXEMPT, "kept visible anyway")
    add(p("sidebar.divider on sidebar"), side["divider"], sb, EXEMPT, "decorative only")
    if dark:
        # Depth must not invert: the rail is darker than the page.
        add(p("sidebar darker than canvas"), canvas, sb, 1.02, "luminance ratio canvas:sidebar")


theme_checks("light", LIGHT, SIDE_L, dark=False)
theme_checks("dark", DARK, SIDE_D, dark=True)

# ---- tooltip (same in both themes) ----
add("tooltip text on tooltip", ON_TOOLTIP, TOOLTIP, TEXT)
add("tooltip hint (white 70%) on tooltip", mix(ON_TOOLTIP, TOOLTIP, 0.7), TOOLTIP, TEXT, "shortcut hint")


def main():
    failures = []
    width = max(len(c[0]) for c in CHECKS) + 2
    print(f"{'pair':{width}} {'fg':9} {'bg':9} {'ratio':>7}  {'need':>5}  result")
    print("-" * (width + 46))

    for name, fg, bg, need, note in CHECKS:
        ratio = contrast(fg, bg)
        if need == EXEMPT:
            result = "exempt"
        elif ratio >= need:
            result = "pass"
        else:
            result = "FAIL"
            failures.append((name, fg, bg, ratio, need))
        need_str = "-" if need == EXEMPT else f"{need:.2f}".rstrip("0").rstrip(".")
        print(f"{name:{width}} {fg:9} {bg:9} {ratio:6.2f}:1  {need_str:>5}  {result}"
              + (f"   ({note})" if note else ""))

    print("-" * (width + 46))
    if failures:
        print(f"\n{len(failures)} pair(s) FAILED:\n")
        for name, fg, bg, ratio, need in failures:
            print(f"  {name}: {fg} on {bg} = {ratio:.2f}:1, needs {need:g}:1")
        print("\nDarken the foreground or lighten the background until it passes.")
        return 1

    enforced = sum(1 for c in CHECKS if c[3] != EXEMPT)
    print(f"\nAll {len(CHECKS)} pairs pass ({enforced} enforced, {len(CHECKS) - enforced} exempt).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
