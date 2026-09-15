> # 🔒 FROZEN — 2026-09-15
> Part of the frozen Stage A/B specification. Changes only by explicit owner decision.

# Stage B: Screen Inventory

TaskFlow 2, Windows + Android.
Purpose: the **content brief** for the reference images. What each screen contains and does. Not what it looks like.

## How to read this

- Screens are grouped by **functional domain**, never by navigation position. Navigation is a design output, deferred per Stage A.
- **Nav shape** records what the screen needs from navigation without deciding where it lives. Values defined in `03-OVERLAYS-RESPONSIVE-PLATFORM.md` section 5.
- **CUT-STATUS** is `in scope` or `merged`. The owner ruled on the audit's 20 proposed cuts on 2026-09-15 (`00` section 2.1): nothing is cut, 12 are kept in full, 8 are merged into a shared system.
- Canonical definitions of empty / loading / error / disabled live in `03`, section 4. Per-screen entries record only what is *specific* to that screen.
- Component names in **bold** refer to `02-COMPONENT-INVENTORY.md`.
- "Old app source" points at the existing repo so the behaviour can be checked. That repo is read-only.

**Screen count: 96** (S-01 through S-96), plus 12 non-route states (ST-01 through ST-12).

### A note on "Data displayed"

The data list for a screen is the **complete set available to that screen**, not a claim that all of it is visible at once. This matters most on S-01 Today, which lists a large amount of data.

**The visual design decides what is primary, what is secondary, what is configurable and what is hidden by default.** Stage B's job is to guarantee nothing is forgotten. Prioritisation and progressive disclosure are design outputs. Treating these lists as a layout instruction would produce exactly the cluttered screens the rebuild is meant to fix.

---

# A. Today, capture and daily flow

### S-01 Today
**Purpose** The single screen that answers "what am I doing right now". The default landing screen on both platforms.
**Old app source** `dashboard/DashboardPage.tsx`, `WidgetBoard.tsx`, `TodayPanel.tsx`, `OverduePanel.tsx`, `TodayHabitsWidget.tsx`, `RoutineMiniWidget.tsx`, `ProductivityScore.tsx`, `StatCard.tsx`, `PriorityBar.tsx`, `StatusDonut.tsx`, `ActivityTimeline.tsx`
**CUT-STATUS** in scope
**Nav shape** Primary destination. Must hold scroll position across tab switches.

> **Read this list as an availability inventory, not a layout.** Today has the widest data surface in the app. The design must establish a clear primary tier (what every user sees on open), a secondary tier, and a configurable tier. The old app's failure was showing everything at once. Do not repeat it. The widget system below is the intended mechanism for the configurable tier.

**Data displayed (available to this screen)**
- Today's date, greeting, current streak count, level and XP progress
- Tasks due today (name, priority, project, time estimate, completion checkbox)
- Overdue tasks, counted and listed separately from today's
- Tasks time-blocked for today with their scheduled times
- Today's habits with done/not-done state and current streak per habit
- Today's routine items with progress (check items and counter items with value/target)
- Completion rate for today, and a productivity score
- Next due task with a countdown
- Priority split and status split for today's set
- Recent activity entries
- Focus minutes logged today against the daily focus goal
- Current energy zone label (peak / good / low) and its task suggestion
- Any budget alert if a category is over its monthly limit (finance cross-link)
- Daily login reward availability

**Primary interactions**
- Complete a task inline (checkbox), with XP and celebration feedback
- Check off a habit, increment a routine counter
- Open a task to its detail
- Quick capture from a persistent entry point
- Start a focus session on a specific task
- Claim the daily login reward
- Reorder, add, remove and configure widgets (the old app allows this; see **WidgetBoard**)

**Secondary interactions**
- Reschedule an overdue task to today via a quick action
- Jump to the full task list, habits, routine, focus
- Dismiss the weekly goal check-in prompt
- Dismiss a budget alert

**Empty** Three distinct empties, not one. (a) Brand new user with no data: an onboarding-adjacent prompt to add a first task. (b) No tasks due today but tasks exist: a positive "nothing due today" state, still showing habits and routine. (c) All today's work done: a completed state distinct from (b).
**Loading** Widget-level skeletons, not a full-screen spinner. The screen frame renders immediately.
**Error** Per-widget error isolation. One failing widget shows an inline error card and the rest of the screen still works. Never a blank screen.

**Desktop** Multi-column widget grid. Widget reordering by drag. Keyboard shortcut to quick capture. Denser rows.
**Android** Single-column stacked sections. Pull to refresh. Swipe on a task row to complete or reschedule. Larger touch targets. Widget config through a sheet, not inline drag.
**Responsive** Widget grid reflows from 3 columns to 2 to 1. Widgets never shrink below a legible minimum; they drop to the next row instead.
**Overlays used** Quick capture sheet, task detail, celebration overlay, confirm dialog, widget config sheet.

---

### S-02 Quick capture
**Purpose** Add something to the system in under two seconds without leaving the current screen.
**Old app source** `layout/QuickCapture.tsx`, `tasks/QuickAddInput.tsx`, `lib/nlp/parseTask.ts`
**CUT-STATUS** in scope
**Nav shape** Global overlay. Reachable from everywhere on both platforms.

**Data displayed**
- A single text input
- Live parse preview: as the user types, the detected due date, priority, project, tags and time estimate are shown as removable chips
- The raw text with parsed tokens visually distinguished from the remaining title
- Target destination (defaults to Inbox, changeable)

**Primary interactions**
- Type and submit. Natural language parsing extracts date, priority, tags, project, estimate.
- Accept or reject each parsed token individually
- Change the destination before saving
- Submit and keep open for the next capture (rapid entry mode)

**Secondary interactions**
- Switch capture type: task, note, transaction, reading item (the old app only captures tasks; this is a documented expansion point, owner to confirm)
- Attach to the currently open project or task if invoked from that context

**Empty** The resting state: placeholder text that teaches the syntax by example.
**Loading** Not applicable. Capture must be instant and local.
**Error** Validation is inline and non-blocking. An unparseable date becomes plain title text rather than an error.

**Desktop** Centred modal, opened by a global shortcut. Escape closes. Enter submits. Stays anchored while typing.
**Android** Bottom sheet that rises above the keyboard. A persistent FAB is the entry point. A voice input entry point is present (cut list item 9, **kept**). See ST-12 for its states.
**Responsive** Modal on wide, sheet on narrow. Same content.
**Overlays used** This is itself an overlay.

---

### S-03 Inbox
**Purpose** The unsorted pile. Everything captured without a home lands here and gets triaged out.
**Old app source** `inbox/InboxPage.tsx`, `lib/utils/smartViews.ts`
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate. Needs a visible unread-style count badge.

**Data displayed**
- Count of unprocessed items
- Each item: title, capture date, any parsed metadata, age
- Suggested destinations per item if inferable

**Primary interactions**
- Triage a single item: set date, set project, set priority, convert to a project, delete, or defer to Someday
- Bulk triage a selection
- Process-one-at-a-time mode: a focused view showing a single item with destination buttons

**Secondary interactions**
- Sort by age or capture order
- Search within the inbox

**Empty** "Inbox zero" is a reward state, not a blank. It is one of the app's badge conditions and should feel earned.
**Loading** List skeleton rows.
**Error** Standard list error with retry.

**Desktop** Two-pane: list on the left, the selected item's triage panel on the right. Keyboard-driven triage (number keys for destinations, arrow keys to move).
**Android** Single list. Swipe gestures for the two most common destinations. Tap opens a triage sheet.
**Responsive** Two-pane collapses to single list plus sheet below the expanded breakpoint.
**Overlays used** Triage sheet, date picker, project picker, confirm dialog.

---

### S-04 Daily Note
**Purpose** One note per calendar day, auto-created, for journalling and scratch thinking.
**Old app source** `daily/DailyNotePage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down. Also linked from Today.

**Data displayed**
- The note for the selected date, its content, word count
- Date navigation (previous day, next day, jump to date, today)
- Tasks completed on that date, shown as context alongside the note
- Habits completed on that date
- An indicator of which nearby days have notes

**Primary interactions**
- Edit the note body
- Navigate between days
- Link a task or note inline

**Secondary interactions**
- Jump to today
- Search across all daily notes
- Pin a daily note

**Empty** A day with no note yet: an inviting blank with the date as the heading, optionally a prompt.
**Loading** Editor skeleton.
**Error** If the note fails to save, an explicit unsaved-changes warning. Never silent data loss.

**Desktop** Editor with a day strip or mini calendar in a side rail. Autosave with a visible saved indicator.
**Android** Full-width editor. Day navigation via a compact header with swipe-between-days.
**Responsive** Side rail hides below expanded.
**Overlays used** Date picker, link picker, unsaved changes dialog.

---

### S-05 Daily Ritual
**Purpose** Three guided step-by-step flows: morning planning, evening review, weekly planning.
**Old app source** `ritual/RitualPage.tsx` (635 lines, the most structured flow in the app)
**CUT-STATUS** in scope
**Nav shape** Drill-down into a wizard. Each ritual is a multi-step flow.

**Data displayed**
- Ritual selector: Morning, Evening, Weekly, each with a done-today indicator
- **Morning** (4 steps): Yesterday's outcome, Today's Top 3 picker, Intention input, Begin
- **Evening** (4 steps): Wins, Unfinished items, Reflection input, Done
- **Weekly** (5 steps): This week's summary, Backlog review, Next 3 priorities, Set goals, Done
- A step progress indicator on every step
- Data pulled in per step: yesterday's completed tasks, today's candidate tasks, the week's completed count, backlog items, active goals

**Primary interactions**
- Advance and go back through steps
- Select tasks for Top 3 / Next 3
- Enter free text for intention and reflection
- Complete the ritual, which marks it done for the day

**Secondary interactions**
- Abandon mid-ritual (state must be preserved or explicitly discarded, decide in design)
- Skip a step

**Empty** First run of each ritual: an explanation of what the ritual is for, shown once.
**Loading** Step content skeleton.
**Error** A step that cannot load its data degrades to a manual input rather than blocking the flow.

**Desktop** Centred wizard with generous whitespace, step indicator at the top, keyboard navigation between steps.
**Android** Full-screen steps, large touch targets, swipe between steps, progress bar pinned to top.
**Responsive** Wizard max width on desktop, full bleed on mobile.
**Overlays used** Task picker, confirm-abandon dialog.

---

### S-06 Daily Plan (time blocking)
**Purpose** Drag unscheduled tasks onto a time grid to build the day.
**Old app source** `plan/PlanPage.tsx`, `TimeGrid.tsx`, `UnscheduledList.tsx`, `energy/EnergyWidget.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down. Needs to hold its own scroll position on the time grid.

**Data displayed**
- A time grid for the selected day, hour by hour
- Tasks already time-blocked, positioned by `scheduledFor`, sized by `timeEstimate`
- An unscheduled list: tasks due today or flagged for today with no time block
- Energy zones overlaid on the grid (peak / good / low bands)
- Total scheduled time vs available time, and a warning if over-committed
- Current time indicator line

**Primary interactions**
- Drag a task from the unscheduled list onto a time slot
- Drag to move an existing block, drag its edge to resize (which edits the estimate)
- Remove a block back to unscheduled
- Change the day

**Secondary interactions**
- Auto-fill suggestion: place tasks into matching energy zones
- Set or edit energy zones from here
- Jump to now

**Empty** Nothing scheduled: grid visible with energy zones, unscheduled list showing candidates, a prompt explaining the drag.
**Loading** Grid frame renders first, blocks fade in.
**Error** A failed reschedule reverts the block to its previous position with a toast. Never leaves the block in a false position.

**Desktop** True drag and drop. Side-by-side grid and unscheduled list. Hover shows the exact time.
**Android** Drag is possible but the primary path is tap-to-select then tap-a-slot. Long press to move. Unscheduled list is a bottom sheet that can be dragged up.
**Responsive** Side-by-side becomes stacked with a collapsible unscheduled drawer below the expanded breakpoint.
**Overlays used** Unscheduled sheet, time picker, energy zone editor, toast.

---

# B. Tasks

