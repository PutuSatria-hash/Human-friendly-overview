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
    this.themeAction,
  });

  final Future<List<Tugas>> tasks;
  final DateTime today;
  final VoidCallback onOpenTasks;
  final VoidCallback onRetry;
  final Widget? themeAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.small(
        heroTag: 'tambah-tugas-beranda',
        tooltip: 'Tambah tugas',
        onPressed: () => openTaskForm(context),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<List<Tugas>>(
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
        ),
      ),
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
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 76),
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 19,
              backgroundColor: Color(0xFF194BBF),
              foregroundColor: Colors.white,
              child: Text('RK', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Agenda Semester',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    'Ruang Kuliah',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            ?themeAction,
          ],
        ),
        const SizedBox(height: 14),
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
          const Card(child: ListTile(title: Text('Belum ada tugas mendatang.')))
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (index, task) in upcoming.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, indent: 12, endIndent: 12),
                  TaskCard(
                    key: ValueKey(task.id),
                    task: task,
                    today: today,
                    compact: true,
                  ),
                ],
              ],
            ),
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
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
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
    return TweenAnimationBuilder<double>(
      duration: motionDuration(context, 240),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: total == 0 ? 0 : done / total),
      builder: (context, progress, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 52,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 4,
                      strokeCap: StrokeCap.round,
                      backgroundColor: theme.colorScheme.outlineVariant,
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$done/$total',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Progres tugas', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        Text(
                          '${(progress * 100).round()}% selesai',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          '$done dari $total tugas selesai',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(4),
                      backgroundColor: theme.colorScheme.outlineVariant,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
