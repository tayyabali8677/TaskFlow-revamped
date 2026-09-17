> # 🔒 FROZEN — 2026-09-15
> Part of the frozen Stage A/B specification. Changes only by explicit owner decision.

# Stage B: Overlays, Responsive Behaviour and Platform Rules

The cross-cutting rules that apply to every screen and component.

---

## 1. Overlay taxonomy

Five kinds. Each has different rules about dismissal, stacking and platform form.

| Kind | Desktop form | Android form | Dismissable by | Blocks input |
|---|---|---|---|---|
| **Modal dialog** | Centred dialog | Centred dialog or full-screen route | Explicit action only, or Escape / back where non-destructive | Yes |
| **Panel** | Side drawer or docked panel | Bottom sheet or full route | Escape, back, tap outside, close button | No |
| **Sheet** | Not used; becomes a panel or popover | Bottom sheet with snap points | Swipe down, back, tap scrim | No |
| **Popover / menu** | Anchored floating layer | Bottom sheet or anchored menu | Escape, back, tap outside, selection | No |
| **Transient** | Toast, tooltip, celebration | Snackbar, celebration | Auto-timeout or action | No |

**Rules that hold everywhere:**

- Only one modal dialog at a time. A second must queue, never stack.
- A panel and a dialog may coexist; the dialog is always on top.
- Transients never block input and never sit over the element they describe.
- Every overlay must return focus to its trigger when it closes.
- Android hardware back must dismiss the topmost overlay before navigating. This must be explicit for every overlay.
- An overlay containing unsaved edits must guard against dismissal.

---

## 2. Overlay inventory

Everything that appears above a screen. Each needs a reference image.

### 2.1 Modal dialogs

| ID | Dialog | Content | Notes |
|---|---|---|---|
| O-01 | Confirm | Question, cancel, confirm | Non-destructive |
| O-02 | Destructive confirm | Consequence stated with **real counts**, cancel, destructive action | "Delete 47 tasks in this project?" not "Are you sure?". The counts come from the deletion subtree walk, so the number shown is the number actually tombstoned. See `04-SYNC-READINESS.md` 5.3.3 |
| O-02b | Void confirm (finance) | States that the record is retained in the audit view, not erased | Distinct from O-02: voiding a money record is recoverable and non-destructive |
| O-02c | Reverse confirm (finance) | Reversal date, amount, and that both entries stay visible | Reversal is not a deletion |
| O-03 | Confirm with typed input | Requires typing a phrase | Wipe all data, delete an account with transactions, reset the 66-day program |
| O-04 | Unsaved changes | Discard, cancel, save | Note editor, task form, rule builder |
| O-05 | Blocking progress | Operation name, determinate progress, count, cancel | Import, export, bulk write, integrity check |
| O-06 | Task form | S-09 | Desktop modal, Android route |
| O-07 | Project form | Name, icon, colour, area, description, status | |
| O-08 | Area form | Name, colour, description | |
| O-09 | Goal form | Title, quarter, icon, colour, description | |
| O-10 | Key result form | Title, target, current, unit | |
| O-11 | Milestone form | Name, date, description, status | |
| O-12 | Sprint form | Name, goal, dates | |
| O-13 | Habit form | Name, icon, colour, frequency, target days, reminder time | |
| O-14 | Routine item form | Name, icon, colour, type, target | |
| O-15 | Challenge form | Habit, title, target days, start date | |
| O-16 | Recurring rule form | S-19, with live date preview | |
| O-17 | Transaction form | S-60 | |
| O-18 | Transfer form | From, to, amount, charges, charges account, date | |
| O-19 | Account form | Name, type, icon, colour, opening balance, currency | |
| O-20 | Budget limit editor | Category, month, limit | |
| O-21 | Savings goal form | Name, emoji, target, target date | |
| O-22 | Contribution form | Amount, source account, date | Must confirm both sides of the write |
| O-23 | Debt form | Direction, person, amount, date, description | |
| O-24 | Repayment form | Amount, date, note, source account | |
| O-25 | Automation rule builder | S-80 | Desktop modal, Android stepped route |
| O-26 | Scheduled trigger form | Name, time, frequency, message | |
| O-27 | Note form (new note) | Title, folder, icon | Or go straight to the editor |
| O-28 | Folder form | Name, icon, colour, parent | |
| O-29 | Reading item form | Title, URL, notes, status, priority, estimate | |
| O-30 | Template apply | Start date, target project, preview of tasks | |
| O-31 | Template editor | Name, emoji, category, task list | |
| O-32 | Saved view save | Name, icon | |
| O-33 | Custom field editor | Name, type, options, default | |
| O-34 | Import conflict resolution | S-91 | Blocking, part of import |
| O-35 | Complete sprint | Carryover choice for incomplete tasks | |
| O-36 | Merge tags | Which tag survives, affected count | |
| O-37 | Delete account with transactions | Reassignment destination required | Cannot proceed without a choice |
| O-38 | Permission rationale | Why the permission is needed, grant, not now | Android: notifications, camera, exact alarms. Windows: notifications only if the OS has them disabled. Never framed as a platform limitation |
| O-39 | Hard mode confirm | Explains lives and XP penalties | |
| O-40 | Test result | Automation or notification test outcome | |
| O-41 | Update available | Version, changes, install, later | Windows and Android differ |
| O-42 | Database recovery | ST-05. Restore from backup, reset, export raw | Fatal-level, appears before the app shell |

