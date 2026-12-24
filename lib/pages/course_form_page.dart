import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/mata_kuliah.dart';
import '../theme/app_theme.dart';

class CourseFormPage extends StatefulWidget {
  const CourseFormPage({super.key, this.course});

  final MataKuliah? course;

  @override
  State<CourseFormPage> createState() => _CourseFormPageState();
}

class _CourseFormPageState extends State<CourseFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _dosen;
  late final TextEditingController _hari;
  String? _nameError;
  bool _saving = false;

  bool get _editing => widget.course != null;

  @override
  void initState() {
    super.initState();
    final course = widget.course;
    _nama = TextEditingController(text: course?.nama ?? '');
    _dosen = TextEditingController(text: course?.dosen ?? '');
    _hari = TextEditingController(text: course?.hariKuliah ?? '');
  }

  @override
  void dispose() {
    _nama.dispose();
    _dosen.dispose();
    _hari.dispose();
    super.dispose();
  }

  String? _validateNama(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama wajib diisi.';
    }
    return _nameError;
  }

  Future<void> _save() async {
    setState(() => _nameError = null);
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    final course = MataKuliah(
      id: widget.course?.id,
      nama: _nama.text.trim(),
      dosen: _dosen.text.trim(),
      hariKuliah: _hari.text.trim(),
    );
    try {
      final db = await AppDatabase.open();
      if (_editing) {
        await db.updateMataKuliah(course);
      } else {
        await db.insertMataKuliah(course);
      }
      if (!mounted) {
        return;
      }
      // Pastikan rute form masih aktif sebelum menutup, seperti di form tugas.
      final route = ModalRoute.of(context);
      if (route == null || !route.isCurrent) {
        setState(() => _saving = false);
        return;
      }
      Navigator.of(context).pop(true);
    } on DuplicateCourseNameException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _nameError = error.message;
      });
      _formKey.currentState!.validate();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mata kuliah gagal disimpan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Back ditahan selama menyimpan supaya daftar mata kuliah tidak ditinggal
    // tanpa hasil simpan dan tanpa reload.
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: colors.canvas,
        appBar: AppBar(
          backgroundColor: colors.canvas,
          foregroundColor: colors.text,
          automaticallyImplyLeading: !_saving,
          title: Text(_editing ? 'Ubah mata kuliah' : 'Tambah mata kuliah'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _nama,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  border: OutlineInputBorder(),
                ),
                validator: _validateNama,
                onChanged: (_) {
                  if (_nameError != null) {
                    setState(() => _nameError = null);
                  }
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dosen,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Dosen',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _hari,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Hari kuliah',
                  border: OutlineInputBorder(),
                ),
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
