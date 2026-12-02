import 'package:flutter/material.dart';

import '../models/task.dart';
import '../theme/mindora_theme.dart';

Color priorityColor(BuildContext context, Priority p) => switch (p) {
      Priority.high => context.palette.red,
      Priority.medium => context.palette.gold,
      Priority.low => context.palette.low,
    };

/// One task row: check circle, title + details, priority dot.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.subtitle,
    required this.onToggle,
    this.onTap,
    this.showDivider = true,
  });

  final Task task;
  final String subtitle;
  final VoidCallback onToggle;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final done = task.isDone;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: showDivider ? Border(bottom: BorderSide(color: p.line)) : null,
        ),
        child: Row(
          children: [
            Semantics(
              checked: done,
              label: done ? 'Mark not done' : 'Mark done',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? p.deep : Colors.transparent,
                      border: Border.all(color: done ? p.deep : p.sage, width: 2),
                    ),
                    child: done ? Icon(Icons.check, size: 14, color: p.onDeep) : null,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 15,
                      color: done ? p.muted : p.ink,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: p.muted)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? p.low : priorityColor(context, task.priority),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