### 2.2 Panels and sheets

| ID | Overlay | Desktop | Android |
|---|---|---|---|
| O-43 | Task detail | Resizable side drawer | Full route |
| O-44 | Quick capture | Centred modal | Bottom sheet above keyboard |
| O-45 | Filter panel | Persistent side panel, results visible | Full-height sheet |
| O-46 | Triage panel (inbox) | Right pane | Sheet |
| O-47 | Unscheduled tasks (planning) | Side list | Draggable bottom sheet |
| O-48 | Widget configuration | Inline editing | Sheet |
| O-49 | Day detail (month calendar) | Side panel | Sheet |
| O-50 | Bulk action bar | Bottom-anchored bar | Contextual top app bar |
| O-51 | Note folder tree | Persistent panel | Navigation drawer |
| O-52 | Version history | Side-by-side panel | Full route |
| O-53 | Wellness metric logging | Inline | Sheet per metric |
| O-54 | Card / badge detail | Popover | Sheet |
| O-55 | Stat detail (RPG) | Popover | Sheet |
| O-56 | Skip reason (habit) | Small dialog | Sheet |
| O-57 | Focus duration settings | Inline | Sheet |
| O-58 | Export options | Panel | Sheet |
| O-59 | Season detail | Panel | Sheet |
| O-60 | Chart detail drill-down | Popover or panel | Full route |

### 2.3 Popovers and menus

| ID | Menu | Trigger (desktop) | Trigger (Android) |
|---|---|---|---|
| O-61 | Task row context menu | Right-click, or hover overflow | Long press, or overflow button |
| O-62 | Task detail overflow | Overflow button | Overflow button |
| O-63 | Project card menu | Right-click, hover overflow | Long press, overflow |
| O-64 | Note menu | Right-click | Long press |
| O-65 | Transaction row menu | Right-click | Swipe or long press |
| O-66 | Habit menu | Right-click | Long press |
| O-67 | Sort menu | Button | Button, opens a sheet |
| O-68 | Group-by menu | Button | Button, opens a sheet |
| O-69 | View mode menu | Segmented control or menu | Sheet |
| O-70 | Date quick-pick | Popover calendar | Sheet calendar |
| O-71 | Priority picker | Popover | Sheet |
| O-72 | Status picker | Popover | Sheet |
| O-73 | Project picker | Combobox popover | Search sheet |
| O-74 | Tag picker | Combobox popover with create | Search sheet with create |
| O-75 | Account picker | Popover with balances | Sheet with balances |
| O-76 | Category picker | Popover with icons | Sheet with icons |
| O-77 | Emoji picker | Popover grid | Sheet grid |
| O-78 | Colour picker | Popover swatches | Sheet swatches |
| O-79 | Currency picker | Popover list | Sheet list |
| O-80 | Range picker | Popover | Sheet |
| O-81 | Nav overflow ("more") | Not needed if the sidebar holds everything | Sheet with all destinations |

