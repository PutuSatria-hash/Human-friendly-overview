import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../database/app_database.dart';
import '../models/tugas.dart';
import 'task_card.dart';
import 'task_form_page.dart';

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key, this.tasks, this.today, this.onRetry});

  final Future<List<Tugas>>? tasks;
  final DateTime? today;
  final VoidCallback? onRetry;

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final _database = AppDatabase.instance;
  Future<List<Tugas>>? _tasks;
  FilterTugas _filter = FilterTugas.semua;

  @override
  void initState() {
    super.initState();
    _database.changes.addListener(_reloadIfStandalone);
    if (widget.tasks == null) _tasks = _database.listTasks();
  }

  @override
  void didUpdateWidget(covariant TaskListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tasks != null && widget.tasks == null) {
      _tasks = _database.listTasks();
    }
  }

  @override
  void dispose() {
    _database.changes.removeListener(_reloadIfStandalone);
    super.dispose();
  }

  void _reloadIfStandalone() {
    if (widget.tasks != null) return;
    setState(() {
      _tasks = _database.listTasks();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<Tugas>>(
        future: widget.tasks ?? _tasks,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: widget.onRetry ?? _reloadIfStandalone,
                child: const Text('Gagal memuat tugas. Coba lagi'),
              ),
            );
          }
          final items = snapshot.data;
          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return _taskList(context, items);
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'tambah-tugas',
        tooltip: 'Tambah tugas',
        onPressed: () => openTaskForm(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _taskList(BuildContext context, List<Tugas> items) {
    final today = widget.today ?? dateOnly(DateTime.now());
    final filtered = items
        .where((task) => _filter.matches(task, today))
        .toList();
    final theme = Theme.of(context);
    return ListView(
      key: const PageStorageKey('tugas'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 92),
      children: [
        Text(
          'Diurutkan dari tenggat terdekat.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Wrap(
              spacing: 4,
              runSpacing: 2,
              children: [
                for (final filter in FilterTugas.values)
                  ChoiceChip(
                    label: Text(filter.label),
                    selected: _filter == filter,
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _filter == filter
                          ? Colors.white
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    backgroundColor: Colors.transparent,
                    selectedColor: const Color(0xFF194BBF),
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    chipAnimationStyle: ChipAnimationStyle(
                      selectAnimation: AnimationStyle(
                        duration: motionDuration(context, 160),
                        reverseDuration: motionDuration(context, 160),
                      ),
                    ),
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                items.isEmpty
                    ? 'Belum ada tugas. Tekan tombol + untuk menambah.'
                    : 'Tidak ada tugas untuk filter ini.',
              ),
            ),
          ),
        for (final task in filtered)
          TaskTimelineEntry(key: ValueKey(task.id), task: task, today: today),
      ],
    );
  }
}
