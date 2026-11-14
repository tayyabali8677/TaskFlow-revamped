# Manual accessibility checklist (P9-T07)

For the owner, on real devices. The automated half is `docs/a11y/audit.md`.
Do each flow once per screen reader, in English; repeat the first two flows in
Urdu or Arabic (right to left) when those translations are signed off.

Tick a box only when you heard the expected speech. Write what you heard
instead when it differs and note the screen.

## Setup

**Windows, Narrator**
1. Install the unsigned MSIX or run the debug build.
2. Start Narrator with Win + Ctrl + Enter. Keep Scan Mode on (Caps Lock + Space
   toggles it); use Tab and arrow keys.
3. Settings, Ease of access, Narrator: leave the verbosity at the default.

**Android, TalkBack**
1. Install the APK. Settings, Accessibility, TalkBack, on.
2. Swipe right and left to move, double tap to activate, two finger swipe to
   scroll.
3. Also turn on Settings, Accessibility, "Remove animations" once, to check the
   reduced motion behaviour.

General rules for every flow:
* Every control is read with a name and its role ("Add, button"), never as
  "button" or "unlabelled" alone.
* Nothing is read twice in a row for one control (the automated sweep removed
  the known duplicate nodes; if you hear a control twice, that is a bug).
* Focus never disappears: after a dialog closes, focus goes back to where you
  were.
* Errors are spoken without you looking for them.

## Flow 1: capture a task

1. From Today, find "Quick add" (TalkBack: the button at the bottom, Narrator:
   the New button or Ctrl + N).
   - [ ] Named "Quick add" / "New", role button.
2. Activate it. Type "Call the bank tomorrow at 5pm p1".
   - [ ] Focus lands in the title field; it is named.
   - [ ] The parsed pieces (date, time, priority) are spoken as the field
     changes, or can be reached right after it.
3. Press Add.
   - [ ] "Added" is spoken (a toast), and focus returns to the page.
4. Open Inbox and find the task.
   - [ ] The row is read as one item: title, priority, due.

## Flow 2: complete it

1. In the list, move to the task's checkbox.
   - [ ] Read as "Complete Call the bank, checkbox, not checked".
2. Activate it.
   - [ ] "Checked" is spoken, and "Undo" is reachable from the toast.
3. Activate Undo.
   - [ ] The task is back; it is read as not checked.
4. Swipe actions (TalkBack): open the actions menu on the row
   (swipe up then right, or the local context menu).
   - [ ] "Set due date", "Delete" and the others are listed as actions.

## Flow 3: run a focus session

1. Go to Focus. Pick a task.
   - [ ] The timer is read as a time ("24 minutes 59 seconds"), not digit by
     digit, and updates are not spoken every second.
2. Start, then pause, then resume.
   - [ ] Each change of state is spoken.
3. Let a short session (set 1 minute) finish.
   - [ ] The end of the phase is announced (a notification sound or speech).
4. With "Remove animations" on, repeat step 2.
   - [ ] Nothing slides or fades slowly.

## Flow 4: add a transaction

1. Finance, Transactions, Add.
   - [ ] The form opens, focus is in the first field, every field is named.
2. Enter an amount and leave the category empty, then Save.
   - [ ] The error is spoken ("Choose a category" or the real text) and focus
     moves to, or can reach, the field.
3. Fix it and Save.
   - [ ] "Saved" is spoken; the new row is read with amount, category and date.
4. Budgets.
   - [ ] Each budget says its state in words (under, near the limit, over),
     not only by colour.

## Flow 5: import

1. Settings, Data and backup, Import.
   - [ ] Named steps; the file picker opens and closes without losing focus.
2. Choose a file that is not a valid export.
   - [ ] The failure is spoken without moving focus, and stays on screen (it
     does not disappear on a timer).
3. Choose a valid file.
   - [ ] Progress is spoken ("Importing", a percentage or a count), and the
     result summary is read.

## Flow 6: export

1. Settings, Export. Choose Tasks (CSV).
   - [ ] The button says what it does.
2. Start it, and save the file when the system dialog opens.
   - [ ] Progress and "Saved" are spoken.
3. Cancel the system save dialog.
   - [ ] Nothing is claimed as saved.
4. Make it fail (save to a folder you cannot write to, if the system lets you).
   - [ ] "The export did not finish" is spoken and stays visible.

## Extra checks

* Calendar: the week strip, each day read as "Monday, November 2, today,
  6 tasks". Each day button is easy to hit (about the width of a thumb).
- [ ] Day buttons are not missed when tapping with TalkBack off.
* Roadmap: one bar read as "title, from date to date", with the critical path
  stated for bars on it; actions Earlier / Later / Longer / Shorter exist.
* Whiteboard (known gap, `audit.md`): note what you hear for strokes and
  shapes, and whether the text items can be found.
* Switch Access or keyboard only (optional): reach every action of the flows
  above without a pointer; Escape closes any dialog or sheet.
* Text size: set the system font to the largest size once and open Today,
  Tasks, Finance and Settings. Nothing is cut off or overlaps.
* Dark and light: look at Today, Tasks and Finance in both; secondary text
  should be readable at arm's length.

## Reporting

Write results under a heading "P9-T07 manual pass, <date>, <device>, <screen
reader version>" in `docs/a11y/audit.md`, listing each unticked box with the
screen and what was spoken. Failures go in as new test cases first where they
can be reproduced headlessly (a missing label, a second node), then fixed.
