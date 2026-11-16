// Every public component, in every theme, density, platform and text scale,
// at a phone-sized and a desktop-sized view. Any Flutter exception (most
// importantly a RenderFlex overflow) fails the test, naming the component.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

typedef _Case = ({String name, Widget Function() build});

/// A constrained-width field is how these inputs are used; the width comes
/// from the view, so the test exercises the narrow case for real.
List<_Case> _components() {
  void noop() {}
  const options = [
    TfSelectOption(value: 1, label: 'Low'),
    TfSelectOption(value: 2, label: 'A fairly long option label for wrapping'),
  ];
  return <_Case>[
    (
      name: 'F-02 1 primary button',
      build: () => TfButton.primary(label: 'Create task', onPressed: noop),
    ),
    (
      name: 'F-02 2 secondary button',
      build: () => TfButton.secondary(label: 'Cancel', onPressed: noop),
    ),
    (
      name: 'F-02 3 tertiary button',
      build: () => TfButton.tertiary(label: 'More', onPressed: noop),
    ),
    (
      name: 'F-02 4 destructive button',
      build: () => TfButton.destructive(label: 'Delete', onPressed: noop),
    ),
    (
      name: 'F-02 4 disabled button',
      build: () => const TfButton.primary(
            label: 'Save',
            onPressed: null,
            disabledReason: 'Fill the title',
          ),
    ),
    (
      name: 'F-02 5 icon button',
      build: () => TfIconButton(
            icon: Icons.add,
            semanticLabel: 'Add',
            tooltip: 'Add',
            onPressed: noop,
          ),
    ),
    (
      name: 'F-02 6 text field',
      build: () => const TfTextField(hintText: 'Task name'),
    ),
    (
      name: 'F-02 6 text field error',
      build: () => const TfTextField(
            errorText: 'Please enter a task name that is not empty',
          ),
    ),
    (
      name: 'F-02 6 text field disabled',
      build: () => const TfTextField(
            enabled: false,
            hintText: 'Task name',
            disabledReason: 'Locked',
          ),
    ),
    (
      name: 'F-02 7 search field',
      build: () =>
          const TfSearchField(clearLabel: 'Clear', hintText: 'Search tasks'),
    ),
    (
      name: 'F-02 8 text area',
      build: () => const TfTextArea(hintText: 'Add more details'),
    ),
    (
      name: 'F-02 9 checkbox',
      build: () => TfCheckbox(
            value: true,
            onChanged: (_) {},
            label: 'A task with quite a long label that should wrap',
          ),
    ),
    (
      name: 'F-02 9 checkbox tristate',
      build: () => TfCheckbox(
            value: null,
            tristate: true,
            onChanged: (_) {},
            label: 'Select all',
          ),
    ),
    (
      name: 'F-02 10 radio group',
      build: () => TfRadioGroup<int>(
            groupValue: 1,
            onChanged: (_) {},
            children: const [
              TfRadio<int>(value: 1, label: 'Personal'),
              TfRadio<int>(value: 2, label: 'Work'),
            ],
          ),
    ),
    (
      name: 'F-02 11 toggle',
      build: () => TfToggle(
            value: true,
            onChanged: (_) {},
            label: 'Reminders enabled on this device',
          ),
    ),
    (
      name: 'F-02 12 select',
      build: () => TfSelect<int>(
            options: options,
            value: 2,
            onChanged: (_) {},
            emptyMessage: 'No options',
            hintText: 'Priority',
          ),
    ),
    (
      name: 'F-02 13 tabs',
      build: () => TfTabs(
            tabs: const [
              TfTab(label: 'Tasks', count: '12'),
              TfTab(label: 'Calendar'),
              TfTab(label: 'Analytics'),
              TfTab(label: 'Settings'),
            ],
            selectedIndex: 0,
            onChanged: (_) {},
          ),
    ),
    (
      name: 'F-02 14 segmented control',
      build: () => TfSegmentedControl<int>(
            segments: [
              for (var i = 0; i < 7; i++)
                TfSegment(value: i, label: 'Segment $i'),
            ],
            value: 0,
            onChanged: (_) {},
          ),
    ),
    (
      name: 'F-02 15 chips',
      build: () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              const TfChip(label: 'Project'),
              TfChip.selectable(
                label: 'Today',
                selected: true,
                onSelectedChanged: (_) {},
              ),
              TfChip.removable(
                label: 'High priority tag name',
                removeLabel: 'Remove',
                onRemove: noop,
              ),
              TfChip.add(label: 'Add tag', onAdd: noop),
              const TfChip(label: 'Coloured', color: Color(0xFF7A5AA8)),
            ],
          ),
    ),
    (
      name: 'F-02 16 top nav item',
      build: () => TfNavItem.top(
            icon: Icons.home,
            label: 'Home',
            selected: true,
            onPressed: noop,
          ),
    ),
    (
      name: 'F-02 17 sidebar nav item',
      build: () => TfNavItem.sidebar(
            icon: Icons.task_alt,
            label: 'Tasks',
            selected: false,
            count: 120,
            onPressed: noop,
          ),
    ),
    (
      name: 'F-02 17 sidebar nav item collapsed',
      build: () => TfNavItem.sidebar(
            icon: Icons.task_alt,
            label: 'Tasks',
            selected: true,
            collapsed: true,
            onPressed: noop,
          ),
    ),
    (
      name: 'F-02 18 bottom nav item',
      build: () => SizedBox(
            width: 72,
            child: TfNavItem.bottom(
              icon: Icons.home,
              label: 'Home',
              selected: true,
              showBadgeDot: true,
              badgeSemanticLabel: 'Updates',
              onPressed: noop,
            ),
          ),
    ),
    (
      name: 'F-02 19 tooltip',
      build: () => const TfTooltip(
            message: 'Create a new task',
            shortcutHint: 'Ctrl+N',
            child: Text('Hover me'),
          ),
    ),
    (
      name: 'F-02 20 badges',
      build: () => const Wrap(
            spacing: 8,
            children: [
              TfBadge.count(count: 120),
              TfBadge.label(label: 'Updated', variant: TfBadgeVariant.success),
              TfBadge.dot(semanticLabel: 'Unread'),
              TfCount(count: 7),
            ],
          ),
    ),
    (
      name: 'F-02 21 validation messages',
      build: () => const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TfValidationMessage(
                kind: TfValidationKind.success,
                message: 'Looks good',
              ),
              TfValidationMessage(
                kind: TfValidationKind.error,
                message:
                    'Please enter a valid email address that we can reach you on',
              ),
              TfValidationMessage(
                kind: TfValidationKind.warning,
                message: 'This field is required',
              ),
              TfValidationMessage(
                kind: TfValidationKind.info,
                message: 'Use at least 8 characters',
              ),
            ],
          ),
    ),
    (
      name: 'F-02 22 status indicators',
      build: () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final t in TfStatusTone.values)
                TfStatusIndicator(tone: t, label: 'Status ${t.name}'),
              const TfStatusIndicator.custom(
                color: Color(0xFF123456),
                label: 'In review',
              ),
            ],
          ),
    ),
    (
      name: 'priority indicators',
      build: () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final l in TfPriorityLevel.values)
                TfPriorityIndicator(
                    level: l, label: l.name, semanticLabel: l.name),
            ],
          ),
    ),
    (
      name: 'pills and ring (P12)',
      build: () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final l in TfPriorityLevel.values)
                TfPriorityIndicator.pill(
                    level: l, label: l.name, semanticLabel: l.name),
              for (final t in TfStatusTone.values)
                TfStatusIndicator.pill(tone: t, label: t.name),
              const TfSegmentedRing(
                done: 3,
                total: 7,
                semanticLabel: '3 of 7 done',
                child: Text('4'),
              ),
            ],
          ),
    ),
    (
      name: 'form field',
      build: () => const TfFormField(
            label: 'Title',
            markerText: 'Optional',
            helpText: 'Shown on the card',
            errorText: 'Required',
            child: TfTextField(hasError: true, reserveErrorSpace: false),
          ),
    ),
  ];
}

