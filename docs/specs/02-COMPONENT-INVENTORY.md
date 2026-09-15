> # 🔒 FROZEN — 2026-09-15
> Part of the frozen Stage A/B specification. Changes only by explicit owner decision.

# Stage B: Component Inventory and Required States

The reusable building blocks that `tf_ui` must provide, and every state each one needs a reference image for.

No visual decisions here. This document says *what must exist and what states it must handle*. Appearance is decided in the reference images.

---

## 1. The state matrix

Not every component needs every state. Each entry below lists the states that component **must** have designed. This is the vocabulary.

| State | Meaning | Applies to |
|---|---|---|
| `default` | Resting | Everything |
| `hover` | Pointer over it. **Desktop only.** | Interactive elements |
| `focus` | Keyboard focus ring. **Must be visible and must never be removed.** | Everything focusable |
| `pressed` | Actively being clicked or touched | Interactive elements |
| `selected` | Currently chosen in a set | Tabs, list rows, options, nav items |
| `active` | The current page or running state | Nav items, timers, toggles |
| `disabled` | Cannot be used, and **must show why** on hover or long press | Interactive elements |
| `loading` | Work in progress | Buttons, lists, cards, charts |
| `error` | Something failed or is invalid | Inputs, lists, cards, charts |
| `empty` | Valid but has no content | Lists, cards, charts, containers |
| `readonly` | Shows a value that cannot be edited here | Inputs, fields |
| `dragging` | Being moved | Draggable items |
| `drop-target` | Will receive a drop | Drop zones |
| `skeleton` | Placeholder while loading, matching final layout | Lists, cards, charts |
| `overdue` / `warning` / `success` | Semantic status | Status-bearing components |

Two further axes apply to **every** component and every state above:

- **Theme**: light and dark. Both are required, always.
- **Density**: comfortable and compact. The old app has a density setting and it should carry over.

A third axis applies where relevant:

- **Platform**: desktop (pointer, keyboard, hover) and Android (touch, no hover, larger targets).

---

## 2. Foundations

These are not components but they must be specified before components can be designed.

| Foundation | What must be defined |
|---|---|
| **Colour** | Full ramps for surface, content, border, and each semantic role (primary, success, warning, danger, info). Light and dark. Plus the priority colours (5 levels), status colours (6), category colours, and the RPG rarity colours (4). |
| **Typography** | A scale with named roles (display, title, body, label, caption, numeric). Font families for sans, mono and serif, since the old app exposes all three as a setting. Line heights. **A tabular-figure variant is required** for all money and time columns. |
| **Spacing** | A single scale used everywhere. Comfortable and compact variants. |
| **Radius** | A small set of corner radii mapped to component sizes. |
| **Elevation** | Levels for surface, raised, overlay, modal. Must work in dark, where shadow is weak and borders carry the load. |
| **Motion** | Durations and easing curves for: state change, enter, exit, page transition, celebration. Plus a reduced-motion variant, which is an accessibility requirement. |
| **Iconography** | One icon set, defined sizes, a rule for stroke weight. The old app uses ~80 distinct icons; the set must cover them. |
| **Focus ring** | One consistent treatment, visible against every surface in both themes. |
| **Touch targets** | A minimum size for Android, applied without exception. The old app has a dedicated commit for failing this. |

---

## 3. Primitives

### C-01 Button
**Variants** primary, secondary, ghost, danger, link
**Sizes** small, medium, large; plus icon-only square variants at each size
**States** default, hover, focus, pressed, disabled, loading
**Notes** Loading must preserve width so the layout does not jump. Icon-only buttons require a tooltip on desktop and an accessible label on both platforms. Disabled must communicate the reason.

### C-02 Icon button
**Variants** plain, with background, with badge
**States** default, hover, focus, pressed, disabled, active, with-badge
**Notes** The most common element in dense toolbars. Android needs a larger hit area than its visual size.

