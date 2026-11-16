# P16 theme sheets: all nine themes

Contact sheets of the screens built in P12, P13 and P15, rendered headless (real fonts, seeded data, 2 November 2026) in every theme, light and dark: Grove, Alpine Ledger, Velvet Graphite, Ember Moss, Kiln, Etch, Hero, Tidewater and Classic. One sheet per theme, brightness and form factor: `<theme>-<light|dark>-<desktop|phone>.png`. Desktop shots are 1280 x 800 at 42 percent (four to a row), phone shots 390 x 844 at 50 percent (seven to a row), reduced to 48 colours, so small text is soft and subtle tints are approximate. They are candidates for the owner to look at, not goldens.

Order on every sheet (left to right, top to bottom) is the same as `docs/screenshots/p14/`: distraction blocker, daily note, finance trends, guided tour (step 2), Logbook, onboarding look step, Saved views sheet, Schedule, monthly statements, Today Balanced with the backup notice, Today Full dashboard, the update check on About, Voice input settings, year heatmap.

Reproduce: `P16_SHOT_DIR=<dir> flutter test --tags screenshot --update-goldens test/screenshots/p16_theme_sheets_test.dart` in `apps/taskflow` (`P16_ONLY=<palette id>` for one theme), then `python3 tool/make_theme_sheets.py <dir> docs/screenshots/p16`. The corner banner is Flutter's debug banner from the test harness. As in p14, the harness does not lift toasts above the Android bottom bar.