const _expectedComponentFiles = {
  'badge', 'button', 'checkbox', 'chip', 'form_field', 'nav_item',
  'priority_indicator', 'radio', 'search_field', 'segmented_control',
  'select', 'status_indicator', 'tabs', 'text_area', 'text_field', 'toggle',
  'tooltip', 'validation_message',
  // P1-T06, wave A: overlays and states.
  'adaptive_panel', 'banner', 'dialog', 'empty_state', 'error_state', 'menu',
  'overlay_scope', 'sheet', 'skeleton', 'toast', //
  // P1-T07, wave B: pickers and task components.
  'adaptive_picker', 'colour_picker', 'date_picker', 'due_label',
  'duration_field', 'entity_picker', 'icon_picker', 'recurrence_summary',
  'task_row', 'time_picker', //
  // P3-T04, wave C: time components.
  'now_line', 'energy_band', 'block_chip', 'time_grid', 'month_grid',
  'week_strip', 'timer_display', 'parsed_token_chip', 'kanban_board',
  'data_table', //
  // P7-T04, canvas foundation.
  'canvas_viewport', //
  // P12-T08, Today v2: the segmented progress ring.
  'segmented_ring', //
  'strike_sweep', // P16-L4
  'page_header', // P17-P: the shared page header
};

void main() {
  group('catalogue exports', () {
    test('lib/tf_ui.dart exports exactly the F-02 component files', () {
      final exported = RegExp(r"export 'src/components/(\w+)\.dart';")
          .allMatches(File('lib/tf_ui.dart').readAsStringSync())
          .map((m) => m.group(1)!)
          .toSet();
      expect(exported, _expectedComponentFiles);
    });

    test('all 22 F-02 items map to a public symbol', () {
      // Compiles only while each symbol is exported from tf_ui.dart.
      final byItem = <int, Object>{
        1: TfButton,
        2: TfButton,
        3: TfButton,
        4: TfButton,
        5: TfIconButton,
        6: TfTextField,
        7: TfSearchField,
        8: TfTextArea,
        9: TfCheckbox,
        10: TfRadio<int>,
        11: TfToggle,
        12: TfSelect<int>,
        13: TfTabs,
        14: TfSegmentedControl<int>,
        15: TfChip,
        16: TfNavItem,
        17: TfNavItem,
        18: TfNavItem,
        19: TfTooltip,
        20: TfBadge,
        21: TfValidationMessage,
        22: TfStatusIndicator,
      };
      expect(byItem.keys, List.generate(22, (i) => i + 1));
    });
  });

  group('catalogue renders without exceptions', () {
    const views = {
      'phone 360x640': Size(360, 640),
      'desktop 1280x800': Size(1280, 800),
    };
    for (final brightness in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        for (final platform in const [
          TargetPlatform.windows,
          TargetPlatform.android,
        ]) {
          for (final scale in const [1.0, 2.0]) {
            for (final view in views.entries) {
              final title =
                  '${brightness.key}, ${density.name}, ${platform.name}, '
                  'x$scale, ${view.key}';
              testWidgets(title, (tester) async {
                tester.view.physicalSize = view.value;
                tester.view.devicePixelRatio = 1;
                addTearDown(tester.view.reset);
                for (final c in _components()) {
                  await tester.pumpWidget(
                    tfHarness(
                      Align(
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                          width: view.value.width - 32,
                          child: c.build(),
                        ),
                      ),
                      brightness: brightness.value,
                      density: density,
                      platform: platform,
                      textScale: scale,
                      center: false,
                    ),
                  );
                  await tester.pumpAndSettle();
                  final error = tester.takeException();
                  expect(error, isNull, reason: 'component "${c.name}"');
                }
              });
            }
          }
        }
      }
    }
  });
}
