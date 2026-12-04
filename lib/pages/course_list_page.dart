import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/mata_kuliah.dart';
import 'course_detail_page.dart';
import 'course_form_page.dart';
import 'delete_course.dart';

class CourseListPage extends StatefulWidget {
  const CourseListPage({super.key});

  @override
  State<CourseListPage> createState() => _CourseListPageState();
}

class _CourseListPageState extends State<CourseListPage> {
  late Future<List<MataKuliah>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppDatabase.instance.listCourses();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = AppDatabase.instance.listCourses();
    });
  }

  Future<void> _openForm({MataKuliah? course}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CourseFormPage(course: course)),
    );
    if (!mounted || saved != true) return;
    _reload();
  }

  Future<void> _openDetail(MataKuliah course) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailPage(courseId: course.id!)),
    );
    if (!mounted) return;
    _reload();
  }

  Future<void> _delete(MataKuliah course) async {
    final deleted = await deleteCourseWithRules(context, course);
    if (!mounted || !deleted) return;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<MataKuliah>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Daftar mata kuliah gagal dimuat.\n${snapshot.error}',
                ),
              ),
            );
          }
          final courses = snapshot.data ?? const <MataKuliah>[];
          if (courses.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada mata kuliah. Tekan tombol + untuk menambah.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: courses.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final course = courses[index];
              final subtitle = [
                if (course.dosen.isNotEmpty) course.dosen,
                if (course.hariKuliah.isNotEmpty) course.hariKuliah,
              ].join(' · ');
              return ListTile(
                title: Text(course.nama),
                subtitle: subtitle.isEmpty ? null : Text(subtitle),
                onTap: () => _openDetail(course),
                trailing: IconButton(
                  tooltip: 'Hapus',
                  onPressed: () => _delete(course),
                  icon: const Icon(Icons.delete_outline),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah mata kuliah',
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