### S-07 Task workspace
**Purpose** The main task surface. One screen with switchable view modes over the same filtered data set.
**Old app source** `tasks/TasksPage.tsx` plus `TaskList`, `KanbanView`, `TableView`, `GalleryView`, `TimelineView`, `MindMapView`, `FilesView`, `SmartViewTabs`, `TaskFilters`, `AdvancedFilters`, `BulkActionBar`
**CUT-STATUS** in scope (individual view modes vary, see below)
**Nav shape** Primary destination. Must remember the last view mode, the active smart view, filters and scroll position.

**View modes** (each needs its own reference image)
| Mode | CUT-STATUS |
|---|---|
| List | in scope |
| Board (kanban by status) | in scope |
| Table (spreadsheet, sortable columns) | in scope |
| Timeline | in scope |
| Gallery (cards with cover emoji) | in scope (kept, cut list item 19) |
| Mind map | in scope (kept, cut list item 4) |
| Files (attachments across tasks) | in scope, low priority |

**Smart views** All, Inbox, Today, Upcoming, Anytime, Someday. These are filters over the same data, presented as tabs.

**Data displayed (per task row/card)**
- Title, status, priority, due date, start date, project, section, tags, assignee, time estimate vs logged, subtask progress (n of m), comment count, attachment count, relation count, task number, pin state, colour, cover emoji, star rating, recurrence indicator, reminder indicator, blocked indicator, story points, linked goal

Not all of these appear in every view. The design decides density per view; this list is the full set available.

**Data displayed (screen level)**
- Active smart view and its count
- Active filters as removable chips
- Sort order
- Total count and completed count
- Selection count when in bulk mode

**Primary interactions**
- Complete, reopen a task
- Open task detail
- Create a task inline at the top or bottom of a list or column
- Drag to reorder within a section, drag between board columns to change status, drag onto a section
- Switch view mode, switch smart view
- Filter and sort
- Enter bulk selection mode and apply a bulk action

**Secondary interactions**
- Pin, duplicate, delete, archive
- Save the current filter set as a saved view
- Group by: section, project, priority, due date, tag
- Collapse and expand groups and sections
- Export the current view

**Empty** Distinct per smart view. "No tasks today" is a different message and different tone from "Someday is empty" or "No results for these filters". A filtered empty must offer a clear-filters action.
**Loading** Skeleton rows matching the active view's shape. Board shows skeleton columns.
**Error** List-level error with retry. A single row that fails to render is isolated and shows an inline broken-row state.

**Desktop** Multi-select with shift-click and ctrl-click. Right-click context menu on a row. Keyboard navigation with arrows, space to complete, enter to open. Resizable table columns. Hover reveals row actions. Denser rows.
**Android** Long-press enters selection mode. Swipe right to complete, swipe left for a quick action menu. Tap opens detail as a full screen, not a drawer. No hover states, so row actions are always visible or behind an overflow button. Board columns scroll horizontally with snap.
**Responsive** Table degrades to a card list below expanded. Board keeps horizontal scroll at all widths. List is the safe default on narrow.
**Overlays used** Task detail, filter sheet, sort menu, context menu, bulk action bar, confirm delete, save-view dialog.

---

### S-08 Task detail
**Purpose** Everything about one task, and the place most task editing happens.
**Old app source** `tasks/TaskDrawer.tsx` (647 lines), `TaskForm.tsx` (904 lines), plus `SubtaskList`, `CommentsSection`, `AttachmentsPanel`, `CustomFieldsPanel`, `TaskRelationsPanel`, `GoalLinker`, `StarRating`, `TaskColorPicker`
**CUT-STATUS** in scope
**Nav shape** Drawer on desktop, full route on Android. Must be deep-linkable (a notification tap opens it directly).

**Data displayed**
- Title, description, notes
- Status, priority, category, project, section, area
- Due date, start date, scheduled time block, reminder time
- Tags, time estimate, time logged, variance between them
- Subtasks with their own completion state and order
- Comments, in chronological order
- Attachments with name, type, size, thumbnail for images
- Relations: related to, duplicate of, parent of, blocked by
- Custom field values
- Linked goal and its key result
- Story points, star rating, colour, cover emoji, pin state
- Task number
- Recurrence rule if this task came from one, plus a link to the rule
- Activity history for this task
- Votes
- World clock, location and button values, rendered as custom field types (merged, cut list items 11 to 13)

**Primary interactions**
- Edit any field inline, with autosave
- Add, complete, reorder and delete subtasks
- Add a comment
- Attach a file
- Add a relation to another task
- Set or clear a reminder
- Complete the task
- Start a focus session on this task

**Secondary interactions**
- Duplicate, delete, archive, convert to a project, convert to a template
- Copy a link or the task number
- Move to another project or section
- Log time manually

**Empty** Sub-sections collapse or hide when empty. A task with no subtasks shows an add-subtask affordance, not an empty list. Comments, attachments and relations each have their own minimal empty prompt.
**Loading** Header renders from the list data already in hand, body sections load progressively.
**Error** A field that fails to save shows an inline retry on that field only, and the rest of the form stays editable. An unsaved-changes guard when closing.

**Desktop** Side drawer over the list, so the list stays visible. Resizable drawer width. Escape closes with an unsaved guard. Tab between fields. Inline editing everywhere.
**Android** Full screen route with its own app bar and back behaviour. Sections are collapsible to reduce scroll. Field edits open focused sheets rather than inline popovers. Hardware back respects the unsaved guard.
**Responsive** Drawer below the expanded breakpoint becomes a full-screen route.
**Overlays used** Date picker, time picker, project picker, tag picker, relation picker, file picker, confirm delete, unsaved changes dialog, colour picker, emoji picker.

---

### S-09 Task create and edit form
**Purpose** Structured creation when quick capture is not enough.
**Old app source** `tasks/TaskForm.tsx`
**CUT-STATUS** in scope
**Nav shape** Modal on desktop, full route or tall sheet on Android.

**Data displayed** Same field set as S-08, in a create-oriented order. Required fields distinguished from optional. Sensible defaults pre-filled from context (current project, current date, current section).
**Primary interactions** Fill fields, save, save and add another, cancel.
**Secondary interactions** Apply a template, toggle an advanced fields section, set recurrence at creation time.
**Empty** Not applicable; this is the empty state.
**Loading** Only when loading pickers (projects, tags).
**Error** Field-level validation messages. Save is disabled with a reason while invalid, never silently non-functional.
**Desktop** Modal, keyboard-first, Enter saves, Escape cancels with a guard.
**Android** Full-screen route with a sticky save bar above the keyboard.
**Responsive** Advanced fields collapse by default on narrow.
**Overlays used** All pickers, confirm discard.

---

### S-10 Bulk action mode
**Purpose** Change many tasks at once.
**Old app source** `tasks/BulkActionBar.tsx`
**CUT-STATUS** in scope
**Nav shape** A mode over S-07, not a separate screen. Needs its own reference image as a state of the task workspace.

**Data displayed** Selection count, available actions, and a preview of what will change where destructive.
**Primary interactions** Set status, set priority, set due date, shift due dates by N days, add or remove tags, move to project or section, delete, archive, complete.
**Secondary interactions** Select all, select none, invert selection, select all in a group.
**Empty** Mode is not enterable with zero selected.
**Loading** A progress indicator for large batches, with a count.
**Error** Partial failure must be reported precisely: "12 of 15 updated, 3 failed" with the ability to see which. Never a silent partial write. The underlying write is one transaction, so the design should assume all-or-nothing and report accordingly.
**Desktop** A bar anchored at the bottom of the list. Shift-click range selection. Escape exits the mode.
**Android** A contextual app bar replacing the top bar, with an overflow for less common actions. Back exits the mode.
**Overlays used** Date picker, tag picker, project picker, confirm destructive dialog, progress dialog.

---

### S-11 Advanced filters
**Purpose** Build a precise query over tasks.
**Old app source** `tasks/AdvancedFilters.tsx`, `TaskFilters.tsx`
**CUT-STATUS** in scope
**Nav shape** Overlay: panel on desktop, sheet on Android.

**Data displayed** Every filterable dimension with its current value: status, priority, category, project, area, section, tags (any/all/none), assignee, due date range, start date range, created range, completed range, has subtasks, has attachments, has comments, is pinned, is recurring, is blocked, has reminder, story point range, estimate range, rating, custom field values. Live result count as filters change.
**Primary interactions** Add a condition, remove a condition, change an operator, clear all, apply, save as a view.
**Secondary interactions** Load an existing saved view into the builder, combine conditions with AND/OR (the old app is AND-only; OR is an expansion point for owner review).
**Empty** No filters active: show the dimensions as available, not as a blank form.
**Loading** The live count shows a pending state while recalculating.
**Error** An invalid range (end before start) is caught inline and apply is blocked with a reason.
**Desktop** A persistent side panel that can stay open while browsing results, so filters and results are visible together.
**Android** A full-height sheet. Results are not visible while filtering, so the live count carries more weight.
**Overlays used** Date range picker, tag picker, save-view dialog.

---

### S-12 Saved views
**Purpose** Name and reuse filter sets.
**Old app source** `types.SavedFilterView`, surfaced in `TasksPage`
**CUT-STATUS** in scope
**Nav shape** A list, plus entries that appear in navigation.

**Data displayed** View name, icon, the filters it encodes in human-readable form, result count, sort order.
**Primary interactions** Create, rename, reorder, delete, apply.
**Secondary interactions** Duplicate, pin to navigation, edit filters.
**Empty** No saved views: explain the concept with a create action.
**Loading** List skeleton.
**Error** Standard.
**Desktop** Manageable inline in the filter panel and in settings. Drag to reorder.
**Android** A sheet listing views, reorder via a handle in an edit mode.
**Overlays used** Rename dialog, confirm delete, icon picker.

---

### S-13 Someday
**Purpose** The parked list. Things without a date that are not abandoned.
**Old app source** `someday/SomedayPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down, or a smart view within S-07. Design decides.
**Data displayed** Tasks matching the Someday rule, their age, title, project, tags.
**Primary interactions** Promote to a date, promote to a project, delete, complete.
**Secondary interactions** Bulk promote, sort by age, review-oldest-first mode.
**Empty** A calm empty; an empty Someday is not a failure.
**Loading** List skeleton.
**Error** Standard.
**Desktop** List with inline promote controls.
**Android** Swipe to promote or delete.
**Overlays used** Date picker, project picker.

---

### S-14 Logbook
**Purpose** The archive of completed work, browsable by time.
**Old app source** `logbook/LogbookPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Completed tasks grouped by day, week or month. Per group: count, and per task: title, completion timestamp, project, category, time logged. Range selector (week, month, quarter, year, all). Category filter. Search.
**Primary interactions** Change range, filter by category, search, expand and collapse groups, reopen a task.
**Secondary interactions** Export the range, jump to a specific date.
**Empty** Nothing completed in the selected range, distinguished from nothing ever completed.
**Loading** Group skeletons.
**Error** Standard.
**Desktop** Grouped list with a sticky group header. Collapsible groups.
**Android** Same, with a sticky date header while scrolling.
**Overlays used** Range picker, confirm reopen.

---

### S-15 Tags
**Purpose** See and manage tags across tasks, notes and habits.
**Old app source** `tags/TagsPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Every tag, its usage count split by entity type (tasks, notes, habits), colour if any, last used date.
**Primary interactions** Rename a tag globally, merge two tags, delete a tag, filter to items with that tag.
**Secondary interactions** Assign a colour, sort by name or usage.
**Empty** No tags yet: explain what tags do.
**Loading** Grid or list skeleton.
**Error** A rename or merge that partially fails must report precisely. These are multi-table writes and must be transactional.
**Desktop** Grid of tag cards or a table with counts. Inline rename.
**Android** List with an overflow menu per tag.
**Overlays used** Rename dialog, merge dialog (which tag survives), confirm delete showing the affected count.

---

### S-16 Task templates
**Purpose** Reusable sets of tasks.
**Old app source** `templates/TemplatesPage.tsx`, `TaskTemplatesPage.tsx`, `lib/templates/defaults.ts`, `custom.ts`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Template name, emoji, description, category, the list of tasks it contains with their relative day offsets, priorities and estimates. Built-in templates distinguished from user templates.
**Primary interactions** Apply a template (which asks for a start date and a target project), create a template, edit, delete, duplicate.
**Secondary interactions** Create a template from an existing project or task set. Preview the tasks a template would create before applying.
**Empty** Built-in templates always present, so a true empty only exists for user templates.
**Loading** Card skeletons.
**Error** A partially applied template is unacceptable. Applying is one transaction; report success or failure as a whole.
**Desktop** Card grid with a preview panel.
**Android** Card list, preview as a sheet.
**Overlays used** Apply dialog (date, project), template editor, confirm delete.

---

### S-17 Eisenhower matrix
**Purpose** Sort tasks into urgent/important quadrants.
**Old app source** `eisenhower/EisenhowerPage.tsx`, `QuadrantCard.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down. An alternative lens on tasks.
**Data displayed** Four quadrants, each with its task list and count. Quadrant assignment is derived from priority and due proximity.
**Primary interactions** Drag a task between quadrants, which edits its priority and/or due date. Complete a task. Open detail.
**Secondary interactions** Change the rule that maps tasks to quadrants. Filter to a project.
**Empty** Per-quadrant empties, plus a whole-screen empty.
**Loading** Quadrant skeletons.
**Error** Standard, with revert on a failed drag.
**Desktop** True 2x2 grid, drag and drop.
**Android** 2x2 on landscape and larger phones, stacked accordion quadrants on narrow portrait. Tap-to-move instead of drag.
**Overlays used** Task detail, quadrant rule settings.