### C-03 Toggle and switch
**States** off, on, off-focus, on-focus, off-disabled, on-disabled, pending (mid-write, before confirmation)
**Notes** The pending state matters. A toggle that writes to the database must not appear settled until the write succeeds, and must revert visibly on failure.

### C-04 Checkbox
**States** unchecked, checked, indeterminate, each with focus, hover, disabled, and error
**Notes** The task completion checkbox is the single most-used control in the app and deserves its own treatment, including the completion animation.

### C-05 Radio and segmented control
**States** unselected, selected, focus, disabled, plus a whole-group disabled state
**Notes** Segmented control is the view-mode and range switcher. It must handle 2 to 7 segments and overflow gracefully on narrow widths.

### C-06 Chip / tag
**Variants** static, removable, selectable, with-icon, with-count, with-colour
**States** default, hover, focus, selected, disabled, removable-hover
**Notes** Used for tags, filters, parsed tokens in quick capture, and category labels. Must truncate long text with the full value available.

### C-07 Badge / counter
**Variants** numeric, dot, status-label
**States** default, zero (usually hidden), overflow (99+)
**Notes** Used for inbox counts, nav counts, notification indicators.

### C-08 Avatar
**Variants** initials, emoji, colour block
**States** default, with-status-dot
**Notes** Low priority given assignees are pending review. Still needed for categories and projects that use an icon plus colour.

### C-09 Divider, spacer, surface
**States** default only
**Notes** Surfaces need levels matching the elevation scale.

### C-10 Tooltip
**States** visible, with-shortcut-hint
**Notes** **Desktop only.** Android has no hover, so every tooltip-conveyed meaning must have a touch equivalent (a long-press sheet or a persistent label). This is a common source of mobile information loss.

---

## 4. Form controls

### C-11 Text field
**Variants** single line, multi line, with prefix, with suffix, with clear button, with character count
**States** empty, filled, focus, hover, disabled, readonly, error, warning, success, loading (async validation)
**Notes** Error messages sit below and must not shift layout when they appear; reserve the space. Android must handle keyboard avoidance.

### C-12 Search field
**Variants** inline, prominent, with filter button
**States** empty, typing, has-value, focus, loading, no-results, disabled
**Notes** A clear button appears only when there is a value.

### C-13 Number field
**Variants** plain, with stepper, with unit suffix
**States** as text field, plus at-minimum and at-maximum
**Notes** Used for estimates, story points, key result values, counters, goals.

### C-14 Money field
**Variants** with currency symbol prefix, with account context
**States** empty, filled, focus, error (invalid amount, too many decimals), disabled, readonly, negative
**Notes** Separate from the number field because of currency formatting, minor-unit handling and decimal rules. **Android should consider a custom numeric keypad**, since this is the most repeated input in finance.

### C-15 Date field and date picker
**Variants** field with an inline picker, calendar popover (desktop), calendar sheet (Android), date range, quick-pick shortcuts (today, tomorrow, next week, weekend)
**States** empty, filled, focus, disabled, error, today-highlighted, selected, in-range, range-endpoint, disabled-date, has-content-indicator
**Notes** Used everywhere. The quick-pick shortcuts are important for speed. The calendar must mark days that have tasks, habits or notes.

### C-16 Time field and time picker
**Variants** field, popover, wheel (Android), duration input
**States** as date field, plus crossing-midnight for sleep and focus durations
**Notes** Duration input (2h 30m) is distinct from a time of day and needs its own treatment.

### C-17 Select / dropdown
**Variants** single, multi, with search, with icons, with colour swatches, grouped
**States** closed, open, focus, hover-option, selected-option, disabled, disabled-option, loading, empty-options, no-search-results
**Notes** Used for status, priority, project, category, account, and more. On Android it becomes a sheet, not a floating menu.

