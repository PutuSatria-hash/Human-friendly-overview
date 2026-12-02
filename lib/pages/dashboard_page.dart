import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/tugas.dart';
import 'task_card.dart';
import 'task_form_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.tasks,
    required this.today,
    required this.onOpenTasks,
    required this.onRetry,
  });

  final Future<List<Tugas>> tasks;
  final DateTime today;
  final VoidCallback onOpenTasks;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Tugas>>(
      future: tasks,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: onRetry,
              child: const Text('Gagal memuat ringkasan. Coba lagi'),
            ),
          );
        }
        final items = snapshot.data;
        if (items == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return _summary(context, items);
      },
    );
  }

  Widget _summary(BuildContext context, List<Tugas> items) {
    final active = items.where((task) => !task.selesai).toList();
    final overdue = active
        .where((task) => task.status(today) == StatusTugas.terlambat)
        .length;
    final upcoming = active
        .where((task) => !task.batasWaktu.isBefore(today))
        .take(3);
    final done = items.length - active.length;
    final theme = Theme.of(context);
    return ListView(
      key: const PageStorageKey('beranda'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
      children: [
        Text('Ruang Kuliah', style: theme.textTheme.headlineSmall),
        Text(
          'Agenda Semester',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        _ProgressCard(done: done, total: items.length),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Count(label: 'Belum selesai', value: active.length),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Count(label: 'Terlambat', value: overdue, overdue: true),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'Tenggat terdekat',
                style: theme.textTheme.titleMedium,
              ),
            ),
            TextButton(
              onPressed: onOpenTasks,
              child: const Text('Semua tugas'),
            ),
          ],
        ),
        if (upcoming.isEmpty)
          Card(
            child: ListTile(
              title: const Text('Belum ada tugas mendatang.'),
              trailing: IconButton(
                tooltip: 'Tambah tugas',
                onPressed: () => openTaskForm(context),
                icon: const Icon(Icons.add),
              ),
            ),
          ),
        for (final task in upcoming)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TaskCard(key: ValueKey(task.id), task: task, today: today),
          ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({
    required this.label,
    required this.value,
    this.overdue = false,
  });

  final String label;
  final int value;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: colors.onSurfaceVariant)),
            Text(
              '$value',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: overdue && value > 0
                    ? taskStatusColors(
                        context,
                        StatusTugas.terlambat,
                      ).foreground
                    : null,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 44,
              child: TweenAnimationBuilder<double>(
                duration: motionDuration(context, 240),
                curve: Curves.easeOutCubic,
                tween: Tween(begin: 0, end: total == 0 ? 0 : done / total),
                builder: (context, progress, child) =>
                    CircularProgressIndicator(
                      value: progress,
                      backgroundColor: theme.colorScheme.outlineVariant,
                    ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Progres tugas', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 3),
                  Text('$done dari $total tugas selesai'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