---

# C. Time and recurrence

### S-18 Recurring rules
**Purpose** Manage the rules that generate repeating work.
**Old app source** `recurring/RecurringPage.tsx`, `RecurringList.tsx`, `RecurringRow.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Per rule: name, frequency in human terms, interval, first date, next occurrence date, active state, auto-advance state, category, priority, count of generated occurrences, count completed, current streak for the rule.
**Primary interactions** Create, edit, pause/resume, delete a rule. See upcoming occurrences for a rule.
**Secondary interactions** Duplicate a rule, skip the next occurrence, end a rule from a date.
**Empty** Explain recurrence with an example before any rule exists.
**Loading** List skeleton.
**Error** Standard. Deleting a rule must state clearly what happens to its past occurrences.
**Desktop** Table-ish list with inline toggles and a preview of next dates.
**Android** Card list, each card showing the next occurrence prominently.
**Overlays used** Rule form, confirm delete with consequence explanation.

---

### S-19 Recurring rule form
**Purpose** Define or edit a recurrence rule.
**Old app source** `recurring/RecurringForm.tsx`, `lib/recurrence/engine.ts`
**CUT-STATUS** in scope
**Nav shape** Modal on desktop, route or tall sheet on Android.
**Data displayed** Name, frequency (daily, weekdays, weekly, biweekly, monthly, last day of month, custom every N days), interval when custom, first date, end condition (never, on a date, after N occurrences), category, priority, auto-advance toggle, active toggle. A **live preview of the next 5 to 10 generated dates**, which is essential given how much recurrence logic is being rebuilt.
**Primary interactions** Set each field, watch the preview update, save.
**Secondary interactions** Test against a date range.
**Empty** Not applicable.
**Loading** Preview shows a pending state while recalculating.
**Error** Invalid combinations blocked with a reason. Monthly on the 31st must state what it does in February; the preview shows it.
**Desktop** Two columns: fields left, live preview right.
**Android** Fields stacked, preview in a collapsible section pinned near the save action.
**Overlays used** Date picker, confirm discard.

---

### S-20 Schedule (occurrences)
**Purpose** The generated occurrences of all recurring rules, and the place per-occurrence overrides happen.
**Old app source** `schedule/SchedulePage.tsx`, `ScheduleRow.tsx`, `lib/db/schedule.ts`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Occurrences grouped by date, each showing: rule name, occurrence date, status, whether it has an override, the override values (priority, date, notes), and whether it was auto-advanced by smart skip.
**Primary interactions** Complete, skip, reschedule a single occurrence. Add a note to an occurrence.
**Secondary interactions** Jump to the parent rule. Filter to a rule. Change the visible date range. Clear an override so the occurrence returns to rule defaults.
**Empty** No occurrences in range.
**Loading** Grouped list skeleton.
**Error** Standard. A failed override must not appear applied.
**Desktop** Grouped list with inline override controls, and a visual marker distinguishing overridden occurrences from clean ones.
**Android** Grouped list, override via a sheet.
**Overlays used** Override sheet, date picker, confirm.

---

### S-21 Calendar week
**Purpose** The week at a glance, with time blocks.
**Old app source** `calendar/WeeklyPage.tsx` (470 lines), `CalendarFilters.tsx`
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate. Holds its own scroll and week offset.
**Data displayed** Seven day columns, hour rows, tasks positioned by scheduled time and sized by estimate. All-day row for dated tasks without a time. Habits and routine indicators per day. Current time line. Week number and date range. Per-day totals (task count, scheduled hours).
**Primary interactions** Navigate weeks, drag to create a block, drag to move or resize a block, tap a block to open the task, complete from the block.
**Secondary interactions** Filter what appears (tasks, habits, recurring, focus sessions), switch first day of week, jump to today, switch to day view.
**Empty** An empty week still renders the grid. Never a blank screen.
**Loading** Grid frame first, blocks fade in.
**Error** Standard, with drag revert.
**Desktop** Full seven-column grid. Drag and drop. Hover previews.
**Android** **The old app already degrades to a single-day view on phones and that decision should carry over.** Seven columns is unusable at phone width. Swipe between days, with a compact week strip at the top for orientation. Landscape may show 3 days.
**Responsive** 7 columns on expanded, 3 on medium, 1 on compact.
**Overlays used** Task detail, block editor, filter sheet, date picker.

---

### S-22 Calendar month
**Purpose** The month at a glance, for pattern and load.
**Old app source** `calendar/MonthlyPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down or a mode of S-21.
**Data displayed** Month grid, per day: task count, completion indicator, priority-weighted density, habit completion dots, overdue markers. Selected day's task list. Month totals.
**Primary interactions** Navigate months, select a day, open a day's tasks, create a task on a day.
**Secondary interactions** Filter, jump to today, switch to week view, drag a task to another day.
**Empty** Empty month renders the grid.
**Loading** Grid renders, day content fills in.
**Error** Standard.
**Desktop** Full grid with room for 3 to 4 task titles per cell plus an overflow count. Selected day detail in a side panel.
**Android** Grid with dots or counts only, no titles. Tapping a day opens its list below the grid or in a sheet.
**Responsive** Cell content degrades from titles to counts to dots as width shrinks.
**Overlays used** Day detail sheet, task detail, task form.

---

### S-23 Heatmap
**Purpose** Year-scale consistency view.
**Old app source** `calendar/CalendarHeatmap.tsx`, `achievements/HeatmapGrid.tsx`, `lib/utils/heatmap.ts`
**CUT-STATUS** in scope
**Nav shape** Drill-down, also embedded as a component elsewhere.
**Data displayed** A cell per day for the last 12 months, intensity by completion count. Month and weekday labels. Total for the period, current streak, longest streak, best day. Selected day's detail.
**Primary interactions** Hover or tap a cell for its detail. Select a metric (tasks completed, habits completed, focus minutes).
**Secondary interactions** Change the period, jump to a date from a cell.
**Empty** A grid of empty cells with an explanation, not a blank.
**Loading** Grid skeleton.
**Error** Standard.
**Desktop** Full 53-week grid with hover tooltips.
**Android** Horizontally scrollable grid; a full year does not fit at phone width. Tap for a persistent detail readout rather than a tooltip, since there is no hover.
**Responsive** Cell size scales, scroll appears below a threshold.
**Overlays used** Cell detail tooltip (desktop) or inline readout (Android).

---

### S-24 Reminders
**Purpose** See and manage everything scheduled to notify.
**Old app source** `lib/notifications.ts`, `lib/native/localNotifications.ts`, `automation/CronTriggers.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down, likely within settings, but it needs its own screen.
**Data displayed** Every pending reminder: source (task, habit, scheduled trigger), title, fire time in local time, repeat pattern, and its OS registration status. Permission status for notifications.
**Primary interactions** Cancel a reminder, change its time, request permission, test a notification.
**Secondary interactions** Bulk cancel, filter by source.
**Empty** No reminders scheduled.
**Loading** List skeleton.
**Error** **Critical screen for error states.** Must clearly show: permission denied, exact-alarm permission missing on Android 13+, and a reminder that failed to register with the OS. Each with a specific remedy action, not a generic message.
**Desktop** **Windows delivers real native notifications, same promise as Android.** This screen must not carry any degraded-capability notice. List with inline time editing, and a test action that produces a real Windows toast. Windows-specific error states: notifications disabled at the OS level, Focus Assist or Do Not Disturb suppressing delivery, and the app not registered for notifications.
**Android** List plus permission prompts. Deep link to system notification settings when denied. A battery-optimisation warning if the OEM is known to kill scheduled alarms.
**Parity note** Both platforms promise the same thing: a reminder fires at its local time whether or not the app is open. Any platform gap discovered in the Phase 0 spike is a bug to fix, not a design to accommodate.
**Overlays used** Time picker, permission rationale dialog, confirm cancel.

---

# D. Projects, goals, sprints

### S-25 Projects
**Purpose** All projects, grouped by area.
**Old app source** `projects/ProjectsPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate.
**Data displayed** Per project: name, icon, colour, area, status (active, paused, completed, archived), task counts (total, open, completed), completion percentage, next milestone and its date, overdue count, last activity date. Grouped by area, with area names and colours.
**Primary interactions** Open a project, create a project, change status, drag between areas.
**Secondary interactions** Archive, delete, duplicate, filter by status, sort, switch between grid and list.
**Empty** No projects: explain areas and projects, offer a create action and a template.
**Loading** Card skeletons.
**Error** Standard. Deleting a project must state what happens to its tasks.
**Desktop** Card grid grouped by area, or a table. Hover reveals actions.
**Android** Card list. Overflow menu per card.
**Responsive** Grid columns reflow 3 to 2 to 1.
**Overlays used** Project form, area picker, confirm delete with task-count consequence.

---

### S-26 Project detail
**Purpose** One project's hub.
**Old app source** `projects/ProjectDashboard.tsx`, `ProjectNotes.tsx`, plus milestone and task views
**CUT-STATUS** in scope
**Nav shape** Drill-down. Deep-linkable. Holds its own tab state.
**Data displayed** Header: name, icon, colour, description, area, status, progress. Tabs or sections for: tasks (filtered to this project, with all S-07 view modes), milestones, notes, activity, and stats (burndown, completion over time, time logged vs estimated).
**Primary interactions** Everything from S-07 scoped to the project. Add and complete milestones. Edit project metadata. Add project notes.
**Secondary interactions** Apply a template into the project, archive, duplicate, export, set a project-level default for new tasks.
**Empty** A new project with no tasks: a prompt with a template option. Each tab has its own empty.
**Loading** Header from list data, tabs load on demand.
**Error** Standard, per tab.
**Desktop** Persistent header, tabs below, optional right rail for milestones and stats so they are visible alongside tasks.
**Android** Collapsing header on scroll, tab bar, one pane at a time.
**Overlays used** Project editor, milestone form, task detail, confirm dialogs.

---

### S-27 Areas
**Purpose** The top-level life buckets projects belong to.
**Old app source** `types.Area`, managed within projects
**CUT-STATUS** in scope
**Nav shape** Drill-down or a management section inside S-25.
**Data displayed** Per area: name, colour, description, project count, open task count.
**Primary interactions** Create, rename, recolour, reorder, delete.
**Secondary interactions** Filter everything to an area.
**Empty** No areas: explain the concept, note that projects can exist without one.
**Loading** Skeleton.
**Error** Deleting an area must state what happens to its projects (they are unassigned, not deleted).
**Desktop** Inline editable list.
**Android** List with an edit sheet.
**Overlays used** Area form, colour picker, confirm delete.

---

### S-28 Milestones
**Purpose** Dated checkpoints inside a project.
**Old app source** `types.Milestone`, `lib/db/milestones.ts`
**CUT-STATUS** in scope
**Nav shape** A section within S-26, plus a cross-project view.
**Data displayed** Per milestone: name, description, due date, status (upcoming, in progress, completed, missed), project, order, days remaining or overdue, linked task progress.
**Primary interactions** Create, edit, complete, reorder, delete.
**Secondary interactions** Cross-project view of all upcoming milestones. Link tasks to a milestone.
**Empty** No milestones in this project.
**Loading** Skeleton.
**Error** Standard.
**Desktop** Timeline strip or ordered list with dates.
**Android** Vertical ordered list with prominent dates and status.
**Overlays used** Milestone form, date picker, confirm delete.

