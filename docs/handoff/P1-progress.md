# P1 progress

Current phase P1 (daily driver). Newest entries last.

## P1-T06 tf_ui wave A: overlays and states (done)

Done: dialog (confirm, destructive with counts, typed, unsaved, blocking progress), adaptive panel, sheet, menu and context menu, toast host, banner, five empty kinds, three error levels, skeleton and progress bar, overlay scope with modal queue and focus return, `test/support/render_png.dart` and `test/render`. tf_ui: 422 tests, analyze and format clean, `verify_tokens.py` 91 pass.
Next: P1-T07 (pickers and task components) can build on `showTfMenu`, `showTfSheet`, `showTfPanel`. The app must mount `TfOverlayScope` in `MaterialApp.builder` (P1-T08) and pass a bottom inset if a FAB or bar sits at the bottom.
Half-finished: none. Deviations in DEVIATIONS.md (P1-T06).
