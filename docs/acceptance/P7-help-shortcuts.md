# Acceptance: Help and Keyboard shortcuts (P7-T42, S-93, S-94)

Ten minutes, on a computer with a keyboard, then a phone. Automated parts are in `test/features/settings/help/`, `test/features/settings/shortcuts/` and `test/core/shortcut_registry_test.dart`.

1. Press Ctrl+/ (Cmd+/ on a Mac). A dialog lists every shortcut in groups, and the search box has focus. Type "undo": one row stays. Press Escape: it closes. (Automated.)
2. Press Ctrl+/ twice. Only one dialog is open. (Automated.)
3. Settings, Keyboard shortcuts opens the same dialog. On a phone this row is not shown; Help, Keyboard shortcuts, Show the shortcuts opens it as a sheet with a note that a keyboard is needed. (Automated.)
4. Try five of the listed shortcuts for real: Ctrl+K, Ctrl+N, J and K in the task list, Ctrl+Enter in the task form, T and M in the Inbox. Each does what the list says. (Handlers are tied to the list by a test; the feel is manual.)
5. Settings, Help. On a wide window the topics are on the left and the open topic on the right. Search "backup": the backup topic is first. Search "zebra": a message and a button that shows all topics.
6. Open a topic and press its "Open ..." button. It goes to that screen. (Automated.)
7. On a phone: the list first; a topic opens as its own page; back returns to the list. (Automated.)
8. The version and build line at the foot of the topic list matches Settings, About. (Automated with fake package info; the real values are manual.)
9. Drift check: add a key handler to any screen without registering it in `AppShortcutRegistry`. `flutter test test/core/shortcut_registry_test.dart` fails and names the file. (Automated.)

Not built: the replayable guided tour (S-93), which needs the onboarding work (P7-T41).
