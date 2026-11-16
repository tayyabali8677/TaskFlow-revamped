#!/usr/bin/env python3
"""
Verify every theme's colour tokens meet their contrast requirements, in light
AND dark, and that docs/design/TOKENS.md lists every value the code ships.

Run:  python3 tool/verify_tokens.py                 every palette + the doc check
      python3 tool/verify_tokens.py --palettes DIR  palettes from DIR only, no doc
                                                    check (the failing fixture
                                                    test uses this)
      python3 tool/verify_tokens.py --tables ID     print TOKENS.md tables for one
                                                    palette (to refresh section 21)
Exit: 0 if every pair passes and the doc matches, 1 otherwise.

The values are READ from the palette files, one per theme, in
packages/tf_ui/lib/src/tokens/palettes/*.dart (the `TfColorSet`, nested
`TfStatusColors` / `TfPriorityColors` / `chart`, and `TfSidebarSet` consts),
so this script tests what the app ships and cannot drift from it.
packages/tf_ui/test/tokens/palette_contrast_test.dart runs the same pairs in
Dart.

Every foreground/background pair the app really draws is listed below, per
theme. Requirements (WCAG 2.2):
  1.4.3  Text                     4.5:1   (3:1 for >=24px or >=19px bold)
  1.4.11 Non-text UI + states     3:1
  1.4.3  Disabled controls        exempt, recorded
         Purely decorative parts  exempt (dividers that carry no meaning),
                                  but separation targets below still apply
"""

import glob
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
PALETTE_DIR = os.path.join(ROOT, "packages", "tf_ui", "lib", "src", "tokens", "palettes")
TOKENS_MD = os.path.join(ROOT, "docs", "design", "TOKENS.md")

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


# ── read the palettes ─────────────────────────────────────────────────────

_COLOR = re.compile(r"Color\(0x([0-9A-Fa-f]{8})\)")
# Translucent by design (a veil); never a contrast pair.
_TRANSLUCENT = {"scrim"}


def _hex(argb, field):
    if field not in _TRANSLUCENT:
        assert argb[:2].upper() == "FF", "tokens checked here must be opaque: %s %s" % (field, argb)
        return "#" + argb[2:].upper()
    return "#" + argb.upper()


def _balanced(src, open_at):
    """Index just past the bracket that closes the one at `open_at`."""
    pairs = {"(": ")", "[": "]"}
    stack = []
    for k in range(open_at, len(src)):
        ch = src[k]
        if ch in pairs:
            stack.append(pairs[ch])
        elif stack and ch == stack[-1]:
            stack.pop()
            if not stack:
                return k + 1
    raise ValueError("unbalanced brackets")


def _consts(src, type_name):
    """{name: body} for every `const <type_name> name = <type_name>(...)`."""
    out = {}
    for m in re.finditer(r"const %s (\w+) = %s\(" % (type_name, type_name), src):
        start = m.end() - 1
        out[m.group(1)] = src[start:_balanced(src, start)]
    return out


def _cut(body, field):
    """(inner text of `field: X(...)` or `field: [...]`, body without it)."""
    m = re.search(r"\b%s: (\w*)([\(\[])" % field, body)
    if not m:
        return None, body
    start = m.end() - 1
    end = _balanced(body, start)
    return body[start + 1:end - 1], body[:m.start()] + body[end:]


def _colour_fields(body):
    return {m.group(1): _hex(m.group(2), m.group(1))
            for m in re.finditer(r"\b(\w+): Color\(0x([0-9A-Fa-f]{8})\)", body)}


def _parse_set(body, sidebars):
    t = {}
    status, body = _cut(body, "status")
    priority, body = _cut(body, "priority")
    chart, body = _cut(body, "chart")
    t.update(_colour_fields(body))
    t["status"] = _colour_fields(status)
    t["priority"] = _colour_fields(priority)
    t["chart"] = [_hex(x, "chart") for x in _COLOR.findall(chart)]
    side = re.search(r"\bsidebar: (\w+)", body).group(1)
    t["sidebar"] = sidebars[side]
    t["dark"] = "Brightness.dark" in body
    return t


