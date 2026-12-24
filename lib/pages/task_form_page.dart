import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/mata_kuliah.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';
import '../services/task_reminder.dart';
import '../theme/app_theme.dart';
import 'course_form_page.dart';

String? validateJudul(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Judul wajib diisi.';
  }
  return null;
}

String? validateBatasWaktu(
  DateTime? value, {
  DateTime? today,
  DateTime? existing,
}) {
  if (value == null) {
    return 'Pilih batas waktu.';
  }
  final now = dateOnly(today ?? DateTime.now());
  if (dateOnly(value).isBefore(now)) {
    // Tenggat lama yang sudah lewat boleh dipertahankan saat mengubah tugas,
    // supaya judul atau catatan masih bisa diperbaiki.
    if (existing != null && isSameDay(dateOnly(value), dateOnly(existing))) {
      return null;
    }
    return 'Batas waktu tidak boleh tanggal yang sudah lewat.';
  }
  return null;
}

String? validateMataKuliah(int? value) {
  if (value == null) {
    return 'Pilih mata kuliah.';
  }
  return null;
}

class TaskFormPage extends StatefulWidget {
  const TaskFormPage({super.key, this.tugas, this.mataKuliahAwal});

  final Tugas? tugas;

  /// Dipakai saat formulir dibuka dari detail mata kuliah.
  final int? mataKuliahAwal;

  bool get isEditing => tugas != null;

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();

  List<MataKuliah> _courses = [];
  int? _mataKuliahId;
  DateTime? _batasWaktu;
  Prioritas _prioritas = Prioritas.sedang;
  bool _selesai = false;
  bool _loading = true;
  bool _saving = false;

