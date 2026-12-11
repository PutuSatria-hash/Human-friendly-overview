import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';
import '../services/task_reminder.dart';
import '../theme/app_theme.dart';
import '../widgets/delete_task_dialog.dart';
import 'task_detail_page.dart';
import 'task_form_page.dart';

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key});

  @override
  State<TaskListPage> createState() => TaskListPageState();
}

class TaskListPageState extends State<TaskListPage> {
  List<Tugas> _tasks = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    if (mounted) {
      setState(() {
        _loading = _tasks.isEmpty;
        _error = null;
      });
    }
    try {
      final tasks = await (await AppDatabase.open()).getAllTugas();
      if (!mounted) {
        return;
      }
      setState(() {
        _tasks = tasks;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Daftar tugas gagal dimuat.';
      });
    }
  }

  Future<void> _setSelesai(Tugas tugas, bool selesai) async {
    final id = tugas.id;
    if (id == null) {
      return;
    }
    final updated = tugas.copyWith(selesai: selesai);
    setState(() {
      _tasks = [
        for (final item in _tasks)
          if (item.id == id) updated else item,
      ];
    });
    try {
      await (await AppDatabase.open()).updateTugas(updated);
      await TaskReminder.sync(updated);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status tugas gagal disimpan.')),
      );
      await reload();
    }
  }

  Future<void> _edit(Tugas tugas) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TaskFormPage(tugas: tugas)),
    );
    if (saved == true) {
      await reload();
    }
  }

  Future<void> _delete(Tugas tugas) async {
    final id = tugas.id;
    if (id == null) {
      return;
    }
    final confirmed = await confirmDeleteTugas(context, tugas);
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await (await AppDatabase.open()).deleteTugas(id);
      await TaskReminder.cancel(id);
      await reload();
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tugas gagal dihapus.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: reload,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: reload,
      child: _tasks.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 120),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Belum ada tugas. Tekan tombol + untuk menambah.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _tasks.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final tugas = _tasks[index];
                final subtitle = [
                  if (tugas.namaMataKuliah.isNotEmpty) tugas.namaMataKuliah,
                  formatTanggal(tugas.batasWaktu),
                  tugas.prioritas.label,
                ].join(' · ');
                final colors = context.colors;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Material(
                    color: colors.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: colors.line),
                    ),
                    child: Row(
                    children: [
                      Checkbox(
                        value: tugas.selesai,
                        onChanged: (value) =>
                            _setSelesai(tugas, value ?? false),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => TaskDetailPage(tugas: tugas),
                              ),
                            );
                            await reload();
                          },
                          child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tugas.judul,
                              style: TextStyle(
                                color: colors.text,
                                decoration: tugas.selesai
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: TextStyle(color: colors.muted, fontSize: 12),
                            ),
                          ],
                        ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ubah',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _edit(tugas),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(tugas),
                      ),
                    ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