def load_palettes(directory):
    """[{id, name, file, light, dark, hexes}] in file order."""
    files = sorted(glob.glob(os.path.join(directory, "*.dart")) + glob.glob(os.path.join(directory, "*.dart.txt")))
    sources = {f: open(f, encoding="utf-8").read() for f in files}
    sidebars = {}
    for src in sources.values():
        for name, body in _consts(src, "TfSidebarSet").items():
            sidebars[name] = _colour_fields(body)
    palettes = []
    for f, src in sources.items():
        sets = {name: _parse_set(body, sidebars) for name, body in _consts(src, "TfColorSet").items()}
        for _, body in _consts(src, "TfPalette").items():
            pid = re.search(r"\bid: '([^']+)'", body).group(1)
            name = re.search(r"\bname: '([^']+)'", body).group(1)
            light = sets[re.search(r"\blight: (\w+)", body).group(1)]
            dark = sets[re.search(r"\bdark: (\w+)", body).group(1)]
            hexes = {"#" + a[2:].upper() for a in _COLOR.findall(src) if a[:2].upper() == "FF"}
            palettes.append({"id": pid, "name": name, "file": f, "light": light, "dark": dark, "hexes": hexes})
    return palettes


TEXT = 4.5      # 1.4.3
UI = 3.0        # 1.4.11
EXEMPT = 0.0    # decorative or disabled: recorded, never enforced


