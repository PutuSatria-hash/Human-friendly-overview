import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/mata_kuliah.dart';

const courseDays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

class CourseFormPage extends StatefulWidget {
  const CourseFormPage({super.key, this.course});

  final MataKuliah? course;

  bool get isEditing => course != null;

  @override
  State<CourseFormPage> createState() => _CourseFormPageState();
}

class _CourseFormPageState extends State<CourseFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _dosen;
  String _hari = '';
  String? _duplicateError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final course = widget.course;
    _nama = TextEditingController(text: course?.nama ?? '');
    _dosen = TextEditingController(text: course?.dosen ?? '');
    _hari = course?.hariKuliah ?? '';
  }

  @override
  void dispose() {
    _nama.dispose();
    _dosen.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _duplicateError = null);
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _saving = true);
    final nama = _nama.text.trim();
    try {
      final taken = await AppDatabase.instance.nameTaken(
        nama,
        exceptId: widget.course?.id,
      );
      if (!mounted) return;
      if (taken) {
        setState(() {
          _duplicateError = 'Nama ini sudah dipakai.';
          _saving = false;
        });
        _formKey.currentState?.validate();
        return;
      }
      await AppDatabase.instance.saveCourse(
        MataKuliah(
          id: widget.course?.id,
          nama: nama,
          dosen: _dosen.text,
          hariKuliah: _hari,
        ),
      );
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan mata kuliah. $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = [
      '',
      ...courseDays,
      if (_hari.isNotEmpty && !courseDays.contains(_hari)) _hari,
    ];
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isEditing ? 'Ubah mata kuliah' : 'Tambah mata kuliah',
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                enabled: !_saving,
                controller: _nama,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    _duplicateError ?? validateCourseName(value),
                onChanged: (_) {
                  if (_duplicateError != null) {
                    setState(() => _duplicateError = null);
                  }
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                enabled: !_saving,
                controller: _dosen,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Dosen',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: days.contains(_hari) ? _hari : '',
                decoration: const InputDecoration(
                  labelText: 'Hari kuliah',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final day in days)
                    DropdownMenuItem(
                      value: day,
                      child: Text(day.isEmpty ? 'Belum diisi' : day),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _hari = value ?? ''),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
