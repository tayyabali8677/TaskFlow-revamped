# Deviations and judgement calls

Where a build choice differs from a plan detail or a spec reading, it is
recorded here. Frozen specs win; nothing below changes a frozen spec.

## tf_ui component lane (P0-T01 to P0-T07)

1. **Segmented control is 48px tall on Android, 36px on desktop.**
   TOKENS section 16 says 36px; section 14 says an Android touch target is
   48px. Both are honoured by platform, so the 36px figure applies on
   desktop only.

2. **`TfButton` is still a fixed 40px, not density-aware.** The existing
   button test pins 40px under the test default platform (Android). Only
   `TfIconButton` follows `TfDensityScope.controlHeight` (40 desktop, 32
   compact, 48 Android). The Android hit area for `TfButton` is therefore
   still 40px; closing that needs a decision on whether the visual height or
   only the hit area should grow, and a change to the existing button test.

3. **Toggle `pending` has no spinner.** While an async write is in flight the
   toggle shows the requested value at 60% opacity, ignores taps and exposes
   `TfToggleState.isPending`. A spinner would never settle under
   `pumpAndSettle` and adds motion TOKENS 17 does not call for.

4. **Radio group has no arrow-key navigation.** Tab moves between radios and
   Space selects, as the plan's acceptance list requires. Roving arrow-key
   focus is a follow-up if the owner wants it.

5. **Checkbox, radio and toggle ignore Enter** (Space only). Flutter's
   app-level default maps Enter to activate; `TfInteractive` overrides it for
   these three, matching native desktop behaviour. Buttons, chips, tabs,
   segments and nav items still activate on Enter and Space.

6. **Status and priority colours are the light-theme values in dark mode.**
   TOKENS 16.1 and 16.2 define light values only (already noted in
   `colors.dart`). The dark theme reuses them until TOKENS defines dark
   values; verify contrast on dark surfaces once an owner build exists.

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
