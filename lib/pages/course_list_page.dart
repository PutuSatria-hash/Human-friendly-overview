import 'package:flutter/material.dart';

import '../app_theme.dart';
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
      appRoute<bool>(context, (_) => CourseFormPage(course: course)),
    );
    if (!mounted || saved != true) return;
    _reload();
  }

  Future<void> _openDetail(MataKuliah course) async {
    final id = course.id;
    if (id == null) return;
    await Navigator.push<bool>(
      context,
      appRoute<bool>(context, (_) => CourseDetailPage(courseId: id)),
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
              child: TextButton(
                onPressed: _reload,
                child: const Text('Daftar mata kuliah gagal dimuat. Coba lagi'),
              ),
            );
          }
          final courses = snapshot.data ?? const <MataKuliah>[];
          if (courses.isEmpty) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(18, 8, 18, 0),
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Text(
                    'Belum ada mata kuliah. Tekan tombol + untuk menambah.',
                  ),
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 92),
            itemCount: courses.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final course = courses[index];
              final subtitle = [
                if (course.dosen.isNotEmpty) course.dosen,
                if (course.hariKuliah.isNotEmpty) course.hariKuliah,
              ].join(' · ');
              return Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 17,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primaryContainer,
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    child: const Icon(Icons.menu_book_outlined, size: 17),
                  ),
                  title: Text(
                    course.nama,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: subtitle.isEmpty ? null : Text(subtitle),
                  onTap: () => _openDetail(course),
                  trailing: IconButton(
                    tooltip: 'Hapus',
                    onPressed: () => _delete(course),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'tambah-mata-kuliah',
        tooltip: 'Tambah mata kuliah',
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
