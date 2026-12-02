import 'package:flutter/material.dart';

import '../models/task.dart';
import '../theme/mindora_theme.dart';
import '../utils/format.dart';
import 'mindora_widgets.dart';

/// Title, priority, due date and planned sessions. Used to add and to edit a task.
class TaskForm extends StatefulWidget {
  const TaskForm({
    super.key,
    this.initial,
    required this.submitLabel,
    required this.onSubmit,
    this.focusNode,
  });

  final Task? initial;
  final String submitLabel;
  final FocusNode? focusNode;

  /// Returns true when saved, so the form can clear itself.
  final Future<bool> Function(TaskDraft draft) onSubmit;

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  late final _title = TextEditingController(text: widget.initial?.title);
  late Priority _priority = widget.initial?.priority ?? Priority.medium;
  late DateTime? _due = widget.initial?.dueAt;
  late int _sessions = widget.initial?.plannedSessions ?? 1;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  bool _isDay(int offset) {
    if (_due == null) return false;
    final day = dateOnly(DateTime.now()).add(Duration(days: offset));
    return dateOnly(_due!) == day;
  }

  void _setDay(int offset) {
    final day = dateOnly(DateTime.now()).add(Duration(days: offset));
    setState(() => _due = _withTimeOf(day, _due));
  }

  /// Keeps the time already chosen when the day changes.
  DateTime _withTimeOf(DateTime day, DateTime? old) =>
      old != null && hasTime(old) ? DateTime(day.year, day.month, day.day, old.hour, old.minute) : endOfDay(day);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _due ?? now,
      firstDate: dateOnly(now).subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => _due = _withTimeOf(picked, _due));
  }

  Future<void> _pickTime() async {
    final base = _due ?? endOfDay(DateTime.now());
    final picked = await showTimePicker(
      context: context,
      initialTime: hasTime(base) ? TimeOfDay.fromDateTime(base) : const TimeOfDay(hour: 17, minute: 0),
    );
    if (picked != null) {
      setState(() => _due = DateTime(base.year, base.month, base.day, picked.hour, picked.minute));
    }
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      showMessage(context, 'Please enter what needs doing.');
      return;
    }
    setState(() => _saving = true);
    final saved = await widget.onSubmit(
      TaskDraft(title: title, priority: _priority, dueAt: _due, plannedSessions: _sessions),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved && widget.initial == null) {
      _title.clear();
      setState(() {
        _priority = Priority.medium;
        _due = null;
        _sessions = 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final customDue = _due != null && !_isDay(0) && !_isDay(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _title,
          focusNode: widget.focusNode,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(hintText: 'What needs doing?', counterText: ''),
        ),
        const SizedBox(height: 10),
        _label('Priority'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final pr in Priority.values)
              MChip(
                label: pr.label,
                selected: _priority == pr,
                onTap: () => setState(() => _priority = pr),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _label('Due'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MChip(label: 'No date', selected: _due == null, onTap: () => setState(() => _due = null)),
            MChip(label: 'Today', selected: _isDay(0), onTap: () => _setDay(0)),
            MChip(label: 'Tomorrow', selected: _isDay(1), onTap: () => _setDay(1)),
            MChip(
              label: customDue ? formatShortDate(_due!) : 'Pick date…',
              selected: customDue,
              onTap: _pickDate,
            ),
            if (_due != null)
              MChip(
                label: hasTime(_due!) ? formatTime(_due!) : 'Add time',
                selected: hasTime(_due!),
                onTap: _pickTime,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Text('Focus sessions planned', style: TextStyle(color: p.ink))),
            IconButton(
              tooltip: 'Fewer sessions',
              onPressed: _sessions > 1 ? () => setState(() => _sessions--) : null,
              icon: const Icon(Icons.remove_circle_outline),
              color: p.deep,
            ),
            Text('$_sessions', style: serif(size: 18, color: p.ink)),
            IconButton(
              tooltip: 'More sessions',
              onPressed: _sessions < 20 ? () => setState(() => _sessions++) : null,
              icon: const Icon(Icons.add_circle_outline),
              color: p.deep,
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: p.onDeep),
                )
              : Text(widget.submitLabel),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: TextStyle(fontSize: 12, color: context.palette.muted)),
      );
}