---

### S-29 Goals
**Purpose** Quarterly OKRs above the project layer.
**Old app source** `goals/GoalsPage.tsx` (553 lines)
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate.
**Data displayed** Per goal: title, description, quarter, icon, colour, status (active, achieved, abandoned), overall progress derived from key results. Per key result: title, current value, target value, unit, progress percentage. Quarter selector. Count of linked tasks per goal.
**Primary interactions** Create a goal, add key results, update a key result's current value, mark a goal achieved or abandoned.
**Secondary interactions** Link a task to a goal, see linked tasks, change quarter, duplicate a goal into the next quarter, weekly check-in prompt.
**Empty** No goals for the quarter: explain OKRs briefly with a create action. Previous quarters may have goals; say so.
**Loading** Card skeletons.
**Error** Standard.
**Desktop** Card grid or list, key results expanded inline, progress updated with an inline stepper or slider.
**Android** Card list, key results collapsed by default, update via a sheet.
**Overlays used** Goal form, key result form, task linker, confirm.

---

### S-30 Sprints
**Purpose** Time-boxed batches of tasks.
**Old app source** `sprints/SprintsPage.tsx`, `BurndownChart.tsx`, `SprintVelocity.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Per sprint: name, goal, start and end dates, status (planning, active, completed), days remaining, committed tasks, completed tasks, total and completed story points, burndown chart, velocity vs previous sprints.
**Primary interactions** Create a sprint, add and remove tasks, start a sprint, complete a sprint, move incomplete tasks to the next sprint.
**Secondary interactions** Set story points, view velocity history, filter the backlog when adding.
**Empty** No sprints: explain the concept.
**Loading** Chart and list skeletons.
**Error** Standard. Completing a sprint with incomplete tasks must ask what happens to them.
**Desktop** Sprint list plus a detail pane with burndown and task list side by side.
**Android** Sprint list, detail as a route, burndown as a scrollable chart card.
**Overlays used** Sprint form, task picker, complete-sprint dialog with carryover choice.

---

### S-31 Weekly review
**Purpose** A structured end-of-week reflection and reset.
**Old app source** `weekly/WeeklyReviewPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down. Overlaps with the weekly ritual in S-05; the design should resolve whether these are one thing or two.
**Data displayed** The week's completed tasks, incomplete tasks, habit completion rate, focus minutes, mood average, goals progress, notes written, and a comparison to the previous week. A free-text reflection field. Carryover candidates.
**Primary interactions** Review each section, write a reflection, carry incomplete tasks forward, save the review.
**Secondary interactions** Change the week, export the review, see past reviews.
**Empty** A week with no activity still renders the structure.
**Loading** Section skeletons.
**Error** Per-section isolation.
**Desktop** Multi-column summary with the reflection field prominent.
**Android** Stacked sections, reflection at the end.
**Overlays used** Task picker, date picker.

---

### S-32 Dependency graph
**Purpose** Visualise blocked-by relationships between tasks.
**Old app source** `projects/DependencyGraph.tsx`
**CUT-STATUS** in scope (kept, cut list item 6)
**Nav shape** Drill-down from a project.
**Data displayed** Nodes for tasks, edges for blocking relations, status colouring, cycle detection warnings, critical path if computable.
**Primary interactions** Pan, zoom, select a node to open the task, create an edge by dragging between nodes.
**Secondary interactions** Filter to a project, auto-layout, highlight a chain.
**Empty** No dependencies defined.
**Loading** Graph skeleton or progressive render.
**Error** A cycle must be shown as an explicit warning, not a broken render.
**Desktop** Full interactive canvas, mouse pan and scroll zoom.
**Android** Pinch zoom, drag pan. Edge creation is difficult by touch; consider a list-based alternative for creating relations on Android.
**Overlays used** Task detail, node context menu.

---

### S-33 Gantt roadmap
**Purpose** Project timeline bars across a date range.
**Old app source** `projects/GanttRoadmap.tsx`
**CUT-STATUS** in scope (kept, cut list item 7)
**Nav shape** Drill-down.
**Data displayed** Rows per project or milestone, bars spanning start to due dates, today line, dependencies if shown, progress fill per bar.
**Primary interactions** Pan the timeline, change the scale (week, month, quarter), drag a bar to reschedule, resize a bar.
**Secondary interactions** Filter, group by area, collapse project rows.
**Empty** No dated items to plot.
**Loading** Row skeletons.
**Error** Standard with drag revert.
**Desktop** Full timeline with horizontal scroll and a frozen label column.
**Android** Horizontal scroll with a frozen label column; readability at phone width is the core design risk here.
**Overlays used** Task detail, scale menu.

---

### S-34 Project templates
**Purpose** Prebuilt project structures.
**Old app source** `projects/ProjectTemplates.tsx`
**CUT-STATUS** in scope
**Nav shape** Overlay or drill-down from S-25.
**Data displayed** Template name, description, the tasks and milestones it creates, estimated duration.
**Primary interactions** Preview, apply (asking for a name, start date and area).
**Secondary interactions** Create a template from an existing project.
**Empty** Built-ins always present.
**Loading** Skeleton.
**Error** Application is transactional; report as a whole.
**Desktop** Grid with a preview pane.
**Android** List with a preview sheet.
**Overlays used** Apply dialog, preview sheet.

---

### S-35 Student mode
**Purpose** A study-oriented lens: subjects, assignments, exams.
**Old app source** `student/StudentMode.tsx`
**CUT-STATUS** **merged** (cut list item 14). Delivered as a built-in project template, not a separate screen. The content below is the brief for that template: which sections, custom fields and views it creates. No standalone S-35 reference image is needed; the template picker entry and the resulting project are designed instead.
**Nav shape** Drill-down.
**Data displayed** Subjects, assignments with due dates, exams with countdowns, study session totals per subject, grade tracking if present.
**Primary interactions** Add a subject, add an assignment, log study time, mark done.
**Secondary interactions** Link to projects and tasks, see a study heatmap.
**Empty** Not set up yet: offer the setup.
**Loading** Skeleton.
**Error** Standard.
**Desktop** Multi-column subject cards.
**Android** Stacked subject list.
**Overlays used** Subject form, assignment form.

---

# E. Habits, routine, wellness, focus

### S-36 Habits
**Purpose** The daily habit surface.
**Old app source** `habits/HabitsPage.tsx` (565 lines), `StreakCalendar.tsx`, `HabitStacking.tsx`, `HabitPacks.tsx`
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate.
**Data displayed** Per habit: name, icon, colour, frequency (daily or weekly), target days, today's completion state, current streak, longest streak, completion rate over a window, a mini calendar or last-7-days strip, shields available, whether it is in an active challenge, its reminder time. Screen level: today's overall habit completion, total active streaks, archived habit count.
**Primary interactions** Check off a habit for today, uncheck, check off for a past date, skip with a reason, create a habit, edit a habit.
**Secondary interactions** Archive and unarchive, reorder, use a shield, start a challenge, add from a habit pack, set up stacking (habit B after habit A), set a reminder time.
**Empty** No habits: explain habits with pack suggestions rather than a bare create button.
**Loading** Card skeletons.
**Error** A failed check-off must not show as checked. Optimistic UI must revert visibly.
**Desktop** Grid or list of habit cards with the week strip visible. Click to toggle. Hover for detail.
**Android** List of habit rows, large tap target for the toggle, swipe for skip or shield. Week strip compressed.
**Responsive** Card grid reflows; the calendar strip shortens from 30 days to 7 days as width shrinks.
**Overlays used** Habit form, skip reason dialog, shield confirm, challenge form, pack picker, date picker for backfill.

---

### S-37 Habit detail and analytics
**Purpose** One habit's history and statistics.
**Old app source** `habits/HabitAnalytics.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Full completion calendar (year heatmap), current and longest streak, completion rate by week and month, best day of week, total completions, skip history with reasons, challenge history, shields used.
**Primary interactions** Backfill or remove a completion on any past date, edit the habit.
**Secondary interactions** Archive, delete, export this habit's history.
**Empty** A new habit with no history: show the calendar empty with an explanation.
**Loading** Chart skeletons.
**Error** Standard.
**Desktop** Multi-column stats with a large calendar.
**Android** Stacked, calendar scrollable horizontally.
**Overlays used** Confirm delete, date detail.

---

### S-38 Habit challenges
**Purpose** Time-boxed commitments on a habit, such as 30 days.
**Old app source** `habits/HabitChallengePanel.tsx`
**CUT-STATUS** in scope
**Nav shape** Section within S-36 or a drill-down.
**Data displayed** Per challenge: habit, title, target days, start and end dates, days completed, days remaining, status (active, completed, failed), progress ring.
**Primary interactions** Start a challenge, abandon, see progress.
**Secondary interactions** History of past challenges.
**Empty** No active challenge: offer to start one.
**Loading** Skeleton.
**Error** Standard.
**Desktop** Card with a progress ring and a day grid.
**Android** Same, stacked.
**Overlays used** Challenge form, confirm abandon.

---

### S-39 Routine tracker
**Purpose** A simple daily checklist with counters, separate from habits.
**Old app source** `routine/RoutinePage.tsx` (400 lines), `dashboard/RoutineMiniWidget.tsx`
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate, or a section of Today.
**Data displayed** Per item: name, icon, colour, type (check or counter), today's value, target, order. Screen level: today's overall completion, a multi-day history strip showing the last N days per item.
**Primary interactions** Check an item, increment and decrement a counter, edit today's value.
**Secondary interactions** Create, edit, reorder, archive an item. Navigate to a past date and edit it. See the history grid.
**Empty** No routine items: explain the difference from habits and offer a create action.
**Loading** Row skeletons.
**Error** A failed increment reverts visibly.
**Desktop** Table-like grid: items as rows, last 7 to 14 days as columns, today emphasised.
**Android** Today-focused list with large increment controls; the history grid is a separate scrollable view or a horizontal scroll.
**Responsive** History columns shrink from 14 to 7 to 1 (today only).
**Overlays used** Item form, date picker, confirm archive.

---

### S-40 Wellness hub
**Purpose** The entry point for mood, sleep, gratitude, water and steps.
**Old app source** `wellness/WellnessPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down, containing sub-sections S-41 to S-44.
**Data displayed** Today's mood, last night's sleep, today's water and steps against goals, today's gratitude entry state, a burnout indicator, and a 7-day trend for each.
**Primary interactions** Log each metric for today from the hub without drilling in.
**Secondary interactions** Drill into any metric's history.
**Empty** Nothing logged today: each card shows its own log prompt.
**Loading** Card skeletons.
**Error** Per-card isolation.
**Desktop** Card grid, all metrics visible at once.
**Android** Stacked cards, today's logging actions above the fold.
**Overlays used** Each metric's logging sheet.

---

### S-41 Mood tracker
**Old app source** `wellness/MoodTracker.tsx`
**CUT-STATUS** in scope
**Data displayed** 5-level mood scale, today's entry, an optional note, a 30-day mood chart, mood average, correlation with task completion (feeds S-58).
**Primary interactions** Log or change today's mood, add a note, log for a past date.
**Secondary interactions** See history, export.
**Empty** No mood logged today.
**Error** One entry per day is enforced by a unique constraint; logging again edits rather than duplicates. The UI must reflect editing, not adding.
**Desktop** Inline scale selector plus chart.
**Android** Large tappable mood selector, chart below.
**Overlays used** Note input sheet, date picker.

---

### S-42 Sleep tracker
**Old app source** `wellness/SleepTracker.tsx`
**CUT-STATUS** in scope
**Data displayed** Bedtime, wake time, computed duration, quality 1 to 5, notes, a 30-day duration chart, average duration, consistency.
**Primary interactions** Log last night, edit an entry, log a past night.
**Secondary interactions** Set a sleep goal, see history.
**Empty** Last night not logged.
**Error** A wake time before bedtime must be handled as crossing midnight, not rejected. This is a real correctness case.
**Desktop** Time inputs side by side with the computed duration live.
**Android** Time picker wheels, duration shown prominently.
**Overlays used** Time pickers, date picker.

---