### 2.4 Transients

| ID | Overlay | Notes |
|---|---|---|
| O-82 | Toast / snackbar | Info, success, warning, error. With-undo variant. Stacking rules required. |
| O-83 | Tooltip | **Desktop only.** Every meaning it conveys needs a touch equivalent. |
| O-84 | Celebration | S-75. Queueing required. |
| O-85 | Tour spotlight | S-93 |
| O-86 | Banner | Demo data, update available, permission denied, budget alert, migration notice |
| O-87 | Drag preview | The floating representation while dragging |
| O-88 | Focus widget | S-47. Persistent while a session runs. |

**Total overlays: 88.**

---

## 3. Context menu contents by surface

What each right-click / long-press offers. This is frequently under-specified and then improvised during implementation.

| Surface | Menu items |
|---|---|
| Task row | Open, Complete / Reopen, Edit, Set due date, Set priority, Set project, Set section, Add tag, Pin, Start focus, Duplicate, Convert to project, Convert to template, Copy link, Copy task number, Add relation, Archive, Delete |
| Task in board | As above, plus Move to column |
| Project card | Open, Edit, Change status, Duplicate, Apply template, Archive, Export, Delete |
| Area | Rename, Change colour, Reorder, Delete |
| Goal | Open, Edit, Add key result, Mark achieved, Mark abandoned, Duplicate to next quarter, Delete |
| Habit | Check off, Check off for a date, Skip with reason, Use shield, Edit, Start challenge, Set reminder, View analytics, Archive, Delete |
| Routine item | Edit, Reorder, Reset today, Archive, Delete |
| Note | Open, Rename, Change icon, Move to folder, Pin, Duplicate, Version history, Export, Delete |
| Folder | Rename, Change colour, New subfolder, Move, Delete |
| Transaction | Edit (correction), **Reverse**, Duplicate, Attach receipt, Change category, View history, Delete (void) |
| Transfer | Edit (correction), **Reverse**, View history, Delete (void) |
| Repayment | Edit (correction), **Reverse** (bounced), View history, Delete (void) |
| Account | Edit, Adjust opening balance, View transactions, Reconcile, Archive, Delete |
| Debt | Record repayment, Edit, Mark settled, View history, Delete |
| Budget | Edit limit, Copy from last month, Remove budget, View category spending |
| Automation rule | Edit, Enable / Disable, Run now, Duplicate, View logs, Delete |
| Tag | Rename, Change colour, Merge into, Filter by, Delete |
| Calendar cell | New task on this day, View day, Go to week |
| Time block | Open task, Unschedule, Change duration, Complete |
| Sprint | Open, Edit, Start, Complete, Add tasks, Delete |
| Reading item | Open URL, Change status, Edit, Convert to task, Delete |
| Saved view | Apply, Rename, Edit filters, Pin to nav, Duplicate, Delete |
| Widget | Configure, Move, Remove |
| Session (focus history) | View task, Delete session |
| Chart | Change period, Change metric, Export image, Drill down |

---

## 4. Canonical state definitions

Referenced by every screen entry in `01-SCREEN-INVENTORY.md`.

### 4.1 Empty

**Five distinct kinds.** Using one for all of them is the most common design failure and the old app does exactly this.