def theme_checks(t):
    """Every pair one theme draws: [(name, fg, bg, need, note)]."""
    checks = []
    add = lambda name, fg, bg, need, note="": checks.append((name, fg, bg, need, note))
    dark = t["dark"]
    side = t["sidebar"]

    canvas, surface, subtle, raised = t["background"], t["surface"], t["surfaceSubtle"], t["surfaceRaised"]
    selected, accent_subtle = t["selected"], t["accentSubtle"]
    backgrounds = [
        ("canvas", canvas), ("surface", surface), ("raised", raised),
        ("subtle", subtle), ("selected row", selected),
    ]

    # ---- text roles on every neutral background ----
    for role, key in (("text.primary", "textPrimary"), ("text.secondary", "textSecondary"),
                      ("text.muted", "textMuted")):
        for bgname, bg in backgrounds:
            add("%s on %s" % (role, bgname), t[key], bg, TEXT)
        add("%s on accent.subtle" % role, t[key], accent_subtle, TEXT, "chip, tinted tile")
    add("text.disabled on canvas", t["textDisabled"], canvas, EXEMPT, "1.4.3 exempts disabled controls")

    # ---- the accent: words, marks, and labels on a filled control ----
    for bgname, bg in backgrounds + [("accent.subtle", accent_subtle)]:
        add("accent.text on %s" % bgname, t["accentText"], bg, TEXT, "links, active labels, empty-state icon")
    add("primary (checkbox, tab underline) on canvas", t["primary"], canvas, UI)
    add("primary on surface", t["primary"], surface, UI)
    add("accent.fill on canvas", t["accentFill"], canvas, UI, "bars, dots, icons")
    add("accent.fill on surface", t["accentFill"], surface, UI)
    add("accent.fill on subtle (progress track)", t["accentFill"], subtle, UI, "TfProgressBar")
    add("onPrimary on primary", t["onPrimary"], t["primary"], TEXT, "primary button label")
    add("onPrimary on primary hover", t["onPrimary"], t["primaryHover"], TEXT, "label on hover fill")
    add("onPrimary on primary pressed", t["onPrimary"], t["primaryPressed"], TEXT, "label on pressed fill")
    add("onAccent icon on accent.fill", t["onAccent"], t["accentFill"], UI, "FAB glyph, icon only")
    # Selected chip: primary at 12% over the surface, label text.primary.
    chip = mix(t["primary"], surface, 0.12)
    add("text.primary on selected chip", t["textPrimary"], chip, TEXT, "primary 12% over surface")
    add("text.primary on primary 10% tint", t["textPrimary"], mix(t["primary"], surface, 0.10), TEXT,
        "data-table/month-grid tint")

    # ---- the signal: today label, now line, in progress ----
    for bgname, bg in (("canvas", canvas), ("surface", surface), ("selected row", selected),
                       ("signal.soft", t["signalSoft"])):
        add("signal.text on %s" % bgname, t["signalText"], bg, TEXT, "due-today label")
    add("signal.fill on canvas", t["signalFill"], canvas, UI, "now line")
    add("signal.fill on surface", t["signalFill"], surface, UI)
    add("onSignal on signal.fill", t["onSignal"], t["signalFill"], TEXT, "label on the bright moment")

    # ---- semantic families ----
    for fam in ("success", "warning", "danger", "info"):
        text, fill, soft = t[fam + "Text"], t[fam + "Fill"], t[fam + "Soft"]
        add("%s.text on canvas" % fam, text, canvas, TEXT)
        add("%s.text on surface" % fam, text, surface, TEXT)
        add("%s.text on %s.soft" % (fam, fam), text, soft, TEXT, "semantic text on its soft background")
        add("%s.fill on canvas" % fam, fill, canvas, UI)
        add("%s.fill on surface" % fam, fill, surface, UI)
        add("%s.text icon on %s.soft" % (fam, fam), text, soft, UI, "banner and error card icon")
        add("text.primary on %s.soft" % fam, t["textPrimary"], soft, TEXT, "banner text")
        add("text.secondary on %s.soft" % fam, t["textSecondary"], soft, TEXT, "error card message")
        add("text.muted on %s.soft" % fam, t["textMuted"], soft, TEXT, "banner meta")
    add("onDanger on danger.text", t["onDanger"], t["dangerText"], TEXT, "destructive button")
    add("onDanger on danger hover", t["onDanger"], lerp(t["dangerText"], t["textPrimary"], 0.08), TEXT,
        "TfButton.destructive hover")
    add("onDanger on danger pressed", t["onDanger"], lerp(t["dangerText"], t["textPrimary"], 0.16), TEXT,
        "TfButton.destructive pressed")

    # ---- structure ----
    for bgname, bg in (("canvas", canvas), ("surface", surface), ("raised", raised)):
        add("border.interactive on %s" % bgname, t["borderInteractive"], bg, UI, "input and control outlines")
    add("border.strong on canvas", t["borderStrong"], canvas, UI)
    add("border.strong on surface", t["borderStrong"], surface, UI)
    for bgname, bg in (("canvas", canvas), ("surface", surface), ("subtle", subtle), ("selected row", selected)):
        add("focus.ring on %s" % bgname, t["focusRing"], bg, UI)
    add("border.divider on canvas", t["borderDivider"], canvas, EXEMPT, "decorative only, carries no state")
    # Separation targets (not WCAG: a card must read as a card).
    if dark:
        add("separation: canvas to surface", surface, canvas, 1.15, "audit finding 6/7: was 1.09")
        add("separation: surface to raised", raised, surface, 1.10)
        add("separation: divider on surface", t["borderDivider"], surface, 1.4, "hairline replaces shadow")
    else:
        add("separation: divider on surface", t["borderDivider"], surface, 1.2, "hairline")
    add("skeleton block on canvas", subtle, canvas, EXEMPT, "placeholder, carries no meaning")

    # ---- status (dot or glyph) and priority (glyph and text) ----
    for name, col in t["status"].items():
        add("status.%s on canvas" % name, col, canvas, UI)
        add("status.%s on surface" % name, col, surface, UI)
    for name, col in t["priority"].items():
        add("priority.%s on canvas" % name, col, canvas, TEXT, "glyph and label")
        add("priority.%s on surface" % name, col, surface, TEXT)
        add("priority.%s on selected row" % name, col, selected, TEXT)

    # ---- chart marks: lead accent plus neutral steps ----
    for i, col in enumerate(t["chart"]):
        label = "lead" if i == 0 else "step %d" % i
        add("chart %s on surface" % label, col, surface, UI)
        add("chart %s on raised" % label, col, raised, UI)

    # ---- sidebar ----
    sb = side["background"]
    add("sidebar.text on sidebar", side["text"], sb, TEXT, "idle label and icon")
    add("sidebar.textActive on sidebar", side["textActive"], sb, TEXT)
    add("sidebar.textActive on active pill", side["textActive"], side["pillActive"], TEXT)
    add("sidebar.text on active pill", side["text"], side["pillActive"], TEXT, "pressed row")
    add("sidebar.text on hover", side["text"], side["pillHover"], TEXT, "hovered row")
    add("sidebar.textMuted on sidebar", side["textMuted"], sb, TEXT, "counts on the rail")
    add("sidebar.textMuted on active pill", side["textMuted"], side["pillActive"], TEXT)
    add("sidebar.textMuted on hover", side["textMuted"], side["pillHover"], TEXT)
    add("sidebar.wordmark on sidebar", side["wordmark"], sb, TEXT)
    add("sidebar.focusRing on sidebar", side["focusRing"], sb, UI)
    add("sidebar.focusRing on active pill", side["focusRing"], side["pillActive"], UI)
    add("sidebar.textDisabled on sidebar", side["textDisabled"], sb, EXEMPT, "kept visible anyway")
    add("sidebar.divider on sidebar", side["divider"], sb, EXEMPT, "decorative only")
    # The rail must read as its own area, lighter or darker than the page.
    add("separation: sidebar to canvas", canvas, sb, 1.02, "the rail does not dissolve into the page")

    # ---- tooltip ----
    add("tooltip text on tooltip", t["onTooltip"], t["tooltip"], TEXT)
    add("tooltip hint (70%) on tooltip", mix(t["onTooltip"], t["tooltip"], 0.7), t["tooltip"], TEXT,
        "shortcut hint")
    return checks


