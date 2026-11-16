# P14 theme pass: the new screens in three themes

Contact sheets of the screens built in P12, P13 and P15, rendered headless (real fonts, seeded data, 2 November 2026) in Grove, Etch and Tidewater, light and dark. One sheet per theme, brightness and form factor: `<theme>-<light|dark>-<desktop|phone>.png`. Desktop shots are 1280 x 800 at 42 percent, phone shots 390 x 844 at 50 percent, reduced to 48 colours to keep the set under 1.5 MB, so small text is soft and subtle surface tints are approximate. They are candidates for the owner to look at, not goldens.

Order on every sheet (left to right, top to bottom): distraction blocker, daily note (the editor right after "Created today's note"), finance trends, guided tour (step 2), Logbook, onboarding look step, Saved views sheet (over Tasks), Schedule, monthly statements, Today Balanced with the backup notice, Today Full dashboard, the update check on About (a newer release found; the desktop fake release has no Windows file, so it points at the release page), Voice input settings, year heatmap.

Known differences from the real app: the test harness does not lift toasts above the Android bottom bar (the app does), and the dates are fixed by the test clock.

Found and fixed while looking at these: the Saved views sheet had no side inset on a phone, and a short saved view was centred instead of starting under the title.