### C-18 Combobox / entity picker
**Variants** task picker, project picker, tag picker (with create-new), account picker (showing balances), category picker (with icons), habit picker, goal picker
**States** closed, open, searching, loading, results, no-results with create option, selected, multi-selected, disabled
**Notes** The tag picker must support creating a tag inline. The account picker must show current balances so the user can pick correctly.

### C-19 Slider
**Variants** single value, range, with steps, with labels
**States** default, hover, focus, dragging, disabled, at-min, at-max
**Notes** Used for volume, key result progress, rating, filter ranges.

### C-20 Rating
**Variants** stars (1 to 5), mood scale (1 to 5 with faces), quality scale
**States** empty, partial hover preview, filled, focus, disabled, readonly
**Notes** Mood and sleep quality use a scale with distinct iconography, not stars.

### C-21 Colour picker
**Variants** preset swatches, custom picker
**States** closed, open, selected, focus, disabled
**Notes** Used for categories, priorities, projects, areas, habits, tags, routine items, accent colour.

### C-22 Emoji / icon picker
**Variants** emoji grid with search, icon set grid with search
**States** closed, open, searching, no-results, selected, recent
**Notes** Used for projects, goals, habits, notes, routine items, savings goals, templates.

### C-23 File picker and attachment input
**Variants** drop zone (desktop), button (both), camera capture (Android)
**States** idle, drag-over, copying with progress, success, error (too large, wrong type, write failed, storage full), disabled
**Notes** Desktop supports drag and drop from the OS. Android needs camera as a first-class path for receipts. On both platforms the chosen file is **copied into app-managed storage**, so the label should say "add" rather than "link", and no filesystem path is ever shown back to the user. A file that later goes missing is a broken-reference state, handled by the owning screen.

### C-24 Form field wrapper
**States** default, required, optional, with-help-text, with-error, with-warning, disabled, readonly
**Notes** The label, help text, error slot and required marker treatment must be consistent everywhere.

---

## 5. Data display

### C-25 List row
**Variants** task row, generic entity row, settings row, transaction row, activity row
**States** default, hover, focus, selected, pressed, dragging, drop-target-above, drop-target-below, disabled, completed, overdue, pinned, loading skeleton, error
**Notes** The task row is the highest-traffic component in the app. It must work in comfortable and compact density, must handle 10+ optional metadata indicators without becoming noise, and must have both a desktop version (hover-revealed actions) and an Android version (swipe actions, always-visible overflow).

### C-26 Card
**Variants** stat card, entity card (project, goal, habit, account, template, badge, card), widget card, chart card
**States** default, hover, focus, pressed, selected, loading skeleton, empty, error, disabled
**Notes** Cards must define their behaviour when content overflows and when a grid reflows.

### C-27 Table
**Variants** with sortable headers, with resizable columns, with a frozen first column, with row selection, with inline editing, with totals row
**States** default, sorted-ascending, sorted-descending, row-hover, row-selected, cell-focus, cell-editing, loading, empty, error, column-dragging
**Notes** **Desktop-primary.** Below the expanded breakpoint the table degrades to a card list, which is a separate design, not a squeezed table.

### C-28 Kanban board and column
**States (column)** default, drop-target, collapsed, empty, over-WIP-limit, loading
**States (card)** default, hover, dragging, drop-preview, selected
**Notes** Horizontal scroll with snap on Android. Column headers show counts.

### C-29 Progress indicators
**Variants** linear bar, ring, stepped (n of m), battery-style, streak flame, XP bar
**States** zero, partial, complete, over-target (budgets and counters can exceed), indeterminate, error, disabled
**Notes** Over-target is a real state for budgets and routine counters and must look different from complete, not just "full".

### C-30 Charts
**Variants** line, bar, stacked bar, donut, area, burndown, heatmap grid, scatter, sparkline
**States** default, loading skeleton with correct dimensions, empty with an explanation of what data is needed, error, insufficient-data, single-data-point, hover-tooltip (desktop), tap-readout (Android), zoomed, legend-item-toggled
**Notes** **Charts must have Android variants, not shrunk desktop charts.** A 12-month line chart at phone width needs fewer labels, a different axis strategy, and horizontal scroll. Every chart needs a "not enough data" state that says what is missing.