def run(palettes, verbose=True):
    """Prints every pair; returns the list of failures."""
    failures = []
    total = enforced = 0
    for pal in palettes:
        for mode in ("light", "dark"):
            checks = theme_checks(pal[mode])
            tag = "%s %s" % (pal["id"], mode)
            if verbose:
                width = max(len(c[0]) for c in checks) + 2
                print("\n== %s (%s)" % (tag, os.path.basename(pal["file"])))
                print(f"{'pair':{width}} {'fg':9} {'bg':9} {'ratio':>7}  {'need':>5}  result")
                print("-" * (width + 46))
            for name, fg, bg, need, note in checks:
                total += 1
                ratio = contrast(fg, bg)
                if need == EXEMPT:
                    result = "exempt"
                else:
                    enforced += 1
                    result = "pass" if ratio >= need else "FAIL"
                    if result == "FAIL":
                        failures.append(("%s: %s" % (tag, name), fg, bg, ratio, need))
                if verbose:
                    need_str = "-" if need == EXEMPT else f"{need:.2f}".rstrip("0").rstrip(".")
                    print(f"{name:{width}} {fg:9} {bg:9} {ratio:6.2f}:1  {need_str:>5}  {result}"
                          + (f"   ({note})" if note else ""))
    if verbose:
        print(f"\n{len(palettes)} palette(s), {total} pairs ({enforced} enforced, {total - enforced} exempt).")
    return failures


# ── the doc check: TOKENS.md section 21 lists every value ─────────────────


def doc_sections(text):
    """{palette id: section text}, from `<!-- palette:ID -->` markers."""
    out = {}
    marks = list(re.finditer(r"<!-- palette:([\w-]+) -->", text))
    for k, m in enumerate(marks):
        end = marks[k + 1].start() if k + 1 < len(marks) else text.find("<!-- /palettes -->", m.end())
        out[m.group(1)] = text[m.end():end if end != -1 else len(text)]
    return out


def doc_failures(palettes, text):
    sections = doc_sections(text)
    out = []
    for pal in palettes:
        sec = sections.get(pal["id"])
        if sec is None:
            out.append("TOKENS.md has no section marked <!-- palette:%s -->" % pal["id"])
            continue
        in_doc = {"#" + h.upper() for h in re.findall(r"#([0-9A-Fa-f]{6})\b", sec)}
        for h in sorted(pal["hexes"] - in_doc):
            out.append("%s: %s is in %s but not in its TOKENS.md section"
                       % (pal["id"], h, os.path.relpath(pal["file"], ROOT)))
    return out


