import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/mata_kuliah.dart';
import '../models/tanda_tugas.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';
import '../theme/app_theme.dart';
import 'course_form_page.dart';
import 'task_detail_page.dart';
import 'task_form_page.dart';

class CourseDetailPage extends StatefulWidget {
  const CourseDetailPage({super.key, required this.courseId});

  final int courseId;

  @override
  State<CourseDetailPage> createState() => _CourseDetailPageState();
}

class _CourseDetailPageState extends State<CourseDetailPage> {
  MataKuliah? _course;
  List<Tugas> _tasks = [];
  bool _loading = true;
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await AppDatabase.open();
    final course = await db.getMataKuliah(widget.courseId);
    if (!mounted) {
      return;
    }
    if (course == null) {
      setState(() {
        _loading = false;
        _missing = true;
      });
      return;
    }
    final tasks = await db.getTugasByMataKuliah(widget.courseId);
    if (!mounted) {
      return;
    }
    setState(() {
      _course = course;
      _tasks = tasks;
      _loading = false;
      _missing = false;
    });
  }

  Future<void> _edit() async {
    final course = _course;
    if (course == null) {
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CourseFormPage(course: course)),
    );
    if (saved == true) {
      await _load();
    }
  }

  Future<void> _delete() async {
    final course = _course;
    final id = course?.id;
    if (course == null || id == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus mata kuliah?'),
          content: Text(
            'Mata kuliah "${course.nama}" akan dihapus dan tidak bisa dikembalikan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    try {
      await (await AppDatabase.open()).deleteMataKuliah(id);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on CourseHasTasksException catch (error) {
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Tidak bisa dihapus'),
            content: Text(error.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Mengerti'),
              ),
            ],
          );
        },
      );
    }
  }

  Future<void> _addTask() async {
    final course = _course;
    if (course == null) {
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TaskFormPage(mataKuliahAwal: course.id),
      ),
    );
    if (saved == true) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_missing || _course == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mata kuliah')),
        body: const Center(child: Text('Mata kuliah tidak ditemukan.')),
      );
    }
    final course = _course!;
    final selesai = _tasks.where((task) => task.selesai).length;
    final total = _tasks.length;
    final info = [
      if (course.dosen.isNotEmpty) course.dosen,
      if (course.hariKuliah.isNotEmpty) course.hariKuliah,
    ].join(' · ');

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: AppBar(
        backgroundColor: colors.canvas,
        foregroundColor: colors.text,
        title: Text(course.nama),
        actions: [
          IconButton(
            tooltip: 'Ubah',
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Hapus',
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        children: [
          if (info.isNotEmpty)
            Text(info, style: TextStyle(color: colors.muted)),
          const SizedBox(height: 12),
          Text(
            '$selesai dari $total tugas selesai',
            style: TextStyle(color: colors.text, fontSize: 16),
          ),
          const SizedBox(height: 16),
          if (_tasks.isEmpty)
            Text(
              'Belum ada tugas untuk mata kuliah ini.',
              style: TextStyle(color: colors.muted),
            )
          else
            for (final tugas in _tasks)
              _TaskRow(
                tugas: tugas,
                onOpen: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TaskDetailPage(tugas: tugas),
                    ),
                  );
                  await _load();
                },
              ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah tugas',
        onPressed: _addTask,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.tugas, required this.onOpen});

  final Tugas tugas;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mark = warnaTanda(tandaTugas(tugas, DateTime.now()));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: mark ?? colors.line, width: mark == null ? 1 : 2),
        ),
        child: ListTile(
          onTap: onOpen,
          title: Text(
            tugas.judul,
            style: TextStyle(
              color: colors.text,
              decoration: tugas.selesai ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Text(
            '${formatTanggal(tugas.batasWaktu)} · ${tugas.prioritas.label}',
            style: TextStyle(color: colors.muted),
          ),
        ),
      ),
    );
  }
}
