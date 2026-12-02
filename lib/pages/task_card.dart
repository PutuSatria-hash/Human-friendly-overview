import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../database/app_database.dart';
import '../models/tugas.dart';
import 'task_form_page.dart';

({Color background, Color foreground}) taskStatusColors(
  BuildContext context,
  StatusTugas status,
) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  return switch (status) {
    StatusTugas.besok => (
      background: dark ? const Color(0xFF52391E) : const Color(0xFFFFF0DA),
      foreground: dark ? const Color(0xFFFFCA8B) : const Color(0xFF834500),
    ),
    StatusTugas.terlambat => (
      background: dark ? const Color(0xFF552B36) : const Color(0xFFFFE9ED),
      foreground: dark ? const Color(0xFFFFC0C7) : const Color(0xFF9D2141),
    ),
    StatusTugas.selesai => (
      background: dark ? const Color(0xFF184339) : const Color(0xFFE4F5EC),
      foreground: dark ? const Color(0xFF9FE4CC) : const Color(0xFF185D49),
    ),
    StatusTugas.aktif => (
      background: theme.colorScheme.primaryContainer,
      foreground: theme.colorScheme.onPrimaryContainer,
    ),
  };
}

class TaskCard extends StatefulWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.today,
    this.compact = false,
  });

  final Tugas task;
  final DateTime today;
  final bool compact;

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard> {
  bool _busy = false;

  Future<void> _toggleCompleted(bool? value) async {
    if (_busy || value == null) return;
    setState(() => _busy = true);
    try {
      await AppDatabase.instance.setTaskCompleted(widget.task.id!, value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status tugas gagal disimpan. Coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final status = task.status(widget.today);
    final colors = taskStatusColors(context, status);
    final overdue =
        status == StatusTugas.terlambat || status == StatusTugas.besok;
    final scheme = Theme.of(context).colorScheme;
    final checkbox = Checkbox(
      value: task.selesai,
      semanticLabel: 'Tandai selesai, ${task.judul}',
      onChanged: _busy ? null : _toggleCompleted,
    );
    final edit = _busy ? null : () => openTaskForm(context, task: task);
    if (widget.compact) {
      return ListTile(
        dense: true,
        horizontalTitleGap: 4,
        contentPadding: const EdgeInsets.only(right: 12),
        leading: checkbox,
        onTap: edit,
        title: Text(task.judul),
        trailing: Text(
          formatDeadline(task.batasWaktu, includeYear: false),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: overdue ? colors.foreground : scheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: AnimatedContainer(
        duration: motionDuration(context, 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: overdue ? colors.foreground : scheme.outlineVariant,
              width: 3,
            ),
          ),
        ),
        child: ListTile(
          horizontalTitleGap: 4,
          contentPadding: const EdgeInsets.only(
            left: 4,
            right: 4,
            bottom: 5,
            top: 5,
          ),
          onTap: edit,
          leading: checkbox,
          title: Text(
            task.judul,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              decoration: task.selesai ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _Badge(
                    task.prioritas.label,
                    background: scheme.outlineVariant,
                    foreground: scheme.onSurface,
                  ),
                  if (task.namaMataKuliah case final course?)
                    _Badge(
                      course,
                      background: scheme.outlineVariant,
                      foreground: scheme.onSurfaceVariant,
                    ),
                  if (status != StatusTugas.aktif)
                    _Badge(
                      status.label,
                      background: colors.background,
                      foreground: colors.foreground,
                    ),
                ],
              ),
            ],
          ),
          trailing: IconButton(
            tooltip: 'Ubah tugas',
            onPressed: edit,
            icon: const Icon(Icons.more_vert),
          ),
        ),
      ),
    );
  }
}

class TaskTimelineEntry extends StatelessWidget {
  const TaskTimelineEntry({super.key, required this.task, required this.today});

  final Tugas task;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Stack(
      children: [
        Positioned(
          left: 46,
          top: 0,
          bottom: 0,
          child: SizedBox(
            width: 1,
            child: ColoredBox(color: scheme.outlineVariant),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 43,
              child: Padding(
                padding: const EdgeInsets.only(top: 12, right: 2),
                child: Text(
                  formatDeadline(task.batasWaktu, includeYear: false),
                  semanticsLabel: formatDeadline(task.batasWaktu),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(top: 16),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.selesai ? scheme.primary : scheme.surface,
                border: Border.all(color: scheme.primary),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TaskCard(task: task, today: today),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(
    this.label, {
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: motionDuration(context, 180),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foreground),
      ),
    );
  }
}