### S-43 Gratitude journal
**Old app source** `wellness/GratitudeJournal.tsx`
**CUT-STATUS** in scope
**Data displayed** Today's entries (typically three), past entries by date, entry count and streak.
**Primary interactions** Add entries for today, navigate dates, edit past entries.
**Secondary interactions** Search, random past entry.
**Empty** Nothing written today, with a prompt.
**Error** Standard.
**Desktop** Multi-line inputs with the date navigator in a rail.
**Android** Stacked inputs, date navigation in the header.
**Overlays used** Date picker.

---

### S-44 Water and steps
**Old app source** `wellness/WaterStepTracker.tsx`
**CUT-STATUS** in scope
**Data displayed** Today's water count against a goal, today's steps against a goal, progress rings, 7-day bars.
**Primary interactions** Increment water, enter steps manually.
**Secondary interactions** Set goals, edit past days.
**Empty** Zero state shows the goal and an empty ring.
**Error** Standard.
**Desktop** Side-by-side rings with increment buttons.
**Android** Large increment targets, rings prominent.
**Note** No health-platform integration is assumed. Steps are manual entry. If automatic step counting is wanted on Android that is a new decision with permission implications.
**Overlays used** Goal setting sheet.

---

### S-45 Weekly wellbeing report
**Old app source** `wellness/WeeklyWellbeingReport.tsx`, `BurnoutIndicator.tsx`
**CUT-STATUS** in scope
**Data displayed** Week's mood trend, sleep totals and consistency, water and step averages, a burnout risk indicator derived from workload vs rest, and a comparison to the previous week.
**Primary interactions** Change the week, read the summary.
**Secondary interactions** Export, jump to a metric's detail.
**Empty** Insufficient data for the week: say what is missing rather than showing a misleading zero.
**Error** Standard.
**Desktop** Multi-column report.
**Android** Stacked cards.
**Overlays used** Week picker.

---

### S-46 Focus hub
**Purpose** The pomodoro timer and its surrounding context.
**Old app source** `focus/FocusPage.tsx` (390 lines), `PomodoroTimer.tsx`, `AmbientSounds.tsx`, `BreathingTimer.tsx`, `FocusHistory.tsx`, `FocusStreaks.tsx`, `PomodoroStats.tsx`, `ScheduledFocusBlocks.tsx`
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate. The timer must keep running when navigating away, which is a routing and lifecycle requirement.
**Data displayed** Timer state (work, short break, long break), remaining time, cycle count in the current set, the selected task, today's focus minutes against the daily goal, session history for today, current focus streak, ambient sound selection and volume, configured durations.
**Primary interactions** Start, pause, resume, stop, skip to break, select a task, change durations.
**Secondary interactions** Choose an ambient sound, start a breathing exercise, view history and stats, schedule a focus block.
**Empty** No sessions today: the timer is the empty state; history shows a prompt.
**Loading** Minimal; the timer must be instant.
**Error** **A timer that loses its state is a critical failure.** The design must account for: app backgrounded on Android, app closed, device sleep on Windows, and a session in progress at midnight (which day does it count for). Timer state must be persisted, not held only in memory.
**Desktop** Large timer, task selector and stats visible alongside. **Single window for v1**, so there is no detached timer window. The timer keeps running while the window is minimised, and out-of-app presence comes from native Windows notifications at phase transitions, matching Android. A taskbar progress or badge indication is optional polish, not the mechanism.
**Android** Full-screen timer. **Must run as a foreground service with a persistent notification showing remaining time and offering pause and stop**, otherwise Android will kill it. Screen-on option.
**Overlays used** Task picker, duration settings sheet, sound picker, session complete celebration.

---

### S-47 Floating focus widget
**Purpose** Timer visibility and control from any screen.
**Old app source** `pomodoro/PomodoroWidget.tsx`
**CUT-STATUS** in scope
**Nav shape** Persistent overlay, present on every screen while a session is active.
**Data displayed** Remaining time, phase, the task name, compact controls.
**Primary interactions** Pause, resume, stop, expand to S-46.
**Secondary interactions** Move or collapse the widget.
**Empty** Hidden entirely when no session is active.
**Error** If the timer state is lost, the widget must show a recovery state, not a wrong time.
**Desktop** A small anchored panel, positionable, never covering primary actions.
**Android** A compact FAB-adjacent pill. **Must not overlap the bottom navigation or other FABs.** The old app has a fix commit for exactly this collision; the design must resolve it deliberately.
**Overlays used** This is an overlay.

---

### S-48 Focus history and stats
**Old app source** `focus/FocusHistory.tsx`, `PomodoroStats.tsx`, `FocusStreaks.tsx`
**CUT-STATUS** in scope
**Data displayed** Sessions list (task, duration, completion time, sound used), daily and weekly totals, focus streak, best focus day, minutes by task and by project, estimate accuracy.
**Primary interactions** Filter by date range and task, delete a session.
**Secondary interactions** Export.
**Empty** No sessions yet.
**Error** Standard.
**Desktop** Table plus charts.
**Android** List plus stacked charts.
**Overlays used** Range picker, confirm delete.

---

### S-49 Ambient sound and binaural
**Old app source** `focus/AmbientSounds.tsx`, `focus/BinauralBeats.tsx`
**CUT-STATUS** in scope, ambient sounds and binaural beats both (cut list item 8)
**Data displayed** Available sounds, current selection, volume, playing state.
**Primary interactions** Select, play, stop, adjust volume.
**Secondary interactions** Mix multiple sounds, set a default.
**Empty** None selected.
**Error** Audio that fails to load or a device with audio unavailable must degrade silently with a notice, not break the timer.
**Desktop** Inline selector within S-46.
**Android** Sheet. Audio must survive backgrounding alongside the foreground service.
**Overlays used** Sound picker sheet.

---

### S-50 Distraction blocker
**Old app source** `focus/DistractionBlocker.tsx`
**CUT-STATUS** in scope (kept, cut list item 10). Real enforcement per platform is a Phase 0 spike; the UI must state honestly what it can block on the current platform
**Data displayed** A blocklist, an active state, time remaining.
**Note for design** If kept, what it can actually do on each platform must be decided first. On Android this requires accessibility or usage-access permissions. On Windows it is closer to feasible. Do not design a promise the app cannot keep.

---

# F. Notes and reading

### S-51 Notes
**Purpose** All notes, browsable and searchable.
**Old app source** `notes/NotesPage.tsx` (763 lines), `NoteFoldersPanel.tsx`
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate.
**Data displayed** Per note: title, icon, colour, excerpt, tags, word count, updated date, pin state, folder, linked task count. Screen level: folder tree, tag filter, sort order, total count.
**Primary interactions** Open a note, create a note, search, filter by folder or tag, pin.
**Secondary interactions** Move between folders, duplicate, delete, sort by updated, created or title, switch between grid and list.
**Empty** No notes: explain with a create action. An empty folder is distinct from no notes at all.
**Loading** Card or row skeletons.
**Error** Standard.
**Desktop** Three-pane potential: folder tree, note list, note preview or editor. This is the screen that most benefits from desktop width.
**Android** Folder tree in a drawer, note list as the main surface, editor as a route.
**Responsive** Three panes to two to one as width shrinks.
**Overlays used** Folder picker, tag picker, confirm delete, new note menu.

---

### S-52 Note editor
**Purpose** Write and structure a note.
**Old app source** `notes/BlockEditor.tsx`, `EmbedBlock.tsx`, `ui/MarkdownRenderer.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down or the third pane on desktop. Deep-linkable.
**Data displayed** Title, icon, body content, tags, word count, created and updated timestamps, linked tasks, backlinks (notes that reference this one), version count.
**Primary interactions** Edit the body with block-level formatting (headings, lists, checklists, quotes, code, dividers), edit the title, add tags, autosave.
**Secondary interactions** Insert a task link, insert an embed, view version history, restore a version, duplicate, delete, export, pin, change icon and colour.
**Empty** A new empty note with a focused title field and a placeholder body.
**Loading** Editor skeleton; content must not flash.
**Error** **Unsaved content is the highest-stakes error case in the app.** A failed save must be visible, must retain the content in memory, and must offer a retry. Never a silent loss.
**Desktop** Full editor with a formatting toolbar or bubble menu, keyboard shortcuts, wide comfortable measure.
**Android** Editor with a formatting toolbar docked above the keyboard. Selection handles and text input must be tested carefully; this is where Flutter mobile text editing needs the most attention.
**Overlays used** Formatting bubble menu, link picker, version history, confirm delete, unsaved changes dialog, icon picker.

---

### S-53 Note folders
**Old app source** `notes/NoteFoldersPanel.tsx`
**CUT-STATUS** in scope
**Data displayed** Nested folder tree with names, icons, colours, note counts per folder, expand and collapse state.
**Primary interactions** Create, rename, nest, reorder, delete a folder. Move notes into a folder by drag.
**Secondary interactions** Collapse all, colour a folder.
**Empty** No folders: notes live at the root.
**Error** Deleting a folder must state what happens to its notes (moved to root, not deleted). Nesting cycles must be prevented.
**Desktop** Tree in a persistent side panel, drag to nest and reorder.
**Android** Tree in a drawer, move via a picker rather than drag.
**Overlays used** Folder form, move picker, confirm delete.

---

### S-54 Note version history
**Old app source** `types.NoteVersion`, `lib/db/noteVersions.ts`
**CUT-STATUS** in scope
**Data displayed** A list of saved versions with timestamps and titles, a preview of the selected version, and ideally a diff against current.
**Primary interactions** Preview a version, restore a version.
**Secondary interactions** Delete a version, compare two versions.
**Empty** No versions saved yet.
**Error** Restoring must be confirmed and must itself create a version of the pre-restore state so it is reversible.
**Desktop** Side-by-side current and selected version.
**Android** Version list then a full-screen preview.
**Overlays used** Confirm restore.

---

### S-55 Whiteboard
**Old app source** `notes/Whiteboard.tsx`
**CUT-STATUS** in scope (kept, cut list item 3)
**Data displayed** A freeform canvas with shapes, text and drawings.
**Note for design** If kept, this is a significant build in Flutter (custom painting, gesture handling, undo stack, serialisation). It should be scoped explicitly before any reference image is made.

---

### S-56 Knowledge graph
**Old app source** `notes/KnowledgeGraph.tsx`
**CUT-STATUS** in scope (kept, cut list item 5)
**Data displayed** Nodes for notes and tasks, edges for links and backlinks, clustering by tag or folder.
**Primary interactions** Pan, zoom, select a node to open it.
**Note for design** Same caution as S-32. Touch interaction on a force-directed graph is the hard part.

---

### S-57 Reading list
**Old app source** `reading/ReadingPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Per item: title, URL, notes, tags, status (to read, reading, read, abandoned), priority, estimated minutes, added date. Screen level: counts per status, total estimated reading time in the queue.
**Primary interactions** Add an item, change status, open the URL, edit notes, delete.
**Secondary interactions** Filter by status, priority and tag, sort, mark as read with a rating, convert to a task.
**Empty** Nothing in the list: explain with a create action.
**Loading** List skeleton.
**Error** Standard. An invalid URL should be accepted and flagged, not rejected.
**Desktop** List or board grouped by status, with an inline detail panel.
**Android** List with status chips, swipe to change status.
**Overlays used** Item form, status menu, confirm delete.

---

# G. Finance

All finance screens share a currency context and must display amounts consistently. Money is integer minor units internally; the design must specify how amounts are formatted, including negative values, large values and the abbreviated forms the old app used.

> ### Binding rule: money records are immutable
>
> `transactions`, `transfers`, `savings_contributions` and `debt_repayments` are append-only ledger facts. **No finance screen may mutate a money-bearing field in place.** Money-bearing means amount, type, account, from/to account, charges, charges account and date.
>
> Three distinct operations replace naive edit and delete. The design must make them distinguishable:
>
> | User sees | Actually does | When |
> |---|---|---|
> | **Edit** | **Correct**: writes a new row superseding the original, which is retained in history | The record was wrong when entered |
> | **Reverse** | Writes a linked reversing entry. Both rows stay visible and both count | The event really happened and was then undone: refund, return, bounced transfer |
> | **Delete** | **Void**: marks the row void. Excluded from all computation, retained in the audit view | The record should never have existed: duplicate, test entry |
>
> Category, description, tags and receipts are **not** money-bearing and are freely editable. A bulk recategorise creates no supersession rows.
>
> Reverse needs its own action in the UI, separate from Edit and Delete, on transactions, transfers and repayments.
>
> Full specification, schema columns and required tests: `04-SYNC-READINESS.md` section 6.1.