### C-31 Calendar grid
**Variants** month grid, week time grid, day time grid, year heatmap, mini calendar, day strip
**States** default, today, selected, in-range, has-content (with density indicator), other-month, disabled, drop-target, current-time-line, loading, empty
**Notes** Cell content must degrade from titles to counts to dots as width shrinks.

### C-32 Timeline
**Variants** activity timeline, gantt bars, milestone track, session history
**States** default, item-hover, item-selected, dragging (gantt), empty, loading, today-marker
**Notes** Needs a frozen label column when horizontally scrollable.

### C-33 Tree
**Variants** note folders, nested areas and projects
**States** collapsed, expanded, selected, hover, focus, dragging, drop-target-into, drop-target-between, empty, loading
**Notes** Nesting depth indication must stay legible at depth 4+.

### C-34 Key-value / stat display
**Variants** large hero number, labelled stat, comparison stat (with delta and direction), money display
**States** default, positive delta, negative delta, neutral, loading, error, **unavailable (explicitly not zero)**
**Notes** The unavailable state is critical for money. A balance that failed to compute must never render as a zero.

### C-35 Markdown / rich text renderer
**States** default, with links, with checklists, with code, with embeds, empty, error (malformed content)
**Notes** Must render what the note editor produces, in both themes.

---

## 6. Navigation

### C-36 App shell
**Variants** desktop shell (sidebar or rail plus content), Android shell (bottom bar plus content)
**States** sidebar expanded, sidebar collapsed to rail, sidebar hidden, with-banner, with-focus-widget
**Notes** The shell holds the persistent elements: navigation, search entry, quick capture entry, focus widget, banners. Its exact form depends on the IA decision, which is deferred, so the reference images decide it.

### C-37 Navigation item
**States** default, hover, focus, active, with-count-badge, disabled, collapsed (icon only), nested
**Notes** Must work at rail width (icon only) with a tooltip, and at full width with a label and count.

### C-38 Navigation group
**States** expanded, collapsed, with-active-child-while-collapsed
**Notes** The old app has 7 collapsible groups. Whether TaskFlow 2 keeps grouping is an IA decision.

### C-39 Bottom navigation (Android)
**States** per item: default, active, with-badge. Plus a with-FAB variant and a hidden-on-scroll variant.
**Notes** **Must not collide with the focus widget.** The old app has a fix commit for exactly this.

### C-40 Top bar / app bar
**Variants** with title, with back, with search, with actions, with tabs, collapsing (Android), contextual (selection mode)
**States** default, scrolled (elevated), collapsed, contextual-active
**Notes** Android must respect the status bar inset. Desktop may have a window title bar to account for, depending on whether a custom title bar is used.

### C-41 Tabs
**Variants** underlined, pill, scrollable, with counts, with icons
**States** default, hover, focus, active, disabled, overflow-scrolled, badge
**Notes** Used for smart views, project sections, wellness metrics, settings.

### C-42 Breadcrumb
**States** default, hover, current, truncated
**Notes** Desktop-primary, for nested navigation such as area to project to task.

### C-43 Pagination / infinite scroll
**States** loading-more, end-reached, error-loading-more, retry
**Notes** Needed for large transaction and activity lists. See ST-11.

---

## 7. Feedback and overlays

Detailed behaviour for these is in `03-OVERLAYS-RESPONSIVE-PLATFORM.md`. Here they are listed as components with their states.

### C-44 Dialog / modal
**Variants** confirm, destructive confirm, form, informational, blocking progress
**States** entering, open, exiting, with-scrollable-content, with-error, submitting
**Notes** Destructive confirms must state the consequence with real numbers, for example "This deletes 47 tasks".

