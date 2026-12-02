import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../database/app_database.dart';
import '../models/mata_kuliah.dart';
import '../models/tugas.dart';
import 'course_form_page.dart';
import 'delete_course.dart';
import 'task_card.dart';
import 'task_form_page.dart';

class CourseDetailPage extends StatefulWidget {
  const CourseDetailPage({super.key, required this.courseId});

  final int courseId;

  @override
  State<CourseDetailPage> createState() => _CourseDetailPageState();
}

class _CourseDetailPageState extends State<CourseDetailPage> {
  final _database = AppDatabase.instance;
  late Future<({MataKuliah? course, List<Tugas> tasks})> _future;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
    _database.changes.addListener(_reload);
  }

  @override
  void dispose() {
    _database.changes.removeListener(_reload);
    super.dispose();
  }

  Future<({MataKuliah? course, List<Tugas> tasks})> _load() async {
    final course = await _database.courseById(widget.courseId);
    if (course == null) return (course: null, tasks: const <Tugas>[]);
    final tasks = await _database.listTasks(courseId: widget.courseId);
    return (course: course, tasks: tasks);
  }

  void _reload() => setState(() {
    _future = _load();
  });

  Future<void> _delete(MataKuliah course) async {
    if (_deleting) return;
    setState(() => _deleting = true);
    try {
      final deleted = await deleteCourseWithRules(context, course);
      if (deleted && mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mata kuliah gagal dihapus. Coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final course = data?.course;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail mata kuliah'),
            actions: [
              if (course != null) ...[
                IconButton(
                  tooltip: 'Ubah',
                  onPressed: _deleting
                      ? null
                      : () => Navigator.of(context).push(
                          appRoute<bool>(
                            context,
                            (_) => CourseFormPage(course: course),
                          ),
                        ),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  onPressed: _deleting ? null : () => _delete(course),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
          body: switch (snapshot) {
            AsyncSnapshot(hasError: true) => Center(
              child: TextButton(
                onPressed: _reload,
                child: const Text('Detail gagal dimuat. Coba lagi'),
              ),
            ),
            AsyncSnapshot(hasData: false) => const Center(
              child: CircularProgressIndicator(),
            ),
            _ when course == null => const Center(
              child: Text('Mata kuliah tidak ditemukan.'),
            ),
            _ => _details(context, course, data!.tasks),
          },
          floatingActionButton: course == null
              ? null
              : FloatingActionButton(
                  heroTag: 'tambah-tugas-mata-kuliah',
                  tooltip: 'Tambah tugas',
                  onPressed: () =>
                      openTaskForm(context, courseId: widget.courseId),
                  child: const Icon(Icons.add),
                ),
        );
      },
    );
  }

  Widget _details(BuildContext context, MataKuliah course, List<Tugas> tasks) {
    final theme = Theme.of(context);
    final done = tasks.where((task) => task.selesai).length;
    final today = dateOnly(DateTime.now());
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 92),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(course.nama, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Dosen: ${course.dosen.isEmpty ? 'Belum diisi' : course.dosen}',
                ),
                Text(
                  'Hari kuliah: ${course.hariKuliah.isEmpty ? 'Belum diisi' : course.hariKuliah}',
                ),
                const SizedBox(height: 12),
                Text('Progres mata kuliah', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '$done dari ${tasks.length} tugas selesai',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text('${tasks.length - done} tugas belum selesai'),
                const SizedBox(height: 10),
                TweenAnimationBuilder<double>(
                  duration: motionDuration(context, 240),
                  curve: Curves.easeOutCubic,
                  tween: Tween(
                    begin: 0,
                    end: tasks.isEmpty ? 0 : done / tasks.length,
                  ),
                  builder: (context, progress, child) =>
                      LinearProgressIndicator(
                        value: progress,
                        borderRadius: BorderRadius.circular(8),
                      ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('Tugas mata kuliah', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (tasks.isEmpty) const Text('Belum ada tugas untuk mata kuliah ini.'),
        for (final task in tasks)
          TaskTimelineEntry(key: ValueKey(task.id), task: task, today: today),
      ],
    );
  }
}