### S-58 Finance dashboard
**Old app source** `finance/FinanceDashboard.tsx`
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate.
**Data displayed** Total net worth across accounts, per-account balances, this month's income and expense totals and net, spending by category for the month, budget status per category with over-limit alerts, recent transactions, upcoming or unsettled debts, savings goal progress, month-over-month comparison, selected currency.
**Primary interactions** Add a transaction, switch currency, drill into any section.
**Secondary interactions** Change the month, export finance data, dismiss an alert.
**Empty** No accounts or transactions: a setup prompt that leads to account creation, since nothing else works without an account.
**Loading** Card skeletons. Balance figures must not flash a wrong value; show a skeleton rather than a zero.
**Error** **A balance that fails to compute must never render as zero.** It must render as an explicit error. Showing a false zero balance is worse than showing nothing.
**Desktop** Multi-column dashboard, charts and lists side by side.
**Android** Stacked, net worth and quick-add above the fold.
**Overlays used** Transaction form, currency picker, month picker, alert detail.

---

### S-59 Transactions
**Old app source** `finance/TransactionsPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Per transaction: amount, type (income or expense), account, category with icon and colour, date, description, tags, receipt indicator. Screen level: filtered totals (income, expense, net), count, active filters, date range.
**Primary interactions** Add, correct (shown as Edit), reverse, void (shown as Delete). Filter by date range, account, category, type, tag. Search by description.
**Secondary interactions** Bulk void, bulk recategorise (no supersession rows created), export the filtered set, group by day, week, month or category, open the audit view.
**Ledger states to design** A row that has been corrected carries an "edited" indicator with access to its history. Superseded and voided rows do **not** appear in the default list; they live in a history or audit view. A reversal pair appears as two visible linked rows.
**Empty** No transactions, and separately no transactions matching the filters.
**Loading** Row skeletons.
**Error** Standard. A void or correction is one transaction and is reported as a whole.
**Desktop** Table with sortable columns, running totals, inline edit.
**Android** Grouped list by date with a running daily total. Swipe to edit or delete.
**Responsive** Table to grouped list below expanded.
**Overlays used** Transaction form, filter sheet, date range picker, confirm delete.

---

### S-60 Transaction form
**Old app source** `finance/TransactionForm.tsx`
**CUT-STATUS** in scope
**Nav shape** Modal on desktop, sheet or route on Android.
**Data displayed** Amount with a numeric keypad, type toggle, account picker showing current balances, category picker with icons, date, description, tags, receipt attachment. A preview of the resulting account balance.
**Primary interactions** Enter the amount, pick type, account and category, set the date, save, save and add another.
**Secondary interactions** Attach a receipt from camera or file, apply a recent or frequent category shortcut, duplicate a recent transaction.
**Edit mode is a correction.** The form has two distinct behaviours and they must look different:
- Changing only annotation fields (description, tags, category, receipt) edits in place. No history entry, no indicator.
- Changing any money-bearing field (amount, type, account, date) writes a correction. The form must say so plainly: the original is kept and visible in history, not overwritten. A user correcting a typo should understand that nothing was destroyed.

**Empty** Not applicable.
**Loading** Only for pickers.
**Error** Amount validation (zero, negative, non-numeric, too many decimal places for the currency). Missing account or category blocks save with a stated reason. Currency decimal handling must be explicit.
**Desktop** Modal, keyboard entry, Tab order optimised for speed, Enter saves.
**Android** **A custom numeric keypad rather than the system keyboard is worth considering**, since amount entry is the most repeated action in the module. Camera access for receipts.
**Overlays used** Account picker, category picker, date picker, camera or file picker, tag picker.

---

### S-61 Accounts
**Old app source** `finance/AccountsPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Per account: name, type (cash or digital), icon, colour, current balance, opening balance, currency, transaction count, last activity. Total across accounts.
**Primary interactions** Create, edit, delete an account. Adjust the opening balance. View an account's transactions.
**Secondary interactions** Reorder, archive, reconcile (compare computed balance to a stated real balance).
**Empty** No accounts: this blocks the whole module, so the empty state must be a strong setup call to action.
**Loading** Card skeletons.
**Error** **Deleting an account with transactions must be refused or require reassignment**, never silently orphan them. The dialog must state the transaction count and offer a destination.
**Desktop** Card grid with balances prominent.
**Android** Card list.
**Overlays used** Account form, confirm delete with reassignment, currency picker.

---

### S-62 Transfers
**Old app source** `finance/TransfersPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Per transfer: from account, to account, amount, date, description, charges amount and which account bears them. Screen level: transfer history, filters.
**Primary interactions** Create a transfer, edit, delete.
**Secondary interactions** Filter by account and date range.
**Empty** No transfers yet.
**Error** Same account for from and to must be blocked. Insufficient balance behaviour must be decided: warn or block. A transfer touches up to three accounts and must be one transaction.
**Desktop** Table plus a form panel.
**Android** List plus a form sheet.
**Overlays used** Transfer form, account pickers, confirm delete.

---

### S-63 Budgets
**Old app source** `finance/BudgetsPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Per category budget: category, monthly limit, spent this month, remaining, percentage used, a progress bar with an over-limit state, and the trend against previous months. **Note: the new schema adds a real month period, which the old app lacked. The design must show which month a budget applies to and how it rolls over.** Screen level: total budgeted, total spent, overall status, month selector.
**Primary interactions** Set or change a limit per category, remove a budget, change the month.
**Secondary interactions** Copy last month's budgets forward, see the history for a category, set an alert threshold.
**Empty** No budgets set: explain with a suggestion based on past spending.
**Loading** Row skeletons.
**Error** Standard.
**Desktop** Table of categories with inline limit editing and progress bars.
**Android** List of category cards with progress rings or bars.
**Overlays used** Limit editor, month picker, copy-forward confirm.

---

### S-64 Savings goals
**Old app source** `finance/SavingsGoalsPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Per goal: name, emoji, target amount, saved amount, progress percentage, target date, days remaining, required monthly rate to hit the target, contribution history.
**Primary interactions** Create a goal, contribute (which deducts from a chosen account), withdraw, edit, delete, mark achieved.
**Secondary interactions** See contribution history, set a recurring contribution reminder.
**Empty** No goals: explain with a create action.
**Loading** Card skeletons.
**Error** **A contribution must be one transaction that both records the contribution and adjusts the account.** The old app's bug here was a silent balance corruption; the UI must confirm both sides succeeded. Contributing more than the account holds must be warned about.
**Desktop** Card grid with progress rings.
**Android** Card list.
**Overlays used** Contribution form with account picker, goal form, confirm delete.

---

### S-65 Debts and loans
**Old app source** `finance/DebtsPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Two groups: money you loaned out, money you borrowed. Per debt: person name, original amount, remaining, date, description, settled state, repayment count, progress. Screen level: total owed to you, total you owe, net position.
**Primary interactions** Add a debt, record a repayment, edit, delete, mark settled.
**Secondary interactions** Filter to settled or unsettled, sort by amount or age, send a reminder note (local only).
**Empty** No debts in either direction, with the two groups still shown as structure.
**Loading** Card skeletons.
**Error** A repayment exceeding the remaining must be blocked or explicitly handled as an overpayment. Remaining must never go negative.
**Desktop** Two columns for the two directions, cards with progress.
**Android** Tabbed or sectioned list.
**Overlays used** Debt form, repayment form with optional account, confirm delete.

---

### S-66 Debt detail
**Purpose** One debt's repayment history.
**CUT-STATUS** in scope
**Data displayed** The debt's details, every repayment with amount, date, note and source account, remaining after each, and a progress timeline.
**Primary interactions** Add a repayment, correct one, reverse one (a repayment that bounced), void one, settle.
**Secondary interactions** Export the history, view voided and superseded entries.
**Empty** No repayments yet.
**Error** Voiding a repayment recomputes remaining from the surviving repayments. **It never mutates a stored remaining**, because remaining is a derived value (Class 3).
**Desktop** Detail panel with a repayment table.
**Android** Route with a repayment list.
**Overlays used** Repayment form, confirm delete.

---

### S-67 Receipt vault
**Old app source** `finance/ReceiptVaultPage.tsx`
**CUT-STATUS** in scope
**Data displayed** A grid of receipt images with their linked transaction's amount, date, category and description. Filters by date and category. Total storage used.
**Primary interactions** View a receipt full size, attach a receipt to a transaction, delete a receipt.
**Secondary interactions** Filter, search by linked transaction, export all receipts.
**Empty** No receipts stored.
**Loading** Image placeholders with correct aspect ratios so the grid does not jump.
**Error** A missing file (the row exists but the file is gone) must show a broken-receipt state with a repair or remove action. This is a real case now that files live outside the database.
**Storage** **App-managed internal storage on both platforms.** The user does not choose where receipts are kept and does not browse to them. Export is the only path out, so the screen must make export prominent.
**Desktop** Image grid with a lightbox viewer. Add via a file picker that copies the file into app storage. No user-visible file paths.
**Android** Image grid, full-screen viewer with pinch zoom, camera capture as a primary add path, copying into app storage.
**Overlays used** Image viewer, camera or file picker, confirm delete.

---

### S-68 Statements
**Old app source** `finance/StatementsPage.tsx`
**CUT-STATUS** in scope
**Data displayed** A month-by-month statement: opening balance, all transactions in order, closing balance, totals by category, totals by account. Month and account selectors.
**Primary interactions** Select a month and account, read the statement.
**Secondary interactions** Export the statement, print (desktop), compare months, open the audit view.
**Ledger integrity** A statement reflects a specific month. Corrections made later are visible as corrections, and voided rows are reachable from the audit view, so a discrepancy against a real bank statement can always be traced. This screen is the natural home for the audit view of superseded and voided records.
**Empty** No transactions in the selected month.
**Loading** Statement skeleton.
**Error** Standard, with the same no-false-zero rule as S-58.
**Desktop** Print-friendly layout, wide table.
**Android** Compact list with a sticky running balance.
**Overlays used** Month picker, account picker, export options.

---

### S-69 Finance analytics
**Old app source** `finance/FinanceAnalyticsPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Spending by category over time, income vs expense trend, top categories, top merchants or descriptions, daily spend pattern, month comparison, savings rate, projected month-end spend.
**Primary interactions** Change the period, change the metric, drill into a category.
**Secondary interactions** Export, compare periods.
**Empty** Insufficient data for meaningful analytics: say so rather than showing empty charts.
**Loading** Chart skeletons with correct dimensions.
**Error** Per-chart isolation.
**Desktop** Multi-chart grid.
**Android** Stacked charts, horizontally scrollable where needed.
**Overlays used** Period picker, category drill-down.

---

# H. Character, gamification, achievements

### S-70 Character
**Old app source** `rpg/CharacterPage.tsx`, `RpgShared.tsx`, `lib/db/rpg.ts`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Overall level and XP with progress to the next level. Five stats (strength, intelligence, discipline, wisdom, focus), each with its own level, current XP and progress. Hard mode state: enabled, lives remaining, clean-day streak. Recent XP gains with their sources. Active season summary. Card count. Badge count.
**Primary interactions** Toggle hard mode, view stat detail, navigate to cards, program and seasons.
**Secondary interactions** See the XP history log, understand what awards each stat.
**Empty** A new character at level 1 with zero stats; this should feel like a beginning, not an empty screen.
**Loading** Skeleton.
**Error** Standard.
**Desktop** Character sheet layout, stats and progress visible together.
**Android** Stacked, level and stats above the fold.
**Overlays used** Hard mode confirm (explaining the penalty), stat detail sheet.

---

### S-71 Card collection
**Old app source** `rpg/CollectionPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Every card in the catalog, owned and unowned. Per card: name, art or icon, rarity, description, unlock condition, earned date if owned. Collection progress by rarity.
**Primary interactions** Browse, filter by rarity and owned state, view a card's detail.
**Secondary interactions** See the unlock hint for an unowned card.
**Empty** Nothing owned yet: unowned cards still show as locked silhouettes, so the screen is never blank.
**Loading** Card grid skeleton.
**Error** Standard.
**Desktop** Grid with hover detail.
**Android** Grid, tap for a detail sheet.
**Overlays used** Card detail, new card reveal animation (see S-74).

---