# ── TOKENS.md tables ──────────────────────────────────────────────────────

_ROWS = [
    ("Surfaces", [("color.background", "background"), ("color.surface", "surface"),
                  ("color.surfaceSubtle", "surfaceSubtle"), ("color.surfaceRaised", "surfaceRaised"),
                  ("color.selected", "selected")]),
    ("Primary and accent", [("color.primary", "primary"), ("color.primary.hover", "primaryHover"),
                            ("color.primary.pressed", "primaryPressed"), ("color.onPrimary", "onPrimary"),
                            ("accent.text", "accentText"), ("accent.fill", "accentFill"),
                            ("accent.subtle", "accentSubtle"), ("onAccent (icon)", "onAccent")]),
    ("Signal", [("signal.text", "signalText"), ("signal.fill", "signalFill"),
                ("signal.soft", "signalSoft"), ("onSignal", "onSignal")]),
    ("Semantic", [("%s.%s" % (f, k), f + k.capitalize()) for f in ("success", "warning", "danger", "info")
                  for k in ("text", "fill", "soft")] + [("color.onDanger", "onDanger")]),
    ("Text", [("text.primary", "textPrimary"), ("text.secondary", "textSecondary"),
              ("text.muted", "textMuted"), ("text.disabled", "textDisabled")]),
    ("Borders", [("border.divider", "borderDivider"), ("border.interactive", "borderInteractive"),
                 ("border.strong", "borderStrong"), ("border.focus (focus ring)", "focusRing")]),
    ("Tooltip and scrim", [("tooltip", "tooltip"), ("onTooltip", "onTooltip"), ("scrim (ARGB)", "scrim")]),
]


def tables(pal):
    L, D = pal["light"], pal["dark"]
    rows = ["| Group | Token | Light | Dark |", "|---|---|---|---|"]
    for group, items in _ROWS:
        for token, key in items:
            rows.append("| %s | `%s` | `%s` | `%s` |" % (group, token, L[key], D[key]))
    for i in range(len(L["chart"])):
        rows.append("| Chart | `chart.%s` | `%s` | `%s` |"
                    % ("lead" if i == 0 else "step%d" % i, L["chart"][i], D["chart"][i]))
    for k in L["status"]:
        rows.append("| Status (16.1) | `status.%s` | `%s` | `%s` |" % (k, L["status"][k], D["status"][k]))
    for k in L["priority"]:
        rows.append("| Priority (16.2) | `priority.%s` | `%s` | `%s` |" % (k, L["priority"][k], D["priority"][k]))
    for k in L["sidebar"]:
        rows.append("| Sidebar (19) | `sidebar.%s` | `%s` | `%s` |" % (k, L["sidebar"][k], D["sidebar"][k]))
    return "\n".join(rows)


def main(argv):
    directory = PALETTE_DIR
    check_doc = True
    if "--palettes" in argv:
        directory = argv[argv.index("--palettes") + 1]
        check_doc = False
    palettes = load_palettes(directory)
    if not palettes:
        print("no palettes found in %s" % directory)
        return 1
    if "--tables" in argv:
        pid = argv[argv.index("--tables") + 1]
        print(tables(next(p for p in palettes if p["id"] == pid)))
        return 0

    ids = [p["id"] for p in palettes]
    problems = []
    if len(set(ids)) != len(ids):
        problems.append("palette ids are not unique: %s" % ids)

    failures = run(palettes)
    if check_doc:
        problems += doc_failures(palettes, open(TOKENS_MD, encoding="utf-8").read())

    if failures:
        print(f"\n{len(failures)} pair(s) FAILED:\n")
        for name, fg, bg, ratio, need in failures:
            print(f"  {name}: {fg} on {bg} = {ratio:.2f}:1, needs {need:g}:1")
        print("\nDarken the foreground or lighten the background until it passes.")
    for p in problems:
        print("  " + p)
    if failures or problems:
        return 1
    print("All pairs pass" + (" and TOKENS.md lists every value." if check_doc else "."))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
