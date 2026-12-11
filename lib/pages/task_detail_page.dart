import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';
import '../services/task_reminder.dart';
import '../theme/app_theme.dart';
import '../widgets/delete_task_dialog.dart';
import 'focus_page.dart';
import 'task_form_page.dart';

class TaskDetailPage extends StatefulWidget {
  const TaskDetailPage({super.key, required this.tugas});

  final Tugas tugas;

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  late Tugas _tugas = widget.tugas;
  bool _busy = false;

  Future<void> _setSelesai(bool selesai) async {
    final id = _tugas.id;
    if (id == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    final updated = _tugas.copyWith(selesai: selesai);
    try {
      await (await AppDatabase.open()).updateTugas(updated);
      await TaskReminder.sync(updated);
      if (!mounted) {
        return;
      }
      setState(() {
        _tugas = updated;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _busy = false);
      _message('Status tugas gagal disimpan.');
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TaskFormPage(tugas: _tugas)),
    );
    if (saved != true || !mounted) {
      return;
    }
    final tasks = await (await AppDatabase.open()).getAllTugas();
    final fresh = tasks.where((item) => item.id == _tugas.id);
    if (!mounted || fresh.isEmpty) {
      return;
    }
    setState(() => _tugas = fresh.first);
  }

  Future<void> _delete() async {
    final id = _tugas.id;
    if (id == null) {
      return;
    }
    final confirmed = await confirmDeleteTugas(context, _tugas);
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await (await AppDatabase.open()).deleteTugas(id);
      await TaskReminder.cancel(id);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _message('Tugas gagal dihapus.');
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final priority = colors.priorityColors(_tugas.prioritas);
    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: AppBar(
        backgroundColor: colors.canvas,
        foregroundColor: colors.text,
        elevation: 0,
        title: const Text('Detail tugas'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            _tugas.namaMataKuliah,
            style: TextStyle(color: colors.accentSoft, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            _tugas.judul,
            style: TextStyle(color: colors.text, fontSize: 22, height: 1.2),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              _Badge(label: _tugas.prioritas.label, background: priority.$1, foreground: priority.$2),
              _Badge(
                label: _tugas.selesai ? 'Selesai' : 'Aktif',
                background: colors.chip,
                foreground: colors.muted,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Jadwal', style: TextStyle(color: colors.muted, fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            '${formatTanggal(_tugas.batasWaktu)} · ${formatJam(_tugas.batasWaktu)}',
            style: TextStyle(color: colors.text, fontSize: 16),
          ),
          const SizedBox(height: 16),
          Text('Deskripsi', style: TextStyle(color: colors.muted, fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            _tugas.deskripsi.trim().isEmpty
                ? 'Belum ada catatan.'
                : _tugas.deskripsi,
            style: TextStyle(color: colors.text, height: 1.4),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _busy ? null : () => _setSelesai(!_tugas.selesai),
            child: Text(_tugas.selesai ? 'Tandai belum selesai' : 'Tandai selesai'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: _edit, child: const Text('Ubah')),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => FocusPage(judul: _tugas.judul)),
              );
            },
            child: const Text('Fokus pada tugas ini'),
          ),
          const SizedBox(height: 10),
          TextButton(onPressed: _delete, child: const Text('Hapus')),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: TextStyle(color: foreground, fontSize: 12)),
    );
  }
}
