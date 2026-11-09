/// A person as a small avatar and a name, used on cards and in pickers.
library;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

/// The first letter of [name], upper case; a placeholder for a blank one.
String initialOf(String name) {
  final t = name.trim();
  if (t.isEmpty) return '?';
  return String.fromCharCode(t.runes.first).toUpperCase();
}

class AssigneeChip extends StatelessWidget {
  const AssigneeChip({super.key, required this.person, this.showName = true});

  final AssigneeRow person;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final avatar = (person.avatar ?? '').trim();
    final circle = Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.surfaceSubtle,
        border: Border.all(color: c.borderDivider),
      ),
      child: Text(
        avatar.isEmpty ? initialOf(person.name) : avatar,
        style: text.labelSmall,
      ),
    );
    return Semantics(
      label: person.name,
      child: ExcludeSemantics(
        child: showName
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  circle,
                  const SizedBox(width: TfSpacing.s2),
                  Flexible(
                    child: Text(
                      person.name,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ),
                ],
              )
            : circle,
      ),
    );
  }
}
