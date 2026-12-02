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
  const TaskCard({super.key, required this.task, required this.today});

  final Tugas task;
  final DateTime today;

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
          contentPadding: const EdgeInsets.only(
            left: 4,
            right: 4,
            bottom: 5,
            top: 5,
          ),
          onTap: _busy ? null : () => openTaskForm(context, task: task),
          leading: Checkbox(
            value: task.selesai,
            semanticLabel: 'Tandai selesai, ${task.judul}',
            onChanged: _busy ? null : _toggleCompleted,
          ),
          title: Text(
            task.judul,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              decoration: task.selesai ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                [
                  ?task.namaMataKuliah,
                  formatDeadline(task.batasWaktu),
                ].join(' · '),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _Badge(
                    task.prioritas.label,
                    background: scheme.outlineVariant,
                    foreground: scheme.onSurface,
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
            onPressed: _busy ? null : () => openTaskForm(context, task: task),
            icon: const Icon(Icons.edit_outlined),
          ),
        ),
      ),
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