### C-45 Bottom sheet (Android) / side panel (desktop)
**Variants** fixed height, draggable with snap points, full height
**States** hidden, peek, half, full, dragging, dismissing
**Notes** The Android counterpart to a desktop popover or panel.

### C-46 Popover / menu
**Variants** dropdown menu, context menu, overflow menu, submenu
**States** closed, open, item-hover, item-focus, item-disabled, item-destructive, with-shortcut-labels, with-checkmarks, submenu-open
**Notes** **Right-click context menus are desktop only.** Their Android equivalent is long-press, which typically opens a sheet.

### C-47 Toast / snackbar
**Variants** info, success, warning, error, with-action (undo), with-progress
**States** entering, visible, exiting, stacked (multiple at once)
**Notes** Undo is important: the app has an undo/redo system and destructive actions should offer undo rather than a confirm where possible. Stacking behaviour must be defined.

### C-48 Banner
**Variants** info, warning, error, promotional (demo data, update available)
**States** visible, dismissible-hover, dismissed
**Notes** Must not push content in a way that causes layout jump on load.

### C-49 Empty state
**Variants** first-use (teaching), no-results (filtered), all-done (positive), not-configured (setup needed), unavailable (feature disabled)
**States** with-action, without-action, with-illustration
**Notes** **Five distinct kinds, not one.** The most common design failure is using a single empty state for all of them. "You have no tasks today because you finished them" and "No tasks match your filters" must feel different.

### C-50 Error state
**Variants** inline field error, card-level error, screen-level error, fatal error with recovery
**States** with-retry, with-details-expanded, without-retry
**Notes** The fatal variant is ST-05, the database recovery screen.

### C-51 Loading state
**Variants** skeleton (preferred), spinner, progress bar with percentage, progress with count
**States** indeterminate, determinate, with-cancel
**Notes** Skeletons must match the final layout so nothing jumps. Long operations (import, export, integrity check) need determinate progress with a cancel option.

### C-52 Celebration overlay
**Variants** XP gain, level up, badge earned, card unlocked, streak milestone, combo, challenge complete, season end
**States** entering, visible, exiting, queued (waiting behind another)
**Notes** Queueing must be designed. Multiple celebrations can fire from one action.

### C-53 Tour / spotlight
**States** spotlight on a target, step bubble, progress indicator, skippable, final step
**Notes** Must handle a target that is off-screen or does not exist on the current platform.

### C-54 Confirm-with-typing
**States** empty, typing, matched, mismatched
**Notes** Required for irreversible actions: wipe all data, delete an account with transactions, reset a program.

---

## 8. Domain components

Composite components specific to TaskFlow. These carry business meaning and appear on many screens.

### C-55 Task row
Covered in C-25 but called out because it is the most important component in the app.
**Must display, selectably** checkbox, title, priority indicator, due date with overdue styling, project chip, section, tags, subtask progress, time estimate vs logged, recurrence icon, reminder icon, attachment icon, comment count, relation count, blocked indicator, pin, star rating, colour accent, story points, task number, drag handle.
**States** all of C-25, plus completed (with its animation), overdue, due-today, blocked, recurring-instance, pinned, has-unsaved-change.

### C-56 Habit tile
**Displays** icon, name, streak count with flame, today's state, last 7 days strip, target days indicator, shield availability, challenge indicator, reminder indicator.
**States** not-done-today, done-today, skipped-today, streak-at-risk (after a threshold time), archived, in-challenge, freshly-completed (animation), pending-write.

### C-57 Routine item row
**Displays** icon, name, check or counter control, today's value against target, colour accent, history strip.
**States** zero, partial (counter), complete, over-target, archived, pending-write.

### C-58 Money amount
**Variants** income (positive), expense (negative), neutral, large hero, inline, abbreviated (1.2M).
**States** positive, negative, zero, unavailable, loading, over-budget, currency-mismatch, **superseded** (struck or dimmed, history only), **voided** (excluded from totals, audit view only), **reversed** (paired with its reversing entry), **corrected** (carries an edited indicator).
**Notes** Must use tabular figures so columns align. Formatting rules for each currency must be specified, including symbol position and decimal places. The last four states come from the immutable-ledger model; see `04-SYNC-READINESS.md` section 6.1.

