import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../database/app_database.dart';
import '../models/mata_kuliah.dart';
import '../models/tugas.dart';
import 'course_form_page.dart';

Future<bool?> openTaskForm(
  BuildContext context, {
  Tugas? task,
  int? courseId,
}) => Navigator.of(context).push(
  appRoute<bool>(context, (_) => TaskFormPage(task: task, courseId: courseId)),
);

class TaskFormPage extends StatefulWidget {
  const TaskFormPage({super.key, this.task, this.courseId});

  final Tugas? task;
  final int? courseId;

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  final _form = GlobalKey<FormState>();
  final _database = AppDatabase.instance;
  late Future<List<MataKuliah>> _courses;
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _deadlineField;
  int? _courseId;
  late Prioritas _priority;
  DateTime? _deadline;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _courses = _database.listCourses();
    _title = TextEditingController(text: task?.judul);
    _description = TextEditingController(text: task?.deskripsi);
    _deadline = task?.batasWaktu;
    _deadlineField = TextEditingController(
      text: task == null ? '' : formatDeadline(task.batasWaktu),
    );
    _courseId = task?.mataKuliahId ?? widget.courseId;
    _priority = task?.prioritas ?? Prioritas.sedang;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _deadlineField.dispose();
    super.dispose();
  }

  void _loadCourses() => setState(() {
    _courses = _database.listCourses();
  });

  Future<void> _addCourse() async {
    final saved = await Navigator.of(context)
        .push(appRoute<bool>(context, (_) => const CourseFormPage()));
    if (mounted && saved == true) _loadCourses();
  }

  String? _validateDeadline(String? _) {
    final deadline = _deadline;
    if (deadline == null) return 'Pilih batas waktu.';
    final original = widget.task?.batasWaktu;
    if (deadline.isBefore(dateOnly(DateTime.now())) && deadline != original) {
      return 'Batas waktu tidak boleh lewat.';
    }
    return null;
  }

  Future<void> _pickDeadline() async {
    final today = dateOnly(DateTime.now());
    final current = _deadline;
    final picked = await showDatePicker(
      context: context,
      initialDate: current != null && !current.isBefore(today)
          ? current
          : today,
      firstDate: today,
      lastDate: DateTime(9999, 12, 31),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: 'Pilih batas waktu',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (!mounted || picked == null) return;
    _deadline = picked;
    _deadlineField.text = formatDeadline(picked);
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await _database.saveTask(
        Tugas(
          id: widget.task?.id,
          mataKuliahId: _courseId!,
          judul: _title.text,
          deskripsi: _description.text,
          batasWaktu: _deadline!,
          prioritas: _priority,
          selesai: widget.task?.selesai ?? false,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tugas gagal disimpan. Coba lagi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.task == null ? 'Tambah tugas' : 'Ubah tugas'),
        ),
        body: FutureBuilder<List<MataKuliah>>(
          future: _courses,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: _loadCourses,
                  child: const Text('Gagal memuat mata kuliah. Coba lagi'),
                ),
              );
            }
            final courses = snapshot.data;
            if (courses == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (courses.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const Text('Tambahkan mata kuliah sebelum mencatat tugas.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _addCourse,
                    child: const Text('Tambah mata kuliah'),
                  ),
                ],
              );
            }
            return _fields(courses);
          },
        ),
      ),
    );
  }

  Widget _fields(List<MataKuliah> courses) {
    final priorityField = DropdownButtonFormField<Prioritas>(
      initialValue: _priority,
      decoration: const InputDecoration(labelText: 'Prioritas'),
      items: [
        for (final value in Prioritas.values)
          DropdownMenuItem(value: value, child: Text(value.label)),
      ],
      onChanged: _saving
          ? null
          : (value) {
              if (value != null) _priority = value;
            },
    );
    final courseField = DropdownButtonFormField<int>(
      initialValue: courses.any((course) => course.id == _courseId)
          ? _courseId
          : null,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Mata kuliah'),
      hint: const Text('Pilih'),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      items: [
        for (final course in courses)
          DropdownMenuItem(
            value: course.id,
            child: Text(course.nama, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: _saving ? null : (value) => _courseId = value,
      validator: (value) => value == null ? 'Pilih mata kuliah.' : null,
    );
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextFormField(
            controller: _title,
            enabled: !_saving,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Judul',
              hintText: 'Apa yang perlu dikerjakan?',
            ),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Judul wajib diisi.' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _deadlineField,
            enabled: !_saving,
            readOnly: true,
            onTap: _pickDeadline,
            decoration: const InputDecoration(
              labelText: 'Batas waktu',
              hintText: 'Pilih tanggal',
              suffixIcon: Icon(Icons.calendar_today_outlined),
            ),
            validator: _validateDeadline,
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
              if (constraints.maxWidth < 280 || scale > 1.25) {
                return Column(
                  children: [
                    priorityField,
                    const SizedBox(height: 14),
                    courseField,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: priorityField),
                  const SizedBox(width: 10),
                  Expanded(child: courseField),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _description,
            enabled: !_saving,
            textCapitalization: TextCapitalization.sentences,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Deskripsi',
              hintText: 'Tambahkan catatan',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      ),
    );
  }
}
