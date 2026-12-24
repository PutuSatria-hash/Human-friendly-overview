import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/mata_kuliah.dart';
import '../theme/app_theme.dart';
import 'course_detail_page.dart';
import 'course_form_page.dart';

class CourseListPage extends StatefulWidget {
  const CourseListPage({super.key});

  @override
  State<CourseListPage> createState() => CourseListPageState();
}

class CourseListPageState extends State<CourseListPage> {
  List<MataKuliah> _courses = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    try {
      final courses = await (await AppDatabase.open()).getAllMataKuliah();
      if (!mounted) {
        return;
      }
      setState(() {
        _courses = courses;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Daftar mata kuliah gagal dimuat.';
      });
    }
  }

  Future<void> openForm({MataKuliah? course}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CourseFormPage(course: course)),
    );
    if (saved == true) {
      await reload();
    }
  }

  Future<void> _openDetail(MataKuliah course) async {
    final id = course.id;
    if (id == null) {
      return;
    }
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CourseDetailPage(courseId: id)),
    );
    // Detail bisa mengubah nama mata kuliah tanpa menutup layar, jadi daftar
    // selalu dimuat ulang saat kembali, bukan hanya ketika hasilnya true.
    if (mounted) {
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: reload, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (_courses.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Belum ada mata kuliah. Tekan tombol + untuk menambah.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: _courses.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final course = _courses[index];
          final info = [
            if (course.dosen.isNotEmpty) course.dosen,
            if (course.hariKuliah.isNotEmpty) course.hariKuliah,
          ].join(' · ');
          return Material(
            color: colors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: colors.line),
            ),
            child: ListTile(
              title: Text(course.nama, style: TextStyle(color: colors.text)),
              subtitle: info.isEmpty
                  ? null
                  : Text(info, style: TextStyle(color: colors.muted)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openDetail(course),
            ),
          );
        },
      ),
    );
  }
}