### C-59 Account tile
**Displays** name, type icon, colour, balance, currency, last activity.
**States** default, negative balance, balance-unavailable, selected, archived.

### C-60 Budget bar
**States** under (with remaining), near-limit (warning threshold), at-limit, over (with the overage amount), no-spend-yet, no-limit-set.

### C-61 Streak indicator
**Variants** inline count, flame with count, at-risk, shielded, broken.
**States** zero, active, at-risk, shield-available, shield-used, personal-best.

### C-62 XP and level display
**Variants** compact chip (in the shell), full bar with next-level target, stat bar (RPG), gain animation.
**States** default, gaining (animated), level-up (animated), at-max-level, penalised (hard mode deduction).

### C-63 Priority indicator
**States** one per priority level (5), plus none. Must be distinguishable **without relying on colour alone**, which is an accessibility requirement.

### C-64 Status indicator
**States** one per status (6), plus custom statuses since the app allows them.

### C-65 Due date display
**States** no date, future, tomorrow, today, overdue with the days count, completed-on-time, completed-late.
**Notes** Relative formatting ("in 3 days", "2 days overdue") with the absolute date available.

### C-66 Recurrence summary
**Displays** a human-readable rule ("Every weekday", "Every 3 days", "Last day of each month") plus the next occurrence.
**States** active, paused, ended, with-override-on-next.

### C-67 Time estimate vs actual
**States** no estimate, under, on target, over (with the variance), in progress.

### C-68 Card (RPG collectible)
**States** owned, locked with hint, newly-unlocked (reveal animation), per rarity (4 variants).

### C-69 Badge tile
**States** earned with date, unearned with condition, unearned with progress, newly-earned, per tier (4 variants).

### C-70 Energy zone band
**States** peak, good, low, current (highlighted), editing, overlapping-conflict.

### C-71 Parsed token chip
**Purpose** The chips shown in quick capture as natural language is parsed.
**States** detected, confirmed, rejected, ambiguous (needs a choice), per type (date, priority, project, tag, estimate).

### C-72 Widget frame
**Purpose** The container for a configurable Today widget.
**States** default, configuring, dragging, resizing, loading, error, empty, remove-confirm.

### C-73 Timer display
**Variants** large (focus screen), compact (floating widget), notification (Android).
**States** idle, running work, running break, paused, completed, over-run, state-recovered-after-restart.

---

## 9. Component count and build order

| Group | Count | Build priority |
|---|---|---|
| Foundations | 9 | First. Nothing can be built before these. |
| Primitives (C-01 to C-10) | 10 | First wave |
| Form controls (C-11 to C-24) | 14 | First wave |
| Data display (C-25 to C-35) | 11 | Second wave |
| Navigation (C-36 to C-43) | 8 | Second wave, gated on the IA decision |
| Feedback and overlays (C-44 to C-54) | 11 | Second wave |
| Domain (C-55 to C-73) | 19 | Third wave, after the primitives exist |
| **Total** | **73 components** | |

Every component needs, at minimum: light and dark reference images, and where the platform behaviour differs, both a desktop and an Android image. Components with many states (the task row, the date picker, charts) need a state sheet rather than a single image.

---

## 10. What the reference images must cover per component

For each component, the image set should show:

1. All states from its entry above
2. Light and dark
3. Comfortable and compact density, where the component is density-sensitive
4. Desktop and Android variants, where behaviour differs
5. The overflow and truncation behaviour (long titles, many tags, large numbers)
6. The smallest and largest sizes it must handle

Point 5 is the one most often skipped and it causes the most implementation guesswork. A task row with a 200-character title and 12 tags is a real case and needs a defined answer.
