import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/mata_kuliah.dart';
import 'course_form_page.dart';
import 'delete_course.dart';

class CourseDetailPage extends StatefulWidget {
  const CourseDetailPage({super.key, required this.courseId});

  final int courseId;

  @override
  State<CourseDetailPage> createState() => _CourseDetailPageState();
}

class _CourseDetailPageState extends State<CourseDetailPage> {
  late Future<({MataKuliah? course, int total, int selesai})> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<({MataKuliah? course, int total, int selesai})> _load() async {
    final course = await AppDatabase.instance.courseById(widget.courseId);
    if (course == null) return (course: null, total: 0, selesai: 0);
    final progress = await AppDatabase.instance.taskProgress(widget.courseId);
    return (course: course, total: progress.total, selesai: progress.selesai);
  }

  Future<void> _edit(MataKuliah course) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CourseFormPage(course: course)),
    );
    if (!mounted || saved != true) return;
    setState(() {
      _future = _load();
    });
  }

  Future<void> _delete(MataKuliah course) async {
    final deleted = await deleteCourseWithRules(context, course);
    if (deleted && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final data = snapshot.data;
        final course = data?.course;
        if (snapshot.hasError || course == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail mata kuliah')),
            body: const Center(child: Text('Mata kuliah tidak ditemukan.')),
          );
        }
        final total = data?.total ?? 0;
        final selesai = data?.selesai ?? 0;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail mata kuliah'),
            actions: [
              IconButton(
                tooltip: 'Ubah',
                onPressed: () => _edit(course),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Hapus',
                onPressed: () => _delete(course),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                course.nama,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                'Dosen: ${course.dosen.isEmpty ? 'Belum diisi' : course.dosen}',
              ),
              const SizedBox(height: 8),
              Text(
                'Hari kuliah: ${course.hariKuliah.isEmpty ? 'Belum diisi' : course.hariKuliah}',
              ),
              const SizedBox(height: 16),
              Text('$selesai dari $total tugas selesai'),
            ],
          ),
        );
      },
    );
  }
}