  /// True setelah pengguna memilih jam sendiri, supaya bawaan tanggal tidak
  /// menimpanya.
  bool _jamDipilih = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    final tugas = widget.tugas;
    if (tugas != null) {
      _judulController.text = tugas.judul;
      _deskripsiController.text = tugas.deskripsi;
      _batasWaktu = tugas.batasWaktu;
      _dateController.text = formatTanggal(tugas.batasWaktu);
      _timeController.text = formatJam(tugas.batasWaktu);
      _prioritas = tugas.prioritas;
      _mataKuliahId = tugas.mataKuliahId;
      _selesai = tugas.selesai;
      // Tenggat lama dianggap pilihan pengguna, jadi jamnya dipertahankan.
      _jamDipilih = true;
    } else {
      _mataKuliahId = widget.mataKuliahAwal;
    }
    _loadCourses();
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _loadCourses() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final courses = await (await AppDatabase.open()).getAllMataKuliah();
      if (!mounted) {
        return;
      }
      setState(() {
        _courses = courses;
        _loading = false;
        if (_mataKuliahId != null &&
            courses.every((course) => course.id != _mataKuliahId)) {
          _mataKuliahId = null;
        }
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _loadError = 'Mata kuliah gagal dimuat.';
      });
    }
  }

  Future<void> _addCourse() async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const CourseFormPage()));
    if (saved == true && mounted) {
      await _loadCourses();
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = dateOnly(now);
    final current = _batasWaktu;
    final initial = current == null || dateOnly(current).isBefore(today)
        ? today
        : dateOnly(current);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(today.year + 5, today.month, today.day),
      helpText: 'Pilih batas waktu',
    );
    if (!mounted || picked == null) {
      return;
    }
    final time = _batasWaktu;
    // Tanpa jam yang sudah dipilih pengguna, bawaan mengikuti tanggal: hari ini
    // 23.59 supaya tidak langsung terlambat, hari lain pukul 08.00. Pilihan jam
    // pengguna sendiri tetap dihormati.
    final isToday = isSameDay(dateOnly(picked), today);
    final jam = _jamDipilih ? (time?.hour ?? 8) : (isToday ? 23 : 8);
    final menit = _jamDipilih ? (time?.minute ?? 0) : (isToday ? 59 : 0);
    setState(() {
      _batasWaktu = DateTime(picked.year, picked.month, picked.day, jam, menit);
      _dateController.text = formatTanggal(picked);
      _timeController.text = formatJam(_batasWaktu!);
    });
  }

  Future<void> _pickTime() async {
    final current = _batasWaktu ?? DateTime.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      helpText: 'Pilih waktu',
    );
    if (!mounted || picked == null) {
      return;
    }
    final day = _batasWaktu ?? dateOnly(DateTime.now());
    setState(() {
      _jamDipilih = true;
      _batasWaktu = DateTime(
        day.year,
        day.month,
        day.day,
        picked.hour,
        picked.minute,
      );
      _dateController.text = formatTanggal(_batasWaktu!);
      _timeController.text = formatJam(_batasWaktu!);
    });
  }

  Future<void> _save() async {
    final formOk = _formKey.currentState?.validate() ?? false;
    if (_courses.isEmpty) {
      _showMessage('Tambah mata kuliah terlebih dahulu.');
      return;
    }
    if (!formOk) {
      return;
    }
    setState(() => _saving = true);
    try {
      final db = await AppDatabase.open();
      final course = _courses.firstWhere((item) => item.id == _mataKuliahId);
      final draft = Tugas(
        id: widget.tugas?.id,
        mataKuliahId: _mataKuliahId!,
        judul: _judulController.text,
        deskripsi: _deskripsiController.text,
        batasWaktu: _batasWaktu!,
        prioritas: _prioritas,
        selesai: _selesai,
        namaMataKuliah: course.nama,
      );
      final Tugas saved;
      if (draft.id == null) {
        final id = await db.insertTugas(draft);
        saved = draft.copyWith(id: id);
      } else {
        await db.updateTugas(draft);
        saved = draft;
      }
      await TaskReminder.sync(saved);
      if (!mounted) {
        return;
      }
      // Pastikan rute form masih yang aktif sebelum menutup. Bila ada dialog
      // lain di atasnya, pop(true) bisa menutup dialog itu, bukan form.
      final route = ModalRoute.of(context);
      if (route == null || !route.isCurrent) {
        setState(() => _saving = false);
        return;
      }
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Tugas gagal disimpan.');
      setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Selama menyimpan, tombol Back ditahan supaya form tidak tertutup di
    // tengah proses dan meninggalkan layar "Menyimpan...".
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: colors.canvas,
        appBar: AppBar(
          backgroundColor: colors.canvas,
          foregroundColor: colors.text,
          elevation: 0,
          automaticallyImplyLeading: !_saving,
          title: Text(widget.isEditing ? 'Ubah tugas' : 'Tugas baru'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? _LoadError(message: _loadError!, onRetry: _loadCourses)
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    _Field(
                      label: 'Judul',
                      child: TextFormField(
                        controller: _judulController,
                        enabled: !_saving,
                        style: TextStyle(color: colors.text),
                        decoration: _input(
                          colors,
                          'Apa yang perlu dikerjakan?',
                        ),
                        textCapitalization: TextCapitalization.sentences,
                        validator: validateJudul,
                      ),
                    ),
                    _Field(
                      label: 'Tanggal',
                      child: TextFormField(
                        controller: _dateController,
                        readOnly: true,
                        style: TextStyle(color: colors.text),
                        decoration: _input(colors, 'Pilih tanggal'),
                        validator: (_) => validateBatasWaktu(
                          _batasWaktu,
                          existing: widget.tugas?.batasWaktu,
                        ),
                        onTap: _saving ? null : _pickDate,
                      ),
                    ),
                    _Field(
                      label: 'Waktu',
                      child: TextFormField(
                        controller: _timeController,
                        readOnly: true,
                        style: TextStyle(color: colors.text),
                        decoration: _input(colors, 'Pilih waktu'),
                        onTap: _saving ? null : _pickTime,
                      ),
                    ),
                    _Field(
                      label: 'Prioritas',
                      child: Wrap(
                        spacing: 8,
                        children: [
                          for (final item in Prioritas.values)
                            ChoiceChip(
                              label: Text(item.label),
                              selected: _prioritas == item,
                              onSelected: _saving
                                  ? null
                                  : (_) => setState(() => _prioritas = item),
                            ),
                        ],
                      ),
                    ),
                    _Field(
                      label: 'Status',
                      child: CheckboxListTile(
                        value: _selesai,
                        onChanged: _saving
                            ? null
                            : (value) =>
                                  setState(() => _selesai = value ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          'Tandai sudah selesai',
                          style: TextStyle(color: colors.text),
                        ),
                      ),
                    ),
                    _Field(
                      label: 'Mata kuliah',
                      child: _courses.isEmpty
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Belum ada mata kuliah. Tambah dulu dari tab Mata Kuliah.',
                                  style: TextStyle(color: colors.muted),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  onPressed: _saving ? null : _addCourse,
                                  icon: const Icon(Icons.add),
                                  label: const Text('Tambah mata kuliah'),
                                ),
                              ],
                            )
                          : FormField<int>(
                              key: ValueKey(
                                _courses.map((course) => course.id).join(','),
                              ),
                              initialValue: _mataKuliahId,
                              validator: validateMataKuliah,
                              builder: (field) {
                                return InputDecorator(
                                  decoration: _input(
                                    colors,
                                    null,
                                  ).copyWith(errorText: field.errorText),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<int>(
                                      isExpanded: true,
                                      value: field.value,
                                      hint: Text(
                                        'Pilih mata kuliah',
                                        style: TextStyle(color: colors.muted),
                                      ),
                                      dropdownColor: colors.card,
                                      style: TextStyle(color: colors.text),
                                      items: [
                                        for (final course in _courses)
                                          DropdownMenuItem<int>(
                                            value: course.id,
                                            child: Text(course.nama),
                                          ),
                                      ],
                                      onChanged: _saving
                                          ? null
                                          : (value) {
                                              field.didChange(value);
                                              setState(
                                                () => _mataKuliahId = value,
                                              );
                                            },
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    _Field(
                      label: 'Deskripsi',
                      child: TextFormField(
                        controller: _deskripsiController,
                        enabled: !_saving,
                        style: TextStyle(color: colors.text),
                        decoration: _input(colors, 'Tambahkan catatan'),
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 3,
                        maxLines: 5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(false),
                            child: const Text('Batal'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            child: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Simpan tugas'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  InputDecoration _input(AppColors colors, String? hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.muted),
      filled: true,
      fillColor: colors.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colors.line),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: context.colors.muted, fontSize: 13),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