### S-72 66-Day Reset program
**Old app source** `rpg/ProgramPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Program title, start date, current day number out of 66, a 66-cell grid showing checked-in days, days missed, current streak within the program, notes per checked-in day.
**Primary interactions** Check in for today with an optional note, start a program, reset a program.
**Secondary interactions** View or edit a past day's note, see program history.
**Empty** No program started: explain the concept with a start action.
**Loading** Grid skeleton.
**Error** Checking in twice on the same day must be idempotent, not an error or a duplicate.
**Desktop** Full 66-cell grid visible at once.
**Android** Grid that fits at phone width, or scrolls.
**Overlays used** Check-in sheet with note, confirm reset (which is destructive).

---

### S-73 Seasons
**Old app source** `rpg/SeasonsPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Active season: number, start and end dates, days remaining, XP earned, tasks completed, rival XP (your best previous season), the gap to beat it, projected finish. Past seasons: number, dates, XP, rank earned (Bronze through Legend).
**Primary interactions** View the active season, view history.
**Secondary interactions** Understand rank thresholds.
**Empty** No seasons yet, or a first season with no rival to beat (which must read as encouraging, not as a missing value).
**Loading** Skeleton.
**Error** Standard.
**Desktop** Active season hero plus a history table.
**Android** Active season card plus a history list.
**Overlays used** Season detail, rank explanation.

---

### S-74 Achievements and badges
**Old app source** `streaks/StreaksPage.tsx`, `BadgeGrid.tsx`, `lib/gamification.ts`
**CUT-STATUS** in scope
**Data displayed** All 50+ badges, earned and unearned, each with name, description, emoji, tier (bronze, silver, gold, diamond), and earned date. Progress toward unearned badges where measurable. Counts by tier. Overall completion percentage.
**Primary interactions** Browse, filter by tier and earned state.
**Secondary interactions** See the exact condition for an unearned badge.
**Empty** None earned: unearned badges still render, so never blank.
**Loading** Grid skeleton.
**Error** Standard.
**Desktop** Grid with hover detail.
**Android** Grid, tap for detail.
**Overlays used** Badge detail, badge earned celebration.

---

### S-75 Celebration overlay
**Old app source** `gamification/CelebrationOverlay.tsx`
**CUT-STATUS** in scope
**Nav shape** Global overlay triggered by events.
**Data displayed** The triggering event: XP gained, level up with the new level, badge earned with its art, card unlocked, streak milestone, combo milestone, challenge completed, season ended with a rank.
**Primary interactions** Dismiss. Optionally navigate to the relevant screen.
**Secondary interactions** Disable celebrations in settings, which must be honoured.
**Empty** Not applicable.
**Error** Must never block input. If the overlay fails it must auto-dismiss rather than trapping the user.
**Desktop** Centred, auto-dismissing, non-blocking of background scroll.
**Android** Full-width, must not conflict with the focus widget or navigation.
**Note** Multiple celebrations can trigger at once (a task completion causing XP, a level up, a badge and a card). **Queueing behaviour must be designed explicitly**, not left to chance.

---

### S-76 Personal records and yearly wrapped
**Old app source** `gamification/PersonalRecords.tsx`, `YearlyWrapped.tsx`, `ProductivitySeasons.tsx`
**CUT-STATUS** in scope
**Data displayed** Records: most tasks in a day, longest streak, most focus minutes in a day and week, most productive day of week and hour, best month. Yearly wrapped: a year in review summary with totals and highlights.
**Primary interactions** Browse, change the year.
**Secondary interactions** Export or share the wrapped summary.
**Empty** Insufficient history: say what is needed rather than showing zeros.
**Loading** Skeleton.
**Error** Standard.
**Desktop** Stat card grid; wrapped as a scrollable story layout.
**Android** Stacked cards; wrapped as a full-screen paged story.
**Overlays used** Year picker, share sheet.

---

# I. Insight and automation

### S-77 Analytics
**Old app source** `analytics/AnalyticsPage.tsx` (582 lines) plus 10 chart components
**CUT-STATUS** in scope
**Nav shape** Primary destination candidate.
**Data displayed** Completion rate over time, weekly trends and velocity, tasks by status and priority, time per priority, estimate vs actual variance, hourly productivity heatmap, mood vs productivity correlation, goal progress and velocity, burndown, monthly report, productivity score, focus totals, habit completion rates. Period selector.
**Primary interactions** Change the period, change the grouping, drill into a chart.
**Secondary interactions** Export a report, choose which charts appear.
**Empty** Insufficient data must be stated per chart. **A chart with no data must not render as an empty axis set**; it must say what it needs.
**Loading** Chart skeletons with correct dimensions so layout does not jump.
**Error** Per-chart isolation. One failing chart does not take down the screen.
**Desktop** Multi-column chart grid, charts sized for detail.
**Android** Single-column stacked charts. Charts must be legible at phone width or become simplified variants, not shrunk versions. Horizontal scroll for time-series with many points.
**Responsive** Chart variants per breakpoint, not scaled-down desktop charts.
**Overlays used** Period picker, chart detail, export options.

---

### S-78 Activity log
**Old app source** `activity/ActivityPage.tsx`
**CUT-STATUS** in scope
**Data displayed** Chronological entries: action (created, completed, updated, deleted), entity type (task, habit, sprint, project), entity name, timestamp, and metadata. Grouped by day. Filters by action and entity type. Total counts.
**Primary interactions** Browse, filter, jump to the referenced entity.
**Secondary interactions** Search, change the range, clear old entries.
**Empty** No activity recorded.
**Loading** List skeleton.
**Error** Standard. A referenced entity that no longer exists must render gracefully, not crash.
**Desktop** Dense timeline with a sticky day header.
**Android** Same, compact rows.
**Overlays used** Filter sheet, range picker.

---

### S-79 Automation rules
**Old app source** `automation/AutomationPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down.
**Data displayed** Per rule: name, active state, trigger in human-readable form, action in human-readable form, run count, last run time, last run status. Screen level: active rule count, recent failures.
**Primary interactions** Create, edit, enable, disable, delete a rule. Run a rule manually to test.
**Secondary interactions** Duplicate, reorder priority, view logs for a rule.
**Empty** No rules: explain automation with concrete examples, not an abstract description.
**Loading** List skeleton.
**Error** A rule that has been failing repeatedly must be surfaced prominently, not buried in logs.
**Desktop** Table with inline toggles.
**Android** Card list with toggles.
**Overlays used** Rule builder, confirm delete, test result dialog.

---

### S-80 Automation rule builder
**Old app source** `automation/AdvancedAutomationBuilder.tsx`, `ConditionalLogic.tsx`
**CUT-STATUS** in scope
**Nav shape** Modal on desktop, route on Android.
**Data displayed** Trigger selector (status changed, due date reached, days before due, time of day, task completed, task created) with its parameters. Optional conditions. Action selector (change priority, change status, add tag, send notification, create task, move to section, archive task) with its parameters. A plain-language summary of the whole rule. A preview of how many existing tasks would match.
**Primary interactions** Pick a trigger, set its parameters, add conditions, pick an action, set its parameters, save.
**Secondary interactions** Test against current data, start from a template rule.
**Empty** Not applicable.
**Error** Invalid combinations blocked with a reason. **A rule whose action could re-trigger itself must be detected and warned about**, since loop prevention is a domain requirement.
**Desktop** Two or three column builder with the plain-language summary always visible.
**Android** Stepped flow: trigger, then conditions, then action, then review.
**Overlays used** Parameter pickers, test result dialog.

---

### S-81 Scheduled triggers
**Old app source** `automation/CronTriggers.tsx`
**CUT-STATUS** in scope
**Data displayed** Per trigger: name, time of day, frequency (daily, weekdays, weekends, weekly, specific weekday), message, active state, last fired date.
**Primary interactions** Create, edit, enable, disable, delete.
**Secondary interactions** Test fire.
**Empty** No scheduled triggers.
**Error** Same platform honesty requirement as S-24. A trigger that cannot fire on the current platform must say so.
**Desktop** List with inline time editing.
**Android** List with a time picker sheet.
**Overlays used** Trigger form, time picker.

---

### S-82 Automation logs
**Old app source** `types.AutomationLog`
**CUT-STATUS** in scope
**Data displayed** Per entry: rule name, affected task, status (success or failed), message, timestamp. Filters by rule and status.
**Primary interactions** Browse, filter, jump to the affected task.
**Secondary interactions** Clear logs, export.
**Empty** No automation has run yet.
**Error** Standard.
**Desktop** Table.
**Android** List.
**Overlays used** Filter sheet, confirm clear.

---

# J. Search and system

### S-83 Global search and command palette
**Old app source** `search/CommandPalette.tsx` (402 lines), `SearchResultsPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Global overlay plus a full results route.
**Data displayed** As-you-type results grouped by type: tasks, projects, notes, habits, goals, transactions, reading items, settings. Each result with its type, title and context. Available commands (actions the user can run, such as "create task", "start focus", "go to settings", "toggle theme"). Recent searches and recent items when the query is empty.
**Primary interactions** Type to search, arrow keys or tap to select, Enter to open or run.
**Secondary interactions** Filter to a type, see all results for a type in the full results screen, run a command directly.
**Empty** Empty query: show recents and suggested commands, never a blank box. No results: suggest broadening, and offer to create the thing being searched for.
**Loading** Results appear incrementally; the input never blocks.
**Error** A failing result source degrades that group only.
**Desktop** Centred palette overlay opened by a global shortcut. Fully keyboard driven. This is a primary desktop interaction and should be designed as such.
**Android** Full-screen search route rather than a floating palette. Commands are less central; search is the focus. A voice input entry point is present (cut list item 9, **kept**). See ST-12.
**Overlays used** This is an overlay; the full results screen is a route.

---

### S-84 Settings hub
**Old app source** `settings/SettingsPage.tsx`
**CUT-STATUS** in scope
**Nav shape** Drill-down, containing sections S-85 to S-91.
**Data displayed** Grouped sections with their current values summarised: appearance, task defaults, categories and priorities, notifications, energy zones, custom fields, data and backup, about.
**Primary interactions** Navigate to a section.
**Secondary interactions** Search settings.
**Empty** Not applicable.
**Loading** Minimal.
**Error** Standard.
**Desktop** Two-pane: section list on the left, content on the right. Both visible.
**Android** List of sections, each opening a route.
**Overlays used** Per-section overlays.

---

### S-85 Appearance settings
**Old app source** `settings/SettingsPage.tsx`, `ThemeEditor.tsx`
**CUT-STATUS** in scope
**Data displayed** Theme (dark, light, system), palette variant, accent colour, font family, font size, task list density, and a live preview of the effect.
**Primary interactions** Change any setting, see it apply immediately.
**Secondary interactions** Reset to defaults.
**Empty** Not applicable.
**Error** Standard.
**Desktop** Settings with a live preview panel.
**Android** Settings list with immediate application.
**Note** The old app supports a system theme and per-palette variants. Whether TaskFlow 2 keeps multiple palettes is a design decision, but the reference images must cover **both light and dark for every screen** regardless.
**Overlays used** Colour picker, font picker.

---

### S-86 Categories, priorities and statuses
**Old app source** `settings/CategoryManager.tsx`, `PriorityManager.tsx`, `CustomStatusEditor.tsx`
**CUT-STATUS** in scope
**Data displayed** Each list with name, colour, order, and usage count.
**Primary interactions** Create, rename, recolour, reorder, delete.
**Secondary interactions** Reset to defaults.
**Empty** Defaults are always seeded, so a true empty only occurs if everything is deleted. Deleting the last one should be prevented or warned about.
**Error** Deleting a category in use must state the count and what happens to those items.
**Desktop** Inline editable lists with drag reorder.
**Android** Lists with an edit sheet and a reorder mode.
**Overlays used** Editor dialog, colour picker, confirm delete with usage count.

---

### S-87 Notification settings
**CUT-STATUS** in scope
**Data displayed** Permission status, per-type toggles (task reminders, habit reminders, streak-at-risk warnings, scheduled triggers, celebration sounds), quiet hours, default reminder offsets.
**Primary interactions** Grant permission, toggle types, set quiet hours, send a test notification.
**Secondary interactions** Open system settings.
**Empty** Not applicable.
**Error** The permission-denied state is the main content here, not an edge case. **There is no capability-difference notice**, because both platforms deliver real native notifications. Windows-specific states are OS notifications disabled and Focus Assist suppression; Android-specific are permission denied, exact-alarm missing and battery optimisation.
**Desktop** Standard settings list. A test action that produces a real Windows toast. No degraded-capability messaging.
**Android** Permission prompts, exact-alarm handling for Android 13+, a battery-optimisation notice.
**Overlays used** Permission rationale dialog, time pickers.

