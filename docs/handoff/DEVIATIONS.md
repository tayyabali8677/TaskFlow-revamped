# Deviations and judgement calls

Where a build choice differs from a plan detail or a spec reading, it is
recorded here. Frozen specs win; nothing below changes a frozen spec.

## tf_ui component lane (P0-T01 to P0-T07)

1. **Segmented control is 48px tall on Android, 36px on desktop.**
   TOKENS section 16 says 36px; section 14 says an Android touch target is
   48px. Both are honoured by platform, so the 36px figure applies on
   desktop only.

2. **Touch targets.** On touch platforms every interactive control's hit area
   is at least 48x48 (TOKENS section 14) while the visual stays as specified:
   `TfInteractive` grows the tappable box (button 40 visual, chip 28, nav,
   clear button); tabs are 48 tall on touch; each segment is the full 48; the
   removable chip's x is a 48x48 zone. Layout on Android therefore takes the
   48px, even where the drawing is smaller.

3. **Toggle `pending` has no spinner.** While an async write is in flight the
   toggle shows the requested value at 60% opacity, ignores taps and exposes
   `TfToggleState.isPending`. A spinner would never settle under
   `pumpAndSettle` and adds motion TOKENS 17 does not call for.

4. **Roving focus.** Radio group, tabs and segmented control are one Tab stop
   (the selected item, else the first enabled). Radio: arrows (all four) move
   focus and select, wrapping, skipping disabled. Tabs and segments: Left/Right,
   Home, End move focus only; Enter or Space activates (manual activation, so
   focus and selection stay separate). Radio order is registration (tree)
   order.

5. **Checkbox, radio and toggle activate on Space only; Enter is ignored.** Flutter's
   app-level default maps Enter to activate; `TfInteractive` overrides it for
   these three, matching native desktop behaviour. Buttons, chips, tabs,
   segments and nav items still activate on Enter and Space.

6. **Dark priority colours added.** TOKENS 16.2 defines light values only and
   four fall below 3:1 on the dark surface (very high 2.6, medium 2.7, low 2.5,
   high 3.2 is borderline). `TfPriorityLevel.darkColor` uses lighter steps of
   the same hues, each at least 3:1 on both dark surfaces (very low unchanged).
   Status tones all pass in dark and are unchanged. Rows added to
   `tool/verify_tokens.py`.

6a. **`onDanger` token added to `TfColorSet`.** Light white (4.83:1 on danger);
   dark `#0B1220`, because white on the dark danger `#EF4444` is 3.76:1. The
   destructive button's hover and pressed fills are opaque steps toward the
   text colour (not translucent), so label contrast stays at least 4.5:1 in
   every state; all verified in `tool/verify_tokens.py` and a widget test.

6b. **Disabled uses token colours only** (surfaceSubtle fill, borderDivider,
   textDisabled), never opacity on top of a disabled colour. A transient
   toggle `pending` still dims, as it is not a disabled state.

7. **Select "selected row is tinted" uses `surfaceSubtle`**, with a check
   mark, rather than the board's blue tint, to keep one accent (copper) and
   neutral surfaces. Keyboard highlight is the same fill at 60%.

8. **Tabs focus ring is inset** (a 2px border), not a spread ring, because the
   tab row scrolls and a spread ring would be clipped by the scroll view.

9. **Error slot reserves one line.** `reserveErrorSpace` keeps one line of
   caption height (scaled with text size). An error message long enough to
   wrap to two lines grows the field by the extra line.

10. **Plan file name.** The plan names `docs/handoff/P0-DEVIATIONS.md`; the
    task brief for this lane asked for `docs/handoff/DEVIATIONS.md`. This file
    follows the brief. Merge the two names when P0-T32 lands.