| Kind | When | Tone | Must contain |
|---|---|---|---|
| **First-use** | The user has never created any of this thing | Teaching | What it is, why it helps, one clear create action, optionally a template or example |
| **No results** | Filters or search exclude everything, but data exists | Neutral | What was searched or filtered, a clear-filters action, the total count that exists |
| **All done** | Everything in scope is complete | Positive, earned | Acknowledgement, what is next, not a create prompt |
| **Not configured** | A prerequisite is missing | Directive | What is missing and a direct link to configure it. Example: finance with no accounts |
| **Unavailable** | The feature cannot work here | Honest | Why, and what the user can do instead. Example: notifications on a platform that cannot schedule them |

### 4.2 Loading

| Rule | Detail |
|---|---|
| Prefer skeletons | Skeletons that match the final layout, so nothing jumps when content arrives |
| Never a full-screen spinner | Except at cold start and during a database migration |
| Isolate at the widget level | One slow section does not blank the screen |
| Determinate where possible | Import, export, bulk operations and integrity checks show a count and a percentage, with cancel |
| Never show a false zero | A value still loading shows a skeleton, not `0`. This is a hard rule for all money and all counts. |
| Instant operations show nothing | A local write that takes 5ms gets no loading state at all. Adding one makes the app feel slower. |

### 4.3 Error

| Level | Presentation | Must offer |
|---|---|---|
| **Field** | Inline, below the field, space reserved so nothing shifts | A specific reason, not "invalid" |
| **Component** | Inline card replacing the component's content | Retry, and what failed |
| **Screen** | Replaces the content area, keeps navigation working | Retry, go back, and the error detail on demand |
| **Fatal** | Full screen, before the app shell (ST-05) | Restore from backup, reset, export raw data |

**Rules:**
- Never a raw exception message to the user. A plain-language reason plus expandable detail.
- A failed write must visibly revert any optimistic UI. An unchecked checkbox that re-checks itself is correct behaviour.
- Partial failure in a batch must be reported with counts. Since writes are transactional, the honest report is usually all-or-nothing.
- A missing referenced entity (a deleted project still referenced somewhere) renders as a placeholder, never as a crash.

### 4.4 Disabled

| Rule | Detail |
|---|---|
| Always explain | Hover tooltip on desktop, long-press or inline helper text on Android. A disabled control with no reason is a dead end. |
| Distinguish from readonly | Disabled means "you cannot do this now". Readonly means "this value is shown here but edited elsewhere". Different treatments. |
| Prefer explaining over hiding | Hiding a control teaches nothing. Disabling with a reason teaches the rule. Hide only when the feature is genuinely absent. |
| Must remain focusable enough to explain | A fully unfocusable disabled control cannot announce its reason to a screen reader. |

---

## 5. Navigation shape vocabulary

Used in the screen inventory. These constrain the IA without deciding it.

| Shape | Meaning | Implication |
|---|---|---|
| **Primary destination candidate** | Frequently used, entered directly, not through another screen | Needs a top-level slot in whatever navigation the design chooses. Must keep its own navigation stack and scroll position across switches. |
| **Drill-down** | Entered from a parent | Needs a back affordance and a breadcrumb or title trail |
| **Modal route** | A focused task with a clear start and end | Entered and exited, does not participate in the main stack |
| **Global overlay** | Available from anywhere | Needs a persistent trigger and a global shortcut on desktop |
| **State of another screen** | Not a destination | Needs reference images as a state, not as a screen |

Screens marked primary destination candidate: S-01 Today, S-03 Inbox, S-07 Tasks, S-21 Calendar, S-25 Projects, S-29 Goals, S-36 Habits, S-39 Routine, S-46 Focus, S-51 Notes, S-58 Finance, S-77 Analytics.

That is 12 candidates for a navigation structure that can realistically hold 4 to 6 top-level slots on Android. **Resolving that is the central IA problem** and it is exactly what the design process is for. Two known approaches:

1. Group them (the audit's five-destination proposal)
2. Let the user choose which are top-level (module enablement in onboarding, S-92)

Both remain open.

---

## 6. Breakpoints and responsive behaviour

### 6.1 Breakpoints

| Name | Width | Typical device |
|---|---|---|
| **Compact** | < 600 | Phone portrait |
| **Medium** | 600 to 1023 | Phone landscape, small tablet, narrow desktop window |
| **Expanded** | 1024 to 1439 | Tablet landscape, normal desktop window |
| **Large** | >= 1440 | Maximised desktop |

**A desktop window can be resized to any of these.** Compact is not "Android only". ST-10 covers this: the Windows app at 500px wide must work, not break.

### 6.2 Layout rules by breakpoint

| Pattern | Compact | Medium | Expanded | Large |
|---|---|---|---|---|
| Shell navigation | Bottom bar | Rail | Rail or sidebar | Sidebar |
| List + detail | One at a time, detail is a route | One at a time | Two panes | Two panes with a wider detail |
| List + detail + inspector | One at a time | Two panes | Two panes | Three panes |
| Card grid | 1 column | 2 columns | 3 columns | 4 columns |
| Table | Card list | Card list | Table | Table with more columns |
| Week calendar | 1 day | 3 days | 7 days | 7 days |
| Month calendar cell | Dots | Counts | 2 to 3 titles | 4+ titles |
| Charts | Simplified variant, scrollable | Simplified | Full | Full, side by side |
| Filters | Full-height sheet | Sheet | Side panel | Persistent side panel |
| Task detail | Full route | Full route | Side drawer | Side drawer |
| Dialog | Full screen or near | Centred, wide | Centred | Centred, max width |
| Habit week strip | 7 days | 7 days | 14 days | 30 days |
| Routine history | Today only | 7 days | 14 days | 30 days |

### 6.3 Rules that hold at every width

- No horizontal scroll on the page body. Only designated containers (tables, boards, timelines, wide charts) scroll horizontally, each in its own scroll region.
- A minimum side gutter that never collapses to zero.
- Content has a maximum comfortable measure; on Large the layout does not simply stretch, it adds columns or gains margin.
- Nothing has a minimum width wider than the compact breakpoint.
- Images and media scale within their container.
- Long text truncates with the full value reachable, never clips silently.
- Touch targets meet the minimum at every width, including on desktop, since a Windows device may have a touchscreen.

---

## 7. Desktop vs Android behavioural differences

The complete list. Each row is a place where one design cannot serve both.

### 7.1 Input

| Concern | Windows | Android |
|---|---|---|
| Hover | Available and used for revealing actions and tooltips | **Does not exist.** Every hover-revealed action needs an always-visible or long-press equivalent |
| Right-click | Context menus | Long press, usually opening a sheet |
| Keyboard | Full shortcut system, Tab navigation, arrow key list navigation, Escape, Enter | Only with a hardware keyboard. Not a primary path |
| Multi-select | Shift-click ranges, Ctrl-click individual | Long press to enter selection mode, then tap to add |
| Drag and drop | Precise, primary interaction for planning, boards, reordering | Possible but imprecise. Needs a tap-to-select then tap-to-place alternative for every drag interaction |
| Text selection | Mouse drag | Handles, magnifier, selection toolbar |
| Scroll | Wheel, trackpad, scrollbar | Touch fling, no visible scrollbar by default |
| Zoom | Ctrl plus wheel on canvases | Pinch |
| Cursor feedback | Pointer changes indicate affordance | No equivalent. Affordance must be visual |

### 7.2 Navigation and system

| Concern | Windows | Android |
|---|---|---|
| Back | No system back. In-app back buttons and breadcrumbs | **Hardware and gesture back must be handled on every screen and every overlay.** Predictive back on Android 14+ |
| Window | Resizable and minimisable. **Single window for v1**, decided. No detached timer or note windows | Fixed to the screen. Split-screen and freeform are possible |
| Insets | Title bar, no notch | Status bar, navigation bar or gesture area, notch, cutout. **All must be respected.** The old app has fix commits for this |
| App lifecycle | Long-lived process | Can be killed at any time. **State must survive process death.** This affects the focus timer above all |
| Orientation | Not applicable | Portrait and landscape both need designs, or landscape must be locked deliberately |
| Task switching | Alt-tab | Recents, with a screenshot the app should not leak sensitive data into |

### 7.3 Capability

| Concern | Windows | Android |
|---|---|---|
| Notifications | **Real native Windows notifications. Full parity of promise with Android.** Scheduled toasts fire with the app closed. MSIX package identity supports this. Platform-specific states: OS-level notifications off, Focus Assist suppression | Full local notifications, with Android 13+ permission and exact-alarm considerations |
| Background work | A process can keep running while minimised | Aggressively limited. The focus timer needs a foreground service with a persistent notification |
| Working data | **App-managed internal storage. Identical rule on both platforms.** Database, attachments and receipts live in app-managed locations. The user never browses to them and never sees a path | Same |
| Export and backup | Native save dialog, a remembered user-chosen backup folder | Storage Access Framework for the destination |
| File input | Native open dialog, plus OS drag and drop. The chosen file is **copied into** app storage | SAF picker or camera. Copied into app storage |
| Camera | Usually absent or awkward | Primary path for receipt capture |
| Battery | Not a concern | OEM battery optimisation can kill scheduled work. Needs a user-facing warning |
| Share | Limited | System share sheet available for export |
| Biometrics | Windows Hello, if app lock is ever wanted | Fingerprint and face, if app lock is ever wanted |
| Haptics | None | Used for completion feedback. The old app uses Capacitor haptics |
| Sound | Available | Available, but must respect silent mode and audio focus |

### 7.4 Presentation

| Concern | Windows | Android |
|---|---|---|
| Density | Comfortable and compact both make sense; compact is common | Comfortable is the floor; compact still needs adequate touch targets |
| Font size | User setting plus OS scaling | System font scale must be respected, up to large accessibility sizes |
| Theme | App setting plus OS preference | App setting plus OS preference, plus dynamic colour if wanted |
| Tooltips | Yes | No |
| Scrollbars | Visible, draggable | Transient indicators |
| Elevation | Shadows work in light, borders carry dark | Same |
| Animations | Can be richer | Must respect reduced-motion and stay cheap on low-end devices |

### 7.5 Screens that need genuinely different designs, not adaptations

These cannot be one layout. Each needs two reference images with different structures.

| Screen | Why |
|---|---|
| S-21 Calendar week | 7 columns is unusable at phone width. Android shows one day with a week strip |
| S-07 Task workspace, table mode | A table becomes a card list |
| S-83 Search / command palette | Desktop is a keyboard-driven floating palette. Android is a full-screen search route where commands are secondary |
| S-06 Daily plan | Drag and drop versus tap-to-place |
| S-51 Notes | Three panes versus a drawer plus list plus route |
| S-77 Analytics | Chart variants, not scaled-down charts |
| S-46 / S-47 Focus | Android needs a foreground service with a persistent notification control surface. Windows keeps the timer in the single window, with native toasts at phase transitions. Same promise, different mechanism |
| S-88 Energy zones | Timeline dragging versus a list of time ranges |
| S-23 Heatmap | A full year fits on desktop, scrolls on Android |
| S-17 Eisenhower | 2x2 grid versus stacked accordion |
| S-11 Advanced filters | Filters beside results versus filters instead of results |
| S-60 Transaction form | Possible custom numeric keypad on Android |
| S-32 / S-56 Graphs | Edge creation by drag is not viable by touch |

---

## 8. Accessibility requirements

Non-negotiable, and cheaper to design in than to retrofit.

| Requirement | Detail |
|---|---|
| Contrast | Text and meaningful UI must meet contrast minimums in both themes. Dark themes fail this most often on secondary text |
| Colour is never the only signal | Priority, status, budget state, mood and rarity all currently rely on colour. Each needs a shape, icon or label too |
| Focus visibility | A visible focus ring on every focusable element, never removed |
| Touch target minimum | Applied without exception, including dense list rows and calendar cells |
| Screen reader labels | Every icon-only button, every chart (with a text summary), every progress indicator |
| Text scaling | The layout must survive the largest system font size without clipping |
| Reduced motion | Celebrations, transitions and the timer animation all need a reduced variant |
| Keyboard completeness | Every action reachable by keyboard on desktop, with no traps |
| Error announcement | Errors announced to assistive technology, not only shown visually |
| Time limits | No auto-dismissing content that carries information the user must act on |

---

## 9. Reference image checklist

What the design phase needs to produce, in a sensible order.

### Wave 1: Foundations
1. Colour ramps, light and dark, with all semantic roles
2. Type scale with all roles, including tabular figures
3. Spacing, radius, elevation, motion specification
4. Focus ring treatment on every surface
5. Icon set coverage

### Wave 2: Core components
6. Primitives state sheets (C-01 to C-10)
7. Form control state sheets (C-11 to C-24)
8. The task row, full state sheet, both platforms, both densities
9. Empty state variants, all five kinds
10. Error state variants, all four levels
11. Loading and skeleton patterns

### Wave 3: Shell and navigation
12. Desktop shell, sidebar expanded and collapsed
13. Android shell with bottom navigation
14. **The IA decision is made here**, through these images

### Wave 4: Core screens, both platforms, both themes
15. S-01 Today
16. S-07 Task workspace: list, board, table
17. S-08 Task detail
18. S-02 Quick capture
19. S-03 Inbox
20. S-83 Search and command palette

### Wave 5: Time
21. S-21 Calendar week, desktop and Android (different structures)
22. S-22 Calendar month
23. S-06 Daily plan, both interaction models
24. S-19 Recurring rule form with its live preview

### Wave 6: Habits, routine, focus
25. S-36 Habits
26. S-39 Routine
27. S-46 Focus, plus S-47 the floating widget, plus both notification surfaces (Android persistent control notification, Windows phase-transition toast)

### Wave 7: Finance
28. S-58 Finance dashboard
29. S-59 Transactions
30. S-60 Transaction form, including the Android keypad question
31. S-63 Budgets
32. S-65 Debts

### Wave 8: Everything else
33. Remaining screens in the order of the phased plan
34. Remaining overlays
35. Remaining domain components

### Per image, always
- Light and dark
- Desktop and Android, where the structure differs
- The realistic-content version and the overflow version (long titles, many tags, big numbers)
- The empty version

---

## 10. Open items

### 10.1 Resolved since the first draft

All five platform questions are now decided. Their effects are already applied throughout this document.

| Decision | Applied in |
|---|---|
| Real native Windows notifications, full parity | S-24, S-87, O-38, section 7.3 |
| MSIX primary distribution | S-90, S-96 |
| App-managed internal storage for working data; user-chosen locations for export and backup only | S-67, S-90, C-23, section 7.3 |
| Single window for v1 | S-46, S-47, section 7.2 |
| Sync intended later; schema sync-ready from v1 | `04-SYNC-READINESS.md` |

### 10.2 Resolved

Information architecture was resolved 2026-09-17 by the Desktop and Android shell designs, as this document always intended (`00-STAGE-A-DECISIONS.md` section 2.2, revision 4). Nothing here is still open.

Summary: desktop keeps a full 12-item sidebar (room for everything, no promotion needed). Android surfaces a 5-slot bottom nav — Today, Tasks, Calendar, Focus, More — with Focus promoted to a primary destination and everything else behind "More". This is a deliberate per-platform divergence: the two shells expose the same destinations at different navigation depths, not identical menus.