---

### S-88 Energy zones
**Old app source** `lib/energyProfile.ts`, `energy/EnergyWidget.tsx`
**CUT-STATUS** in scope
**Data displayed** A 24-hour timeline with zones marked as peak, good or low. Each zone's time range. The current zone and its task suggestion.
**Primary interactions** Create, move, resize and delete zones on the timeline.
**Secondary interactions** Reset to a default profile, apply to the planning screen.
**Empty** No zones defined: offer a sensible default profile.
**Error** Overlapping zones must be prevented or resolved explicitly.
**Desktop** Horizontal 24-hour timeline with drag editing.
**Android** Vertical timeline or a list of ranges with time pickers, since dragging precise times is hard by touch.
**Overlays used** Zone editor, time pickers.

---

### S-89 Custom fields
**Old app source** `tasks/CustomFieldsPanel.tsx`
**CUT-STATUS** in scope
**Data displayed** Per field: name, type (text, number, URL, checkbox, select, rating, date), options for select types, default value, order, usage count.
**Primary interactions** Create, edit, reorder, delete a field.
**Secondary interactions** Set which views show which fields.
**Empty** No custom fields: explain the concept.
**Error** Deleting a field with values must state how many values will be lost.
**Desktop** Table with inline editing.
**Android** List with an edit sheet.
**Overlays used** Field editor, option editor, confirm delete with value count.

---

### S-90 Data, export, import and backup
**Old app source** `settings/ImportExportPanel.tsx` (551 lines), `lib/sync/export.ts`, `import.ts`, `exportICS.ts`, `autoBackup.ts`, `importCompetitor.ts`
**CUT-STATUS** in scope
**Data displayed** Database size, entity counts, last backup date and location, auto-backup setting and schedule, available export formats (full JSON, ICS calendar, CSV per module, plus the merged outputs: task PDF, weekly print planner, dashboard export, standup export), import sources (TaskFlow JSON, and the competitor importers the old app has).
**Primary interactions** Export everything, export a subset, import a file, run a backup now, toggle auto-backup, choose a backup location.
**Secondary interactions** Import from another app, restore from a backup, wipe all data.
**Empty** No backups yet: a prompt to create one.
**Loading** **Export and import are long-running operations and need real progress**, with a count and a cancel option, not an indeterminate spinner.
**Error** The highest-stakes error surface after the note editor. A failed import must leave the database untouched (it is one transaction). A partially written export file must be reported and cleaned up. A corrupt import file must be rejected with a specific reason before any write happens.
**Desktop** Native file dialogs for export and import. A user-chosen backup folder, remembered between runs. **This is the only place the user picks a filesystem location.** Working data (database, attachments, receipts) is app-managed and never browsed to.
**Android** Storage Access Framework for choosing an export or backup destination. Scoped storage constraints apply.
**Overlays used** File picker, progress dialog, import conflict resolution (S-91), confirm wipe with a typed confirmation.

---

### S-91 Import conflict resolution
**Old app source** `settings/ImportConflictModal.tsx`
**CUT-STATUS** in scope
**Nav shape** Modal, blocking, part of the import flow.
**Data displayed** A summary of the incoming file: entity counts by type, its export date, its schema version. A comparison against the current database. Conflicts listed by entity with the existing and incoming values side by side.
**Primary interactions** Choose a global strategy (merge, replace everything, skip conflicts, keep newest), or resolve individually.
**Secondary interactions** Preview the outcome before committing, cancel.
**Empty** No conflicts: a clean confirmation instead of this screen.
**Error** An incompatible schema version must be explained clearly, with whether a migration is possible.
**Desktop** Side-by-side comparison table.
**Android** Stacked comparison cards, one conflict at a time.
**Overlays used** This is an overlay. Contains a confirm-apply dialog.

---

### S-92 Onboarding
**Old app source** `onboarding/OnboardingWizard.tsx`, `StepWelcome`, `StepTheme`, `StepStorage`, `StepSetup`, `StepDemo`, `settings/SetupPage.tsx`
**CUT-STATUS** in scope
**Nav shape** A full-screen flow shown once on first launch. Must be re-runnable from settings.
**Data displayed** Welcome and value proposition. Theme choice. Initial categories. Which modules to enable (the app has 20 modules; showing all of them to a new user is the old app's biggest usability failure). Optional demo data. First task creation.
**Primary interactions** Advance, go back, make choices, skip, finish.
**Secondary interactions** Load demo data, restore from a backup instead of starting fresh.
**Empty** Not applicable.
**Loading** Demo data loading needs progress.
**Error** A failed setup must not leave a half-configured app. Setup writes are transactional.
**Desktop** Centred wizard with generous space.
**Android** Full-screen paged steps with a progress indicator.
**Note** **Module enablement during onboarding is a strong recommendation.** It directly addresses the navigation overload problem and it affects what the IA must accommodate, so it should be settled during the design process.
**Overlays used** Skip confirm, restore file picker.

---

### S-93 Help
**Old app source** `help/HelpPage.tsx` (819 lines, 34 sections), `HelpTour.tsx`
**CUT-STATUS** in scope
**Data displayed** Searchable help topics grouped by module. Per topic: title, body, related screens. A guided tour that can be replayed. Keyboard shortcut reference. Version and build information.
**Primary interactions** Search, browse, read, start the tour.
**Secondary interactions** Jump to the relevant screen from a topic.
**Empty** No search results: suggest alternatives.
**Error** Standard.
**Desktop** Two-pane: topic list and content.
**Android** List then a content route.
**Overlays used** Tour overlay with spotlight and step bubbles.

---

### S-94 Keyboard shortcuts
**Old app source** `layout/KeyboardShortcutsModal.tsx`
**CUT-STATUS** in scope (desktop-primary)
**Data displayed** Every shortcut grouped by context (global, list, editor, timer), with its key combination and description.
**Primary interactions** Browse, search.
**Secondary interactions** Customise a binding (an expansion point, not in the old app).
**Empty** Not applicable.
**Error** Standard.
**Desktop** A modal reference, opened by its own shortcut. Central to the desktop experience.
**Android** Only relevant with a hardware keyboard. Reachable from help, not promoted.
**Overlays used** This is an overlay.

---

### S-95 Database health
**Old app source** `settings/DbHealthPanel.tsx`
**CUT-STATUS** in scope
**Data displayed** Schema version, database file size, row counts per table, orphaned record counts, integrity check results, last migration applied, file location.
**Primary interactions** Run an integrity check, run a vacuum or compact, view details.
**Secondary interactions** Repair orphans, export diagnostics.
**Empty** Not applicable.
**Loading** Integrity checks take time; show real progress.
**Error** This screen exists to display errors, so its error presentation is its main content. Findings must be actionable, not raw.
**Desktop** Table of metrics with actions.
**Android** Same, stacked.
**Overlays used** Confirm repair, progress dialog, diagnostics export.

---

### S-96 About and updates
**CUT-STATUS** in scope
**Data displayed** App version, build number, platform, licences, credits, links.
**Primary interactions** Check for updates (Windows), view licences.
**Secondary interactions** Copy diagnostics.
**Note** The old app's PWA update mechanism does not carry over. **Windows ships as MSIX**, so updates follow the MSIX update path and the in-app surface is a status readout plus a check-now action, not a downloader. Android updates via APK or store. A portable Windows build, if added later, needs its own check-and-download flow; design that only if the portable build is approved.
**Overlays used** Licence viewer, update dialog.

---

# K. Screens that exist as states, not routes

These need reference images but are not destinations. They are listed so they are not forgotten.

| ID | State | Where it appears |
|---|---|---|
| ST-01 | App first launch, no data at all | Every primary screen |
| ST-02 | Demo data loaded | A dismissible banner, present app-wide |
| ST-03 | Offline | Not applicable. The app is local-first with no server, so there is no offline state. The old app's online/offline toasts do not carry over. |
| ST-04 | Database migration in progress on launch | A launch screen with progress |
| ST-05 | Database corrupt or unopenable | A recovery screen offering restore from backup or reset. **This must exist.** The old app's answer was an error boundary offering to delete the database. |
| ST-06 | Notification permission denied | Banners on the affected screens |
| ST-07 | Storage full or write failure | A blocking notice, since no write can succeed |
| ST-08 | Focus session running | Affects every screen via S-47 |
| ST-09 | Bulk selection active | Affects S-07 |
| ST-10 | Window too narrow on desktop | The desktop app can be resized to phone width; the layout must handle it |
| ST-11 | Very large data set | 10,000 tasks, 5 years of transactions. List virtualisation and pagination behaviour must be designed, not discovered |
| ST-12 | Voice capture input | **CUT-STATUS: in scope** (kept, cut list item 9). An input mode on S-02 and S-83, not a screen of its own. Needs: idle mic affordance, permission request, listening with a live level indicator, transcribing, transcript-with-edit before commit, no-speech-detected, permission denied, and unavailable-on-this-platform. Android is required; Windows ships if the Phase 0 spike proves speech input is reachable, otherwise the unavailable-on-this-platform state applies |

---

# L. Coverage check against the old app

Every route and component in the old repository maps to something above. Nothing is silently dropped.

| Old route | Covered by |
|---|---|
| `/` landing | S-92 (onboarding replaces it; a marketing landing page is not needed in a native app) |
| `/dashboard` | S-01 |
| `/tasks` | S-07 |
| `/inbox` | S-03 |
| `/notes` | S-51, S-52 |
| `/projects` | S-25, S-26 |
| `/sprints` | S-30 |
| `/goals` | S-29 |
| `/reading` | S-57 |
| `/habits` | S-36, S-37, S-38 |
| `/routine` | S-39 |
| `/wellness` | S-40 to S-45 |
| `/someday` | S-13 |
| `/logbook` | S-14 |
| `/recurring` | S-18, S-19 |
| `/student` | S-35 |
| `/plan` | S-06 |
| `/focus` | S-46, S-48, S-49 |
| `/daily` | S-04 |
| `/weekly-review` | S-31 |
| `/ritual` | S-05 |
| `/calendar/weekly` | S-21 |
| `/calendar/monthly` | S-22 |
| `/calendar/heatmap` | S-23 |
| `/eisenhower` | S-17 |
| `/analytics` | S-77 |
| `/activity` | S-78 |
| `/streaks` | S-74 |
| `/finance` | S-58 |
| `/finance/transactions` | S-59, S-60 |
| `/finance/accounts` | S-61 |
| `/finance/transfers` | S-62 |
| `/finance/analytics` | S-69 |
| `/finance/budgets` | S-63 |
| `/finance/goals` | S-64 |
| `/finance/debts` | S-65, S-66 |
| `/finance/receipts` | S-67 |
| `/finance/statements` | S-68 |
| `/rpg` | S-70 |
| `/rpg/collection` | S-71 |
| `/rpg/program` | S-72 |
| `/rpg/seasons` | S-73 |
| `/automation` | S-79, S-80, S-81, S-82 |
| `/tags` | S-15 |
| `/templates` | S-16, S-34 |
| `/schedule` | S-20 |
| `/settings` | S-84 to S-89 |
| `/settings/setup` | S-92 |
| `/help` | S-93 |
| `/search` | S-83 |
| `/onboarding` | S-92 |
| `/reset` | S-95, ST-05 |

Components without a route: `PomodoroWidget` to S-47, `CelebrationOverlay` to S-75, `CommandPalette` to S-83, `QuickCapture` to S-02, `KeyboardShortcutsModal` to S-94, `ConfirmDialog` to `03`, `HelpTour` to S-93, `DbHealthPanel` to S-95, `ImportConflictModal` to S-91, `PersonalRecords` and `YearlyWrapped` to S-76, `DependencyGraph` to S-32, `GanttRoadmap` to S-33, `Whiteboard` to S-55, `KnowledgeGraph` to S-56, `MindMapView` to S-07, `DistractionBlocker` to S-50, `BinauralBeats` to S-49, `VoiceCapture` to ST-12 (an input state on S-02 and S-83, not a screen), `WeeklyPrintPlanner`, `TaskPDFExport`, `DashboardExport`, `StandupExport` to S-90 as outputs of the unified export system (merged, cut list items 15 to 18).
