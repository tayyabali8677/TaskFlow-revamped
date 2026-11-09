/// The P7 extensions of the task detail, below the subtasks: custom fields
/// now; assignee, votes and story points join them (P7-T07). Each part
/// isolates its own errors.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../custom_fields/task_fields_section.dart';
import '../../people/task_people_section.dart';
import 'own_task_write.dart';

class TaskExtrasSection extends StatelessWidget {
  const TaskExtrasSection({
    super.key,
    required this.taskId,
    required this.ownWrite,
  });

  final String taskId;
  final OwnTaskWrite ownWrite;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TaskPeopleSection(taskId: taskId, ownWrite: ownWrite),
        const SizedBox(height: TfSpacing.s6),
        TaskFieldsSection(taskId: taskId, ownWrite: ownWrite),
        const SizedBox(height: TfSpacing.s6),
      ],
    );
  }
}
